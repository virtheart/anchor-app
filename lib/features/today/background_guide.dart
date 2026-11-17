import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/background_guard.dart';

const BackgroundGuard backgroundGuard = BackgroundGuard();

/// 首页后台自启动引导卡。
///
/// 只在 Android 且系统确实还有可调项时出现：用户可随时「暂不」收起，设置页
/// 的通知设置里保留了常驻入口；所有系统页面都由用户点按后跳转，App 不读取、
/// 也不自动修改任何权限状态。
class BackgroundGuideCard extends StatefulWidget {
  const BackgroundGuideCard({super.key});

  @override
  State<BackgroundGuideCard> createState() => _BackgroundGuideCardState();
}

class _BackgroundGuideCardState extends State<BackgroundGuideCard>
    with WidgetsBindingObserver {
  BackgroundStatus? _status;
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
    if (!mounted) return;
    setState(() {
      _status = status;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final BackgroundStatus? status = _status;
    final AppSettings settings = AppSettingsScope.of(context);
    if (status == null ||
        settings.backgroundGuideDismissed ||
        (!status.batteryOptimized && !status.autostartKnown)) {
      return const SizedBox.shrink();
    }

    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        key: const Key('background_guide_card'),
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c.bgCanvas,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.notifications_active_outlined,
                    size: 20,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      s.backgroundGuideTitle,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('background_guide_dismiss'),
                  visualDensity: VisualDensity.compact,
                  tooltip: s.backgroundGuideLater,
                  icon: Icon(Icons.close, size: 18, color: c.textTertiary),
                  onPressed: () => settings.setBackgroundGuideDismissed(true),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                s.backgroundGuideBody,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  key: const Key('background_guide_later'),
                  onPressed: () => settings.setBackgroundGuideDismissed(true),
                  child: Text(
                    s.backgroundGuideLater,
                    style: AppTextStyles.bodySmallMedium.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton(
                  key: const Key('background_guide_action'),
                  onPressed: () async {
                    await showBackgroundGuideSheet(context, status: status);
                    settings.setBackgroundGuideDismissed(true);
                  },
                  child: Text(
                    s.backgroundGuideAction,
                    style: AppTextStyles.bodySmallMedium.copyWith(
                      color: c.textBrand,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 后台提醒设置弹层；首页引导卡和 L04 通知设置共用。
Future<void> showBackgroundGuideSheet(
  BuildContext context, {
  BackgroundStatus? status,
}) {
  return showModalBottomSheet<void>(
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
    if (!mounted) return;
    setState(() => _status = status);
  }

  Future<void> _open(Future<bool> Function() action) async {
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final BackgroundStatus? status = _status;
    final bool batteryAllowed = status?.batteryOptimized == false;
    final bool autostartKnown = status?.autostartKnown ?? false;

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
            _BackgroundOption(
              key: const Key('background_guide_autostart'),
              icon: Icons.power_settings_new,
              title: s.backgroundGuideAutostart,
              subtitle: autostartKnown
                  ? s.backgroundGuideAutostartSub
                  : s.backgroundGuideAutostartFallbackSub,
              onTap: _busy
                  ? null
                  : () => _open(backgroundGuard.openAutostartSettings),
            ),
            const SizedBox(height: 8),
            _BackgroundOption(
              key: const Key('background_guide_battery'),
              icon: Icons.battery_saver_outlined,
              title: s.backgroundGuideBattery,
              subtitle: batteryAllowed
                  ? s.backgroundGuideBatteryOn
                  : s.backgroundGuideBatteryOff,
              done: batteryAllowed,
              onTap: _busy || batteryAllowed
                  ? null
                  : () => _open(backgroundGuard.openBatterySettings),
            ),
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
