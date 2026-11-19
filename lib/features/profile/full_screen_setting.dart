import 'package:anchor_app/widgets/anchor_sheet.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/background_guard.dart';
import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/local_reminder_scope.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L04 系统区的「全屏提醒」状态行。
///
/// 提醒一律优先进全屏：用户给了全屏 / 自启动 / 无限制电源权限后到点直接亮屏；
/// 系统不允许全屏时 Android 会自动降级成普通通知，所以这里不再提供开关，
/// 只显示当前授权状态并给出系统设置入口（跳转由用户点按触发）。
class FullScreenReminderSetting extends StatefulWidget {
  const FullScreenReminderSetting({super.key, this.guard = _guard});

  static const BackgroundGuard _guard = BackgroundGuard();

  final BackgroundGuard guard;

  @override
  State<FullScreenReminderSetting> createState() =>
      _FullScreenReminderSettingState();
}

class _FullScreenReminderSettingState extends State<FullScreenReminderSetting>
    with WidgetsBindingObserver {
  bool? _allowed;
  bool? _exactAllowed;
  bool? _overlayAllowed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final bool? allowed = await widget.guard.fullScreenAllowed();
    final bool? exact = await widget.guard.exactAlarmAllowed();
    final BackgroundStatus? status = await widget.guard.status();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _exactAllowed = exact;
      _overlayAllowed = status?.overlayAllowed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final bool denied =
        _allowed == false || _exactAllowed == false || _overlayAllowed == false;

    return SettingsRow(
      key: const Key('settings_full_screen_row'),
      icon: Icons.fullscreen_rounded,
      title: s.settingsFullScreenRow,
      subtitle: denied
          ? s.settingsFullScreenDeniedSub
          : s.settingsFullScreenOnSub,
      height: 62,
      showChevron: true,
      onTap: () => showFullScreenGuideSheet(context, guard: widget.guard),
    );
  }
}

Future<void> showFullScreenGuideSheet(
  BuildContext context, {
  BackgroundGuard guard = FullScreenReminderSetting._guard,
}) {
  return AnchorSheet.showAdaptive<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppSemanticColors.of(context).bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
    ),
    builder: (BuildContext context) => _FullScreenGuideSheet(guard: guard),
  );
}

class _FullScreenGuideSheet extends StatefulWidget {
  const _FullScreenGuideSheet({required this.guard});

  final BackgroundGuard guard;

  @override
  State<_FullScreenGuideSheet> createState() => _FullScreenGuideSheetState();
}

class _FullScreenGuideSheetState extends State<_FullScreenGuideSheet>
    with WidgetsBindingObserver {
  bool? _allowed;
  bool? _exactAllowed;
  bool? _batteryOptimized;
  bool? _lockScreenAllowed;
  bool? _backgroundPopupAllowed;
  bool? _overlayAllowed;
  bool? _backgroundRestricted;
  String _manufacturer = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final bool? allowed = await widget.guard.fullScreenAllowed();
    final bool? exact = await widget.guard.exactAlarmAllowed();
    final BackgroundStatus? status = await widget.guard.status();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _exactAllowed = exact;
      _batteryOptimized = status?.batteryOptimized;
      _lockScreenAllowed = status?.lockScreenAllowed;
      _backgroundPopupAllowed = status?.backgroundPopupAllowed;
      _overlayAllowed = status?.overlayAllowed;
      _backgroundRestricted = status?.backgroundRestricted;
      _manufacturer = status?.manufacturer ?? '';
    });
  }

  Future<void> _open(
    Future<bool> Function() open, {
    VoidCallback? onOpened,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final bool opened = await open();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).backgroundGuideOpenFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    onOpened?.call();
    unawaited(_refresh());
  }

  Future<void> _scheduleTest() async {
    if (_busy) return;
    final LocalNotificationService? service = LocalReminderScope.maybeOf(
      context,
    );
    final AppStrings s = AppStrings.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final bool scheduled =
        await service?.scheduleTest(
          title: s.fullScreenTestTitle,
          body: s.fullScreenTestBody,
        ) ??
        false;
    if (!mounted) return;
    setState(() => _busy = false);
    if (scheduled) Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          scheduled ? s.fullScreenTestScheduled : s.fullScreenTestFailed,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _permissionRow(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool allowed,
    required Future<bool> Function() open,
    VoidCallback? onOpened,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Material(
      color: c.bgCanvas,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        key: key,
        onTap: _busy || allowed ? null : () => _open(open, onOpened: onOpened),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: c.textPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: allowed ? c.textSuccess : c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                allowed ? Icons.check_circle : Icons.chevron_right,
                size: 20,
                color: allowed ? c.textSuccess : c.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool allowed = _allowed == true;
    final bool exactAllowed = _exactAllowed != false;
    final bool lockScreenAllowed = _lockScreenAllowed == true;
    final bool popupAllowed = _backgroundPopupAllowed == true;
    final AppSettings settings = AppSettingsScope.of(context);
    final String vendor = _manufacturer.toLowerCase();
    final bool oemPopup =
        _backgroundPopupAllowed == null &&
        (vendor.contains('oppo') ||
            vendor.contains('realme') ||
            vendor.contains('oneplus') ||
            vendor.contains('vivo') ||
            vendor.contains('iqoo'));
    final bool oemPopupDone = settings.backgroundPopupGuideOpened;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              s.fullScreenGuideTitle,
              style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              s.fullScreenGuideDesc,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _permissionRow(
              context,
              key: const Key('full_screen_guide_allow'),
              icon: Icons.fullscreen_rounded,
              title: s.settingsFullScreenAllowRow,
              subtitle: allowed
                  ? s.fullScreenGuideAllowed
                  : s.settingsFullScreenAllowSub,
              allowed: allowed,
              open: widget.guard.openFullScreenIntentSettings,
            ),
            if (_overlayAllowed != null) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('overlay_guide_allow'),
                icon: Icons.layers_outlined,
                title: s.overlayGuideRow,
                subtitle: _overlayAllowed == true
                    ? s.fullScreenGuideAllowed
                    : s.overlayGuideSub,
                allowed: _overlayAllowed == true,
                open: widget.guard.openOverlaySettings,
              ),
            ],
            if (_exactAllowed != null) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('exact_alarm_guide_allow'),
                icon: Icons.alarm_rounded,
                title: s.exactAlarmGuideRow,
                subtitle: exactAllowed
                    ? s.fullScreenGuideAllowed
                    : s.exactAlarmGuideSub,
                allowed: exactAllowed,
                open: widget.guard.openExactAlarmSettings,
              ),
            ],
            if (_batteryOptimized != null) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('battery_policy_guide_allow'),
                icon: Icons.battery_saver_outlined,
                title: s.backgroundGuideBattery,
                subtitle: _batteryOptimized!
                    ? s.backgroundGuideBatteryOff
                    : s.backgroundGuideBatteryOn,
                allowed: !_batteryOptimized!,
                // MIUI 的「省电策略」在应用信息页里，AOSP 的电池优化列表没有这一项。
                open: _lockScreenAllowed != null
                    ? widget.guard.openAppSettings
                    : widget.guard.openBatterySettings,
              ),
            ],
            if (_backgroundRestricted == true) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('background_restricted_guide_allow'),
                icon: Icons.run_circle_outlined,
                title: s.backgroundRestrictedRow,
                subtitle: s.backgroundRestrictedSub,
                allowed: false,
                open: widget.guard.openBackgroundSettings,
              ),
            ],
            if (_lockScreenAllowed != null) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('lock_screen_guide_allow'),
                icon: Icons.lock_outline_rounded,
                title: s.miuiLockScreenRow,
                subtitle: lockScreenAllowed
                    ? s.fullScreenGuideAllowed
                    : s.miuiLockScreenSub,
                allowed: lockScreenAllowed,
                open: widget.guard.openAppSettings,
              ),
            ],
            if (_backgroundPopupAllowed != null) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('bg_popup_guide_allow'),
                icon: Icons.picture_in_picture_alt_outlined,
                title: s.miuiBgPopupRow,
                subtitle: popupAllowed
                    ? s.fullScreenGuideAllowed
                    : s.miuiBgPopupSub,
                allowed: popupAllowed,
                open: widget.guard.openAppSettings,
              ),
            ],
            if (oemPopup) ...<Widget>[
              const SizedBox(height: 10),
              _permissionRow(
                context,
                key: const Key('oem_bg_popup_guide_allow'),
                icon: Icons.picture_in_picture_alt_outlined,
                title: s.miuiBgPopupRow,
                subtitle: oemPopupDone
                    ? s.fullScreenGuideAllowed
                    : s.oemBgPopupSub,
                allowed: oemPopupDone,
                open: widget.guard.openBackgroundPopupSettings,
                onOpened: settings.markBackgroundPopupGuideOpened,
              ),
            ],
            if (LocalReminderScope.maybeOf(context) != null) ...<Widget>[
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  key: const Key('full_screen_test_reminder'),
                  onPressed: _busy ? null : _scheduleTest,
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: Text(s.fullScreenTestAction),
                  style: TextButton.styleFrom(foregroundColor: c.accentOrange),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.bgPrimary,
                  foregroundColor: c.textOnPrimary,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  s.backgroundGuideDone,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textOnPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
