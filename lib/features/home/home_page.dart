import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/home/home_destinations.dart';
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

  /// Capture（+）暂时弹一个占位抽屉；真实记录流程接上后只换这里。
  Future<void> _openCapture(AppStrings s) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppSemanticColors.light.bgSurface,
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

    return Scaffold(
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
                captureLabel: s.captureTitle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
