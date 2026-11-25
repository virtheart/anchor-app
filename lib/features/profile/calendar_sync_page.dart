import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/calendar_sync.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// L · 设备日历同步：开关、状态与手动同步。
class CalendarSyncPage extends StatefulWidget {
  const CalendarSyncPage({super.key, this.service});

  /// 测试注入；正常从 [CalendarSyncScope] 取。
  final CalendarSyncService? service;

  @override
  State<CalendarSyncPage> createState() => _CalendarSyncPageState();
}

class _CalendarSyncPageState extends State<CalendarSyncPage> {
  bool _working = false;

  CalendarSyncService? _service(BuildContext context) =>
      widget.service ?? CalendarSyncScope.maybeOf(context);

  Future<void> _enable(
    CalendarSyncService service,
    TaskStore tasks,
    AppSettings settings,
  ) async {
    setState(() => _working = true);
    final CalendarSyncResult result = await service.enable(tasks.allTasks);
    if (!mounted) return;
    setState(() => _working = false);
    if (result.permissionDenied) {
      settings.setCalendarSync(false);
      await _showPermissionDenied(service);
      return;
    }
    if (!result.ok) {
      _notice(AppStrings.of(context).calendarSyncFailed);
      return;
    }
    settings.setCalendarSync(true);
    settings.setCalendarLastSync(service.lastSyncedAt);
    _notice(
      AppStrings.of(context)
          .calendarSyncSummary(result.created, result.updated, result.removed),
    );
  }

  Future<void> _disable(
    CalendarSyncService service,
    AppSettings settings,
  ) async {
    final AppStrings s = AppStrings.of(context);
    final bool confirmed = await AnchorDialog.show(
      context,
      title: s.calendarSyncDisable,
      description: s.calendarSyncDisableNote,
      primaryLabel: s.calendarSyncDisable,
      secondaryLabel: s.cancelLabel,
      icon: Icons.calendar_month_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _working = true);
    await service.disable();
    if (!mounted) return;
    setState(() => _working = false);
    settings.setCalendarSync(false);
    settings.setCalendarLastSync(null);
  }

  Future<void> _syncNow(
    CalendarSyncService service,
    TaskStore tasks,
    AppSettings settings,
  ) async {
    setState(() => _working = true);
    final CalendarSyncResult result = await service.sync(
      tasks.allTasks,
      force: true,
    );
    if (!mounted) return;
    setState(() => _working = false);
    if (result.permissionDenied) {
      await _showPermissionDenied(service);
      return;
    }
    if (!result.ok) {
      _notice(AppStrings.of(context).calendarSyncFailed);
      return;
    }
    settings.setCalendarLastSync(service.lastSyncedAt);
    _notice(
      AppStrings.of(context)
          .calendarSyncSummary(result.created, result.updated, result.removed),
    );
  }

  Future<void> _showPermissionDenied(CalendarSyncService service) async {
    final AppStrings s = AppStrings.of(context);
    final bool open = await AnchorDialog.show(
      context,
      title: s.settingCalendarSync,
      description: s.calendarSyncPermissionDenied,
      primaryLabel: s.calendarSyncOpenSettings,
      secondaryLabel: s.cancelLabel,
      icon: Icons.calendar_month_outlined,
    );
    if (open) await service.openSystemSettings();
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final CalendarSyncService? service = _service(context);
    final TaskStore tasks = TaskStoreScope.of(context);
    final bool supported = service?.supported ?? false;

    return SettingsPageScaffold(
      title: s.calendarSyncTitle,
      children: <Widget>[
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            s.calendarSyncIntro,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (!supported)
          SettingsCard(
            child: Text(
              s.calendarSyncUnsupported,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          )
        else if (service == null)
          const SizedBox.shrink()
        else
          ListenableBuilder(
            listenable: service,
            builder: (BuildContext context, Widget? _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SettingsSection(
                  label: s.settingsApp,
                  rows: <Widget>[
                    SettingsRow(
                      icon: Icons.calendar_month_outlined,
                      title: s.settingCalendarSync,
                      subtitle: settings.calendarSync
                          ? '${service.trackedCount} ${s.calendarSyncTasksCount}'
                          : s.settingCalendarSyncSub,
                      trailing: AnchorSwitch(
                        value: settings.calendarSync,
                        label: s.settingCalendarSync,
                        onChanged: (bool value) {
                          if (_working) return;
                          if (value) {
                            _enable(service, tasks, settings);
                          } else {
                            _disable(service, settings);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (settings.calendarSync) ...<Widget>[
                  _statusCard(context, s, service, settings),
                  const SizedBox(height: 18),
                  AnchorActionButton(
                    label: s.calendarSyncNow,
                    icon: Icons.sync,
                    outlined: true,
                    onTap: _working
                        ? () {}
                        : () => _syncNow(service, tasks, settings),
                  ),
                  const SizedBox(height: 10),
                  AnchorActionButton(
                    label: s.calendarSyncDisable,
                    destructive: true,
                    onTap: _working ? () {} : () => _disable(service, settings),
                  ),
                ] else ...<Widget>[
                  const SizedBox(height: 2),
                  AnchorActionButton(
                    label: s.calendarSyncEnable,
                    icon: Icons.event_available,
                    onTap: _working
                        ? () {}
                        : () => _enable(service, tasks, settings),
                  ),
                ],
              ],
            ),
          ),
        if (_working) ...<Widget>[
          const SizedBox(height: 18),
          const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      ],
    );
  }

  Widget _statusCard(
    BuildContext context,
    AppStrings s,
    CalendarSyncService service,
    AppSettings settings,
  ) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    // 后台同步只更新 service 里的时间，持久化字段仅作冷启动兜底。
    final DateTime? last = service.lastSyncedAt ?? settings.calendarLastSync;
    final String lastLabel;
    if (last == null) {
      lastLabel = s.calendarSyncNever;
    } else {
      final String time = TimeOfDay.fromDateTime(last).format(context);
      lastLabel =
          '${MaterialLocalizations.of(context).formatMediumDate(last)} $time';
    }
    final CalendarSyncResult? result = service.lastResult;
    final String? summary = result == null
        ? null
        : s.calendarSyncSummary(result.created, result.updated, result.removed);

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${s.calendarSyncLast} · $lastLabel',
            style: AppTextStyles.bodySmallMedium.copyWith(color: c.textPrimary),
          ),
          if (summary != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              summary,
              style: AppTextStyles.captionRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ],
          if (service.lastError != null &&
              service.lastError != 'permission_denied') ...<Widget>[
            const SizedBox(height: 6),
            Text(
              s.calendarSyncFailed,
              style: AppTextStyles.captionRegular.copyWith(color: c.textDanger),
            ),
          ],
        ],
      ),
    );
  }
}
