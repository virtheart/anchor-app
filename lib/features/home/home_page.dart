import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/capture/capture_page.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/habits/habit_scope.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/home/home_destinations.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/today/all_done_page.dart';
import 'package:anchor_app/features/today/evening_review_page.dart';
import 'package:anchor_app/features/today/loading_state_page.dart';
import 'package:anchor_app/features/today/morning_brief_page.dart';
import 'package:anchor_app/features/today/overdue_reschedule_sheet.dart';
import 'package:anchor_app/features/today/today_flow_preview.dart';
import 'package:anchor_app/features/today/today_page.dart';
import 'package:anchor_app/features/today/widgets/offline_banner.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';

/// 主页面：四个页面用 [IndexedStack] 常驻，切 Tab 不丢各自状态。
///
/// 选中态只在页面层持有；AnchorTabBar 只负责动画进度、不认识具体页面，
/// AnchorTabItem 保持纯展示。换一组 [homeDestinations] 就能复用到别处。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  /// Inbox 的数据由主页面持有：C01 记录卡提交的任务要立刻出现在 Inbox Tab，
  /// 两处共用同一份 store（InboxPage 内部不再自己建一份）。
  final InboxStore _inbox = InboxStore();

  /// Calendar 同理：L01 的 Goals 打开的 E06 与日历 Tab 共用周负载，
  /// 在规划页里点 Fix 挪过的任务，切回日历不会失真。
  final CalendarStore _calendar = CalendarStore();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 时间轴跟着档案工作时间走：引导 / 设置里改完，日历立刻收窄或放宽。
    final AppProfile? profile = AuthScope.maybeOf(context)?.profile;
    if (profile != null) {
      _calendar.setHourRange(
        parseClockTime(profile.workStart)?.hour ?? 9,
        parseClockTime(profile.workEnd)?.hour ?? 18,
      );
    }
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);
    if (tasks == null) return;
    _inbox.attach(tasks);
    _calendar.attach(tasks);
    if (!tasks.loaded) unawaited(tasks.load());
  }

  @override
  void dispose() {
    _calendar.dispose();
    _inbox.dispose();
    super.dispose();
  }

  void _select(int index) => setState(() => _index = index);

  /// 长按 Today Tab 的开发预览：把尚未接入真实时间 / 网络状态的流程页
  /// 串成可查看的入口。隐藏手势，不改变设计稿里的任何视觉。
  Future<void> _openFlowPreview(AppStrings s) async {
    final int? choice = await TodayFlowPreview.show(context, strings: s);
    if (!mounted || choice == null) return;

    switch (choice) {
      case 0: // B03 Morning brief
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const MorningBriefPage()),
        );
      case 1: // B05 Overdue reschedule
        await OverdueRescheduleSheet.show(context, strings: s);
      case 2: // B07 All done
        await Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const AllDonePage()));
      case 3: // B08 Evening review
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const EveningReviewPage()),
        );
      case 4: // M01 Offline：B01 + 离线横幅
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: TodayPage(banner: OfflineBanner(strings: s)),
            ),
          ),
        );
      case 5: // M02 网络异常：同一套对话框，非破坏性
        await AnchorDialog.show(
          context,
          title: s.networkErrorTitle,
          description: s.networkErrorDescription,
          primaryLabel: s.retryLabel,
          secondaryLabel: s.overdueNotNow,
          icon: Icons.sync_problem,
        );
      case 6: // M03 Loading
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => LoadingStatePage(strings: s)),
        );
    }
  }

  /// C01 记录卡：浮在页面上、底边贴着键盘。提交后落到 Inbox（或用户选的项目），
  /// Inbox Tab 立刻能看到 —— 与设计稿 C01 的 `Inbox` 目的地胶囊一致。
  Future<void> _openCapture(AppStrings s) async {
    final CaptureResult? result = await CapturePage.show(
      context,
      projects: _inbox.projects,
    );
    if (result == null || !mounted) return;

    final CaptureDraft draft = result.draft;
    try {
      await _inbox.addCaptured(
        title: draft.title,
        dueLabel: _dueLabel(draft, s),
        priority: _priority(draft.priority),
        projectId: result.projectId,
        scheduledOn: draft.date,
        scheduledTime: draft.time,
        repeatKind: result.repeat.kind.name,
        repeatWeekdays: result.repeat.apiWeekdays,
        repeatEnd: result.repeat.apiEnd,
        repeatEndOn: result.repeat.apiEndOn,
        repeatCount: result.repeat.apiCount,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.networkErrorTitle),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.captureAdded),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// `Wed, Nov 12 · 4:00 PM`；只有日期或只有时间时只写一半。
  static String? _dueLabel(CaptureDraft draft, AppStrings s) {
    final DateTime? date = draft.date;
    final TimeOfDay? time = draft.time;
    if (date == null && time == null) return null;
    return <String>[
      if (date != null) s.captureDateChip(date),
      if (time != null) s.time(time),
    ].join(' · ');
  }

  /// 设计稿 C06 的 P4 就是 `None`，所以 4 与未指定都落到 p3。
  static InboxPriority _priority(int? value) => switch (value) {
    1 => InboxPriority.p1,
    2 => InboxPriority.p2,
    _ => InboxPriority.p3,
  };

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final HabitsStore? habits = HabitStoreScope.maybeOf(context);
    final List<HomeDestination> destinations = homeDestinations(
      s,
      inboxStore: _inbox,
      calendarStore: _calendar,
      habitStore: habits,
    );

    // 设计稿 402 × 874：胶囊底边 834 = 底部 34 的 Home Indicator 区 + 6 留白。
    // 没有系统安全区（Android 手势条常常不上报）时按 20 落位，免得胶囊贴到屏幕底。
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double bottomInset = systemBottom > 0
        ? systemBottom + AppTabBarMetrics.bottomInset
        : AppTabBarMetrics.bottomInsetNoSafeArea;

    // Splash 是固定深色画面（浅色状态栏图标），进入主页面后必须按当前主题
    // 重新声明，否则浅色 bg/canvas 上会留下一排看不清的白色状态栏图标。
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: IndexedStack(
                index: _index,
                children: <Widget>[
                  for (final HomeDestination d in destinations) d.page(context),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomInset,
              height: AppTabBarMetrics.height,
              child: Center(
                child: AnchorTabBar(
                  tabs: <AnchorTabSpec>[
                    for (final HomeDestination d in destinations) d.tab,
                  ],
                  index: _index,
                  onSelect: _select,
                  onCapture: () => _openCapture(s),
                  onLongPress: (int i) {
                    if (i == 0) _openFlowPreview(s);
                  },
                  captureLabel: s.captureTitle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
