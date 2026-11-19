import 'package:anchor_app/widgets/anchor_sheet.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/background_guard.dart';
import 'package:anchor_app/core/notification_permission.dart';

const BackgroundGuard backgroundGuard = BackgroundGuard();
const NotificationPermission notificationPermission = NotificationPermission();

bool _isMiui(String manufacturer) {
  final String key = manufacturer.toLowerCase();
  return key.contains('xiaomi') ||
      key.contains('redmi') ||
      key.contains('poco');
}

/// OPPO / vivo 把「后台弹出界面」放在自家权限管理里，没有公开读取 API，
/// 只能用「用户是否打开过引导」兜底，避免首页永远提示。
bool _oemNeedsPopupGuide(String manufacturer) {
  final String key = manufacturer.toLowerCase();
  return key.contains('oppo') ||
      key.contains('realme') ||
      key.contains('oneplus') ||
      key.contains('vivo') ||
      key.contains('iqoo');
}

/// 首页权限引导入口。
///
/// 只在 Android 且系统确实还有可调项时出现；点击直接弹出底部面板，所有
/// 跳转都在面板里由用户点按触发，App 不读取、也不自动修改任何权限状态。
class BackgroundGuideCard extends StatefulWidget {
  const BackgroundGuideCard({super.key});

  @override
  State<BackgroundGuideCard> createState() => _BackgroundGuideCardState();
}

class _BackgroundGuideCardState extends State<BackgroundGuideCard>
    with WidgetsBindingObserver {
  BackgroundStatus? _status;
  bool? _fullScreenAllowed;
  bool? _exactAllowed;
  bool? _notificationsAllowed;
  bool _loaded = false;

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
    final BackgroundStatus? status = await backgroundGuard.status();
    final bool? fullScreen = await backgroundGuard.fullScreenAllowed();
    final bool? exact = await backgroundGuard.exactAlarmAllowed();
    final bool? notifications = await notificationPermission.status();
    if (!mounted) return;
    setState(() {
      _status = status;
      _fullScreenAllowed = fullScreen;
      _exactAllowed = exact;
      _notificationsAllowed = notifications;
      _loaded = true;
    });
  }

  bool _needsAttention(AppSettings settings) {
    final BackgroundStatus? status = _status;
    if (status == null) return false;
    final bool? autostartAllowed = status.autostartAllowed;
    // MIUI 能读真实开关；读不到的 ROM 才退回「用户是否打开过引导」。
    final bool autostartBlocked = autostartAllowed == null
        ? (status.autostartKnown && !settings.autostartGuideOpened)
        : !autostartAllowed;
    final bool oemPopupBlocked =
        status.backgroundPopupAllowed == null &&
        _oemNeedsPopupGuide(status.manufacturer) &&
        !settings.backgroundPopupGuideOpened;
    return _notificationsAllowed == false ||
        status.batteryOptimized ||
        status.backgroundRestricted == true ||
        status.overlayAllowed == false ||
        autostartBlocked ||
        oemPopupBlocked ||
        status.lockScreenAllowed == false ||
        status.backgroundPopupAllowed == false ||
        _fullScreenAllowed == false ||
        _exactAllowed == false;
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final BackgroundStatus? status = _status;
    if (status == null) return const SizedBox.shrink();
    final AppSettings settings = AppSettingsScope.of(context);
    if (!_needsAttention(settings)) return const SizedBox.shrink();

    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: c.accentOrangeSubtle,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          key: const Key('permission_guide_entry'),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => showBackgroundGuideSheet(context, status: status),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.accentOrange.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: c.accentOrange,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                    color: c.textOnPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s.permissionGuideEntryTitle,
                        style: AppTextStyles.bodyMediumMedium.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.permissionGuideEntrySub,
                        style: AppTextStyles.captionRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 20, color: c.accentOrange),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 后台提醒设置弹层；首页入口和 L04 通知设置共用。
Future<void> showBackgroundGuideSheet(
  BuildContext context, {
  BackgroundStatus? status,
}) {
  return AnchorSheet.showAdaptive<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppSemanticColors.of(context).bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
    ),
    builder: (BuildContext context) =>
        _BackgroundGuideSheet(initialStatus: status),
  );
}

class _BackgroundGuideSheet extends StatefulWidget {
  const _BackgroundGuideSheet({this.initialStatus});

  final BackgroundStatus? initialStatus;

  @override
  State<_BackgroundGuideSheet> createState() => _BackgroundGuideSheetState();
}

class _BackgroundGuideSheetState extends State<_BackgroundGuideSheet>
    with WidgetsBindingObserver {
  BackgroundStatus? _status;
  bool? _fullScreenAllowed;
  bool? _exactAllowed;
  bool? _notificationsAllowed;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _status = widget.initialStatus;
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
    final BackgroundStatus? status = await backgroundGuard.status();
    final bool? fullScreen = await backgroundGuard.fullScreenAllowed();
    final bool? exact = await backgroundGuard.exactAlarmAllowed();
    final bool? notifications = await notificationPermission.status();
    if (!mounted) return;
    setState(() {
      _status = status;
      _fullScreenAllowed = fullScreen;
      _exactAllowed = exact;
      _notificationsAllowed = notifications;
    });
  }

  Future<void> _open(
    Future<bool> Function() action, {
    VoidCallback? onOpened,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final bool opened = await action();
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
    // 从系统页面返回后重新读一次真实状态，避免仍显示旧值。
    unawaited(_refresh());
  }

  Future<void> _requestNotifications() async {
    if (_busy) return;
    setState(() => _busy = true);
    final bool granted = await notificationPermission.request();
    if (!mounted) return;
    setState(() => _busy = false);
    await _refresh();
    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).notifPermissionDenied),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final BackgroundStatus? status = _status;
    final bool batteryAllowed = status?.batteryOptimized == false;
    final bool autostartKnown = status?.autostartKnown ?? false;
    final bool? autostartAllowed = status?.autostartAllowed;
    final bool autostartDone =
        autostartAllowed ?? (autostartKnown && settings.autostartGuideOpened);
    final String manufacturer = status?.manufacturer ?? '';
    final bool miui = _isMiui(manufacturer);
    final bool oemPopup = !miui && _oemNeedsPopupGuide(manufacturer);
    final bool oemPopupDone = settings.backgroundPopupGuideOpened;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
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
              s.backgroundGuideSheetTitle,
              style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              s.backgroundGuideSheetDesc,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            if (_notificationsAllowed == false) ...<Widget>[
              _BackgroundOption(
                key: const Key('background_guide_sheet_notifications'),
                icon: Icons.notifications_outlined,
                title: s.permissionNotifRow,
                subtitle: s.permissionNotifSub,
                onTap: _busy ? null : _requestNotifications,
              ),
              const SizedBox(height: 8),
            ],
            _BackgroundOption(
              key: const Key('background_guide_sheet_autostart'),
              icon: Icons.power_settings_new,
              title: s.backgroundGuideAutostart,
              subtitle: autostartDone
                  ? s.backgroundGuideAutostartOn
                  : autostartKnown
                  ? s.backgroundGuideAutostartSub
                  : s.backgroundGuideAutostartFallbackSub,
              done: autostartDone,
              onTap: _busy || autostartDone
                  ? null
                  : () => _open(
                      backgroundGuard.openAutostartSettings,
                      onOpened: settings.markAutostartGuideOpened,
                    ),
            ),
            const SizedBox(height: 8),
            _BackgroundOption(
              key: const Key('background_guide_sheet_battery'),
              icon: Icons.battery_saver_outlined,
              title: s.backgroundGuideBattery,
              subtitle: batteryAllowed
                  ? s.backgroundGuideBatteryOn
                  : s.backgroundGuideBatteryOff,
              done: batteryAllowed,
              onTap: _busy || batteryAllowed
                  ? null
                  // MIUI 的「省电策略」在应用信息页，AOSP 的电池优化列表里没有。
                  : () => _open(
                      miui
                          ? backgroundGuard.openAppSettings
                          : backgroundGuard.openBatterySettings,
                    ),
            ),
            if (status?.overlayAllowed == false) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_overlay'),
                icon: Icons.layers_outlined,
                title: s.overlayGuideRow,
                subtitle: s.overlayGuideSub,
                onTap: _busy
                    ? null
                    : () => _open(backgroundGuard.openOverlaySettings),
              ),
            ],
            if (_fullScreenAllowed == false) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_full_screen'),
                icon: Icons.fullscreen_rounded,
                title: s.settingsFullScreenAllowRow,
                subtitle: s.settingsFullScreenAllowSub,
                onTap: _busy
                    ? null
                    : () => _open(backgroundGuard.openFullScreenIntentSettings),
              ),
            ],
            if (status?.backgroundRestricted == true) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_background_restricted'),
                icon: Icons.run_circle_outlined,
                title: s.backgroundRestrictedRow,
                subtitle: s.backgroundRestrictedSub,
                onTap: _busy
                    ? null
                    : () => _open(backgroundGuard.openBackgroundSettings),
              ),
            ],
            if (_exactAllowed == false) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_exact_alarm'),
                icon: Icons.alarm_rounded,
                title: s.exactAlarmGuideRow,
                subtitle: s.exactAlarmGuideSub,
                onTap: _busy
                    ? null
                    : () => _open(backgroundGuard.openExactAlarmSettings),
              ),
            ],
            if (miui && status?.lockScreenAllowed != null) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_lock_screen'),
                icon: Icons.lock_outline_rounded,
                title: s.miuiLockScreenRow,
                subtitle: status!.lockScreenAllowed!
                    ? s.fullScreenGuideAllowed
                    : s.miuiLockScreenSub,
                done: status.lockScreenAllowed!,
                onTap: _busy || status.lockScreenAllowed!
                    ? null
                    : () => _open(backgroundGuard.openAppSettings),
              ),
            ],
            if (miui && status?.backgroundPopupAllowed != null) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_bg_popup'),
                icon: Icons.picture_in_picture_alt_outlined,
                title: s.miuiBgPopupRow,
                subtitle: status!.backgroundPopupAllowed!
                    ? s.fullScreenGuideAllowed
                    : s.miuiBgPopupSub,
                done: status.backgroundPopupAllowed!,
                onTap: _busy || status.backgroundPopupAllowed!
                    ? null
                    : () => _open(backgroundGuard.openAppSettings),
              ),
            ],
            if (oemPopup) ...<Widget>[
              const SizedBox(height: 8),
              _BackgroundOption(
                key: const Key('background_guide_sheet_oem_bg_popup'),
                icon: Icons.picture_in_picture_alt_outlined,
                title: s.miuiBgPopupRow,
                subtitle: oemPopupDone
                    ? s.fullScreenGuideAllowed
                    : s.oemBgPopupSub,
                done: oemPopupDone,
                onTap: _busy || oemPopupDone
                    ? null
                    : () => _open(
                        backgroundGuard.openBackgroundPopupSettings,
                        onOpened: settings.markBackgroundPopupGuideOpened,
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

class _BackgroundOption extends StatelessWidget {
  const _BackgroundOption({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.done = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Material(
      color: c.bgCanvas,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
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
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                done ? Icons.check_circle : Icons.chevron_right,
                size: 20,
                color: done ? c.textSuccess : c.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
