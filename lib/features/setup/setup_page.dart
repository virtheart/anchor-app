import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/notification_permission.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/setup/widgets/calendar_tab.dart';
import 'package:anchor_app/features/setup/widgets/focus_tab.dart';
import 'package:anchor_app/features/setup/widgets/hours_tab.dart';
import 'package:anchor_app/features/setup/widgets/reminders_tab.dart';
import 'package:anchor_app/features/setup/widgets/setup_button.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/setup_ribbon.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// A08 Your focus areas / A09 Work hours & energy / A10 Connect calendar /
/// A11 Notifications permission —— 设计稿是四张图，产品上是**同一个页面**，
/// 通过顶部 ribbon（Focus / Hours / Calendar / Reminders）切换内容。
///
/// 页面只负责当前 Tab、进度与底部动作；四块内容各自在 widgets/ 下，
/// 用 IndexedStack 保留各自的勾选 / 单选状态。
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  static const int _tabCount = 4;
  static const List<IconData> _icons = <IconData>[
    Icons.track_changes,
    Icons.schedule,
    Icons.calendar_today_outlined,
    Icons.notifications_none,
  ];

  final NotificationPermission _notifications = const NotificationPermission();

  int _index = 0;

  void _next() {
    if (_index >= _tabCount - 1) return;
    setState(() => _index += 1);
  }

  /// A11「开启通知」：先向系统申请通知权限，再收尾进入主页面。
  /// 被拒绝也不阻断流程，避免没有后端时卡在引导里。
  Future<void> _turnOnNotifications() async {
    await _notifications.request();
    if (!mounted) return;
    await _finish();
  }

  /// 完成引导：写入模拟 token 后清空栈进入主页面，返回键不会退回引导。
  Future<void> _finish() async {
    await widget.auth.signIn();
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    const AppSemanticColors c = AppSemanticColors.light;
    final List<String> titles = <String>[
      s.focusTitle,
      s.hoursTitle,
      s.calendarTitle,
      s.remindersTitle,
    ];
    final List<String> descriptions = <String>[
      s.focusDescription,
      s.hoursDescription,
      s.calendarDescription,
      s.remindersDescription,
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: c.bgCanvas,
        body: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            double x(double v) =>
                v / AppOnboardingMetrics.designWidth * constraints.maxWidth;
            double y(double v) =>
                v / AppOnboardingMetrics.designHeight * constraints.maxHeight;

            return Stack(
              children: <Widget>[
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.topBarTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(AppOnboardingMetrics.topBarHeight),
                  child: FlowTopBar(
                    label: s.flowSetupDay,
                    trailing: _SkipButton(label: s.skip, onTap: _finish),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.ribbonTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  height: y(AppOnboardingMetrics.ribbonHeight),
                  child: SetupRibbon(
                    labels: s.setupTabs,
                    activeIndex: _index,
                    onTap: (int i) => setState(() => _index = i),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.progressTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: Text(
                    s.step(_index + 1, _tabCount),
                    style: AppTextStyles.labelSmall
                        .copyWith(color: c.textTertiary),
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.stepIconTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  child: StepHeader(
                    icon: _icons[_index],
                    title: titles[_index],
                    description: descriptions[_index],
                  ),
                ),
                Positioned(
                  left: x(20),
                  top: y(AppOnboardingMetrics.contentTop),
                  width: x(AppOnboardingMetrics.contentWidth),
                  // 高度跟着下方动作按钮走：A08–A10 的按钮在 772，A11 在 726。
                  // Tab 内容是按固定像素排版的，内容区不能比它矮，否则底部会被裁掉。
                  height: y(
                    AppOnboardingMetrics.contentHeightFor(
                      _index < _tabCount - 1
                          ? AppOnboardingMetrics.buttonTop
                          : AppOnboardingMetrics.remindersButtonTop,
                    ),
                  ),
                  child: IndexedStack(
                    key: const Key('setup_content'),
                    index: _index,
                    sizing: StackFit.expand,
                    children: <Widget>[
                      FocusTab(strings: s),
                      HoursTab(strings: s),
                      CalendarTab(strings: s),
                      RemindersTab(strings: s),
                    ],
                  ),
                ),
                ..._bottom(s, x, y),
                const HomeIndicator(color: AppWelcomeColors.homeIndicator),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 前三步是单个 Continue；最后一步是「开启通知 / 以后再说」两个动作。
  List<Widget> _bottom(
    AppStrings s,
    double Function(double) x,
    double Function(double) y,
  ) {
    if (_index < _tabCount - 1) {
      return <Widget>[
        Positioned(
          left: x(20),
          top: y(AppOnboardingMetrics.buttonTop),
          width: x(AppOnboardingMetrics.contentWidth),
          height: y(AppOnboardingMetrics.buttonHeight),
          child: SetupButton(label: s.continueLabel, onTap: _next),
        ),
      ];
    }
    return <Widget>[
      Positioned(
        left: x(20),
        top: y(AppOnboardingMetrics.remindersButtonTop),
        width: x(AppOnboardingMetrics.contentWidth),
        height: y(AppOnboardingMetrics.buttonHeight),
        child: SetupButton(
          label: s.turnOnNotifications,
          icon: Icons.notifications_none,
          onTap: _turnOnNotifications,
        ),
      ),
      Positioned(
        left: x(20),
        top: y(AppOnboardingMetrics.remindersLaterTop),
        width: x(AppOnboardingMetrics.contentWidth),
        height: y(AppOnboardingMetrics.topBarHeight),
        child: SetupButton(
          label: s.maybeLater,
          filled: false,
          onTap: _finish,
        ),
      ),
    ];
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const Key('setup_skip'),
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: AppSemanticColors.light.textSecondary,
      ),
      child: Text(
        label,
        style: AppTextStyles.bodyMediumMedium
            .copyWith(color: AppSemanticColors.light.textSecondary),
      ),
    );
  }
}
