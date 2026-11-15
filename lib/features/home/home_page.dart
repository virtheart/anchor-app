import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/home/home_destinations.dart';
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
import 'package:anchor_app/widgets/page_placeholder.dart';

/// 主页面：四个页面用 [IndexedStack] 常驻，切 Tab 不丢各自状态。
///
/// 选中态只在页面层持有；AnchorTabBar 只负责动画进度、不认识具体页面，
/// AnchorTabItem 保持纯展示。换一组 [homeDestinations] 就能复用到别处。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  /// Capture 占位抽屉的 key，便于测试定位。
  static const Key captureSheetKey = Key('home_capture_sheet');

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  /// 长按 Today Tab 的开发预览：把尚未接入真实时间 / 网络状态的流程页
  /// 串成可查看的入口。隐藏手势，不改变设计稿里的任何视觉。
  Future<void> _openFlowPreview(AppStrings s) async {
    final int? choice = await TodayFlowPreview.show(context, strings: s);
    if (!mounted || choice == null) return;

    switch (choice) {
      case 0: // B03 Morning brief
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const MorningBriefPage(),
          ),
        );
      case 1: // B05 Overdue reschedule
        await OverdueRescheduleSheet.show(context, strings: s);
      case 2: // B07 All done
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AllDonePage()),
        );
      case 3: // B08 Evening review
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const EveningReviewPage(),
          ),
        );
      case 4: // M01 Offline：B01 + 离线横幅
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: TodayPage(banner: OfflineBanner(strings: s)),
            ),
          ),
        );
      case 5: // M02 Sync error：同一套对话框，非破坏性
        await AnchorDialog.show(
          context,
          title: s.syncErrorTitle,
          description: s.syncErrorDescription,
          primaryLabel: s.reconnectLabel,
          secondaryLabel: s.overdueNotNow,
          icon: Icons.sync_problem,
        );
      case 6: // M03 Loading
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LoadingStatePage(strings: s),
          ),
        );
    }
  }

  /// Capture（+）暂时弹一个占位抽屉；真实记录流程接上后只换这里。
  Future<void> _openCapture(AppStrings s) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppSemanticColors.of(context).bgSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        builder: (_) => SizedBox(
          height: 240,
          child: PagePlaceholder(
            key: HomePage.captureSheetKey,
            text: s.placeholder(s.captureTitle),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final List<HomeDestination> destinations = homeDestinations(s);

    // 设计稿 402 × 874：胶囊底边 834 = 底部 34 的 Home Indicator 区 + 6 留白。
    // 没有系统安全区（部分 Android）时也保留这 34，避免胶囊贴到屏幕底。
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double bottomInset =
        (systemBottom > AppSplashMetrics.homeIndicatorHeight
            ? systemBottom
            : AppSplashMetrics.homeIndicatorHeight) +
        AppTabBarMetrics.bottomInset;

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
