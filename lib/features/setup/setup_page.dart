import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/notification_permission.dart';
import 'package:anchor_app/features/auth/auth_flow.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/setup/widgets/calendar_tab.dart';
import 'package:anchor_app/features/setup/widgets/focus_tab.dart';
import 'package:anchor_app/features/setup/widgets/hours_tab.dart';
import 'package:anchor_app/features/setup/widgets/identity_tab.dart';
import 'package:anchor_app/features/setup/widgets/reminders_tab.dart';
import 'package:anchor_app/features/setup/widgets/setup_button.dart';
import 'package:anchor_app/widgets/flow_top_bar.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/setup_ribbon.dart';
import 'package:anchor_app/widgets/step_header.dart';

/// 引导：身份信息 + A08 Focus / A09 Hours / A10 Calendar / A11 Reminders。
///
/// 只有完整提交 `PUT /app/onboarding` 才算完成；Skip 只离开页面，
/// 服务端的 `onboarding_completed` 仍为 false，下次启动会回到这里。
Future<String> _localIanaTimezone() async {
  try {
    final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
    return info.identifier;
  } catch (_) {
    // 测试环境或缺少平台实现时退回系统缩写，至少不阻断引导提交。
    return DateTime.now().timeZoneName;
  }
}

class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  static const int _tabCount = 5;
  static const List<IconData> _icons = <IconData>[
    Icons.person_outline,
    Icons.track_changes,
    Icons.schedule,
    Icons.calendar_today_outlined,
    Icons.notifications_none,
  ];

  final NotificationPermission _notifications = const NotificationPermission();
  final TextEditingController _nickname = TextEditingController();
  final TextEditingController _age = TextEditingController();

  int _index = 0;

  /// 先放系统缩写兜底，平台返回 IANA 标识后再替换；提交时同步读取，
  /// 不把引导提交挂在额外的平台调用上。
  String _timezone = DateTime.now().timeZoneName;

  @override
  void initState() {
    super.initState();
    unawaited(_resolveTimezone());
  }

  Future<void> _resolveTimezone() async {
    final String zone = await _localIanaTimezone();
    if (mounted) _timezone = zone;
  }

  String? _gender;
  Set<int> _focus = <int>{0, 1, 2};
  TimeOfDay _workStart = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _workEnd = const TimeOfDay(hour: 18, minute: 0);
  int _energy = 0;
  String? _nicknameError;
  String? _ageError;
  String? _genderError;
  bool _submitting = false;

  @override
  void dispose() {
    _nickname.dispose();
    _age.dispose();
    super.dispose();
  }

  void _clearIdentityErrors() {
    if (_nicknameError == null && _ageError == null && _genderError == null) {
      return;
    }
    setState(() {
      _nicknameError = null;
      _ageError = null;
      _genderError = null;
    });
  }

  bool _validateIdentity() {
    final AppStrings s = AppStrings.of(context);
    final String nickname = _nickname.text.trim();
    final int? age = int.tryParse(_age.text.trim());
    final String? nicknameError = nickname.length < 2 || nickname.length > 24
        ? s.nicknameInvalid
        : null;
    final String? ageError = age == null || age < 14 || age > 100
        ? s.ageInvalid
        : null;
    final String? genderError = _gender == null ? s.genderRequired : null;
    setState(() {
      _nicknameError = nicknameError;
      _ageError = ageError;
      _genderError = genderError;
    });
    return nicknameError == null && ageError == null && genderError == null;
  }

  bool _workHoursValid() =>
      _workEnd.hour * 60 + _workEnd.minute >
      _workStart.hour * 60 + _workStart.minute;

  bool _validateAll() {
    if (!_validateIdentity()) {
      setState(() => _index = 0);
      return false;
    }
    if (_focus.isEmpty) {
      setState(() => _index = 1);
      _notice(AppStrings.of(context).focusRequired);
      return false;
    }
    if (!_workHoursValid()) {
      setState(() => _index = 2);
      _notice(AppStrings.of(context).workHoursInvalid);
      return false;
    }
    return true;
  }

  void _notice(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _next() {
    if (_index == 0 && !_validateIdentity()) return;
    if (_index == 1 && _focus.isEmpty) {
      _notice(AppStrings.of(context).focusRequired);
      return;
    }
    if (_index >= _tabCount - 1) return;
    setState(() => _index += 1);
  }

  Future<void> _turnOnNotifications() async {
    final bool granted = await _notifications.request();
    if (!mounted) return;
    await _finish(notificationsOptIn: granted);
  }

  Future<void> _finish({required bool notificationsOptIn}) async {
    if (_submitting || !_validateAll()) return;
    final AppStrings s = AppStrings.of(context);
    setState(() => _submitting = true);

    final List<String> focus = <String>[
      for (int i = 0; i < FocusTab.codes.length; i++)
        if (_focus.contains(i)) FocusTab.codes[i],
    ];
    final OnboardingPayload payload = OnboardingPayload(
      nickname: _nickname.text.trim(),
      age: int.parse(_age.text.trim()),
      gender: _gender!,
      focusAreas: focus,
      workStart: _clock(_workStart),
      workEnd: _clock(_workEnd),
      energyPeak: HoursTab.energyCodes[_energy],
      timezone: _timezone,
      notificationsOptIn: notificationsOptIn,
    );

    try {
      await widget.auth.submitOnboarding(payload);
      if (!mounted) return;
      await AuthFlow.openAfterAuth(context, widget.auth);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _notice(error.detail ?? s.requestFailed);
    }
  }

  void _skip() {
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const HomePage()),
      (Route<dynamic> route) => false,
    );
  }

  String _clock(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<String> titles = <String>[
      s.identityTitle,
      s.focusTitle,
      s.hoursTitle,
      s.calendarTitle,
      s.remindersTitle,
    ];
    final List<String> descriptions = <String>[
      s.identityDescription,
      s.focusDescription,
      s.hoursDescription,
      s.calendarDescription,
      s.remindersDescription,
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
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
                    trailing: _SkipButton(label: s.skip, onTap: _skip),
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
                    style: AppTextStyles.labelSmall.copyWith(
                      color: c.textTertiary,
                    ),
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
                      IdentityTab(
                        strings: s,
                        nickname: _nickname,
                        age: _age,
                        gender: _gender,
                        nicknameError: _nicknameError,
                        ageError: _ageError,
                        genderError: _genderError,
                        onGender: (String value) {
                          setState(() {
                            _gender = value;
                            _genderError = null;
                          });
                        },
                        onEdited: _clearIdentityErrors,
                      ),
                      FocusTab(
                        strings: s,
                        selected: _focus,
                        onChanged: (Set<int> value) =>
                            setState(() => _focus = value),
                      ),
                      HoursTab(
                        strings: s,
                        workStart: _workStart,
                        workEnd: _workEnd,
                        energyIndex: _energy,
                        onStartChanged: (TimeOfDay value) =>
                            setState(() => _workStart = value),
                        onEndChanged: (TimeOfDay value) =>
                            setState(() => _workEnd = value),
                        onEnergyChanged: (int value) =>
                            setState(() => _energy = value),
                      ),
                      CalendarTab(strings: s),
                      RemindersTab(strings: s),
                    ],
                  ),
                ),
                ..._bottom(s, x, y),
                HomeIndicator(color: AppWelcomeColors.homeIndicatorOf(context)),
              ],
            );
          },
        ),
      ),
    );
  }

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
          child: SetupButton(
            label: _submitting ? s.setupSaving : s.continueLabel,
            onTap: _next,
          ),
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
          onTap: _submitting ? () {} : _turnOnNotifications,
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
          onTap: _submitting ? () {} : () => _finish(notificationsOptIn: false),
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
    final AppSemanticColors c = AppSemanticColors.of(context);
    return TextButton(
      key: const Key('setup_skip'),
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: c.textSecondary,
      ),
      child: Text(
        label,
        style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textSecondary),
      ),
    );
  }
}
