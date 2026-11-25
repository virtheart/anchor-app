import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/capture/capture_page.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/habits/habit_scope.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/home/home_destinations.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_edge_scrim.dart';
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';
import 'package:anchor_app/widgets/desktop_nav_rail.dart';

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

  /// 根页面侧滑返回的防误触：第一次只提示，[_exitWindow] 内再滑一次才退出。
  static const Duration _exitWindow = Duration(seconds: 2);
  DateTime? _lastBackAt;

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
    _detail.dispose();
    _indexListenable.dispose();
    _calendar.dispose();
    _inbox.dispose();
    super.dispose();
  }

  /// 桌面详情栏控制器（任务详情等显示到右侧）。
  final DesktopDetailController _detail = DesktopDetailController();

  /// 嵌套 Navigator 的根路由读取选中 Tab 用；路由内容不会随 HomePage 重建。
  late final ValueNotifier<int> _indexListenable = ValueNotifier<int>(_index);

  void _select(int index) {
    _indexListenable.value = index;
    setState(() => _index = index);
  }

  /// 首页是根路由，系统返回默认直接结束应用。边缘右滑很容易误触，
  /// 所以第一次只提示，短时间内再次返回才退出。
  void _handleBack(AppStrings s) {
    final DateTime now = DateTime.now();
    final DateTime? last = _lastBackAt;
    if (last != null && now.difference(last) <= _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.exitConfirm),
          duration: _exitWindow,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
        dueLabel: result.scheduleWasEdited && draft.date == null
            ? null
            : _dueLabel(draft, s),
        priority: _priority(draft.priority),
        projectId: result.projectId,
        scheduledOn: draft.date,
        scheduledTime: draft.time,
        durationMinutes: result.durationMinutes,
        reminder: result.reminder.apiValue,
        endOn: result.endDate,
        dailyReminderTime: result.dailyReminderTime == null
            ? null
            : formatApiTime(result.dailyReminderTime!),
        repeatKind: result.repeat.kind.name,
        repeatWeekdays: result.repeat.apiWeekdays,
        repeatEnd: result.repeat.apiEnd,
        repeatEndOn: result.repeat.apiEndOn,
        repeatCount: result.repeat.apiCount,
        inferDateFromTime: !result.scheduleWasEdited,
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

  /// 后端 priority 1–4；未指定时与 C06 一致落到 P4（None）。
  static InboxPriority _priority(int? value) => switch (value) {
    1 => InboxPriority.p1,
    2 => InboxPriority.p2,
    3 => InboxPriority.p3,
    _ => InboxPriority.p4,
  };

  /// 桌面壳层：左侧导航栏 + 右侧内容区。
  ///
  /// 内容区自带一个嵌套 Navigator：页面里的 push 留在内容区内，左侧导航不被盖住；
  /// 任务详情走 [DesktopDetailHost]，显示在内容区右侧的详情栏，左边列表保持不动。
  Widget _buildDesktop(
    BuildContext context,
    AppStrings s,
    List<HomeDestination> destinations,
    TaskStore? tasks,
    AppSemanticColors c,
  ) {
    return Row(
      children: <Widget>[
        DesktopNavRail(
          tabs: <AnchorTabSpec>[
            for (final HomeDestination d in destinations) d.tab,
          ],
          index: _index,
          onSelect: _select,
          onCapture: () => _openCapture(s),
          captureLabel: s.captureTitle,
        ),
        Expanded(
          child: DesktopDetailHost(
            controller: _detail,
            child: ColoredBox(
              color: c.bgCanvas,
              child: Stack(
                children: <Widget>[
                  Row(children: <Widget>[Expanded(child: _desktopContent())]),
                  // 详情栏覆盖在内容之上，而不是和主内容并排 Split。
                  // 并排会把 Today 等页压窄、触发换行/溢出；覆盖式抽屉保持主内容宽度不变。
                  ListenableBuilder(
                    listenable: _detail,
                    builder: (BuildContext context, Widget? _) {
                      if (_detail.page == null) return const SizedBox.shrink();
                      return Positioned.fill(
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: _detail.close,
                                behavior: HitTestBehavior.translucent,
                                child: const ColoredBox(
                                  color: Color(0x33000000),
                                ),
                              ),
                            ),
                            const Positioned(
                              top: 0,
                              right: 0,
                              bottom: 0,
                              child: _DetailPane(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (tasks != null &&
                      (tasks.offline || tasks.pendingChanges > 0))
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: _SyncBanner(tasks: tasks),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 嵌套 Navigator 的根路由：按 [_indexListenable] 切换四个 Tab 页面。
  Widget _desktopContent() {
    return Navigator(
      onGenerateRoute: (RouteSettings _) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/'),
        builder: (BuildContext context) => ValueListenableBuilder<int>(
          valueListenable: _indexListenable,
          builder: (BuildContext context, int index, Widget? _) {
            final List<HomeDestination> destinations = homeDestinations(
              AppStrings.of(context),
              inboxStore: _inbox,
              calendarStore: _calendar,
              habitStore: HabitStoreScope.maybeOf(context),
            );
            // 内容区跟随窗口宽度自适应：各页自己按桌面宽度排版（双栏），
            // 这里不再限宽，否则窗口最大化时右侧会出现一大块空白。
            return IndexedStack(
              index: index,
              children: <Widget>[
                for (final HomeDestination d in destinations) d.page(context),
              ],
            );
          },
        ),
      ),
    );
  }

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
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);

    // 设计稿 402 × 874：胶囊底边 834 = 底部 34 的 Home Indicator 区 + 6 留白。
    // 没有系统安全区（Android 手势条常常不上报）时按 20 落位，免得胶囊贴到屏幕底。
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double bottomInset = systemBottom > 0
        ? systemBottom + AppTabBarMetrics.bottomInset
        : AppTabBarMetrics.bottomInsetNoSafeArea;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool desktop = useDesktopLayout(context);

    // 状态栏和悬浮胶囊各压一层渐变模糊：贴边最实、向内淡出到透明，
    // 高度只比系统栏多一点，避免吃掉页面内容。
    final double topScrimHeight = systemTop > 0 ? systemTop + 10 : 0;
    final double bottomScrimHeight = bottomInset + AppTabBarMetrics.height + 18;

    // Splash 是固定深色画面（浅色状态栏图标），进入主页面后必须按当前主题
    // 重新声明，否则浅色 bg/canvas 上会留下一排看不清的白色状态栏图标。
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: PopScope(
        // 根路由不直接响应返回，交给 _handleBack 判断是否要退出。
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? _) {
          if (didPop) return;
          _handleBack(s);
        },
        child: Scaffold(
          body: desktop
              ? _buildDesktop(context, s, destinations, tasks, c)
              : Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: IndexedStack(
                        index: _index,
                        children: <Widget>[
                          for (final HomeDestination d in destinations)
                            d.page(context),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: bottomScrimHeight,
                      child: AnchorEdgeScrim(color: c.bgCanvas, fromTop: false),
                    ),
                    if (topScrimHeight > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: topScrimHeight,
                        child: AnchorEdgeScrim(color: c.bgCanvas),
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
                          captureLabel: s.captureTitle,
                        ),
                      ),
                    ),
                    if (tasks != null &&
                        (tasks.offline || tasks.pendingChanges > 0))
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: bottomInset + AppTabBarMetrics.height + 10,
                        child: _SyncBanner(tasks: tasks),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.tasks});

  final TaskStore tasks;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int pending = tasks.pendingChanges;
    final String text = pending > 0 ? '离线 · $pending 项改动待同步' : '当前离线 · 显示本地缓存';
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () async {
          await tasks.flushOutbox();
          if (context.mounted && tasks.offline) {
            await tasks.load(force: true);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.cloud_off_outlined,
                size: 16,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '重试',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 桌面右侧详情抽屉：独立的嵌套 Navigator（详情里再 push 的页面留在栏内）。
/// 关闭统一交给页面自带的返回按钮，不再额外叠一个 X。
class _DetailPane extends StatelessWidget {
  const _DetailPane();

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final DesktopDetailController controller = DesktopDetailHost.maybeOf(
      context,
    )!;
    return Container(
      width: 460,
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border(left: BorderSide(color: c.borderSubtle)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0x33000000),
            blurRadius: 24,
            offset: const Offset(-6, 0),
          ),
        ],
      ),
      child: Navigator(
        // token 变化 = 换了一条详情，整栏重建，不残留上一条的内部路由。
        key: ValueKey<Object>(controller.token),
        onGenerateRoute: (RouteSettings _) => MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/'),
          builder: (BuildContext _) =>
              controller.page ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
