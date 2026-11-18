import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/focus/focus_models.dart';
import 'package:anchor_app/features/focus/focus_sound_sheet.dart';
import 'package:anchor_app/features/focus/widgets/focus_ring.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:anchor_app/widgets/priority_badge.dart';

/// F · Focus 的完整流程：F01 设置 → F02 专注 → F03 休息 → F04 完成 → F05 音效。
///
/// 之前 C07/C08 的「专注 25 分钟」只是在自己的按钮里跑了一个本地倒计时，
/// 没有 F 分区的设置页、进度环、休息与完成回执。现在四个阶段在同一个路由里
/// 切换，结束时通过 [FocusOutcome] 告诉任务详情是否需要勾选完成。
class FocusFlowPage extends StatefulWidget {
  const FocusFlowPage({
    super.key,
    required this.strings,
    required this.task,
    this.initialMinutes = 25,
    this.totalSessions = 4,
  });

  static const Key startKey = Key('focus_start');
  static const Key pauseKey = Key('focus_pause');
  static const Key stopKey = Key('focus_stop');
  static const Key skipKey = Key('focus_skip');
  static const Key completeDoneKey = Key('focus_complete_done');
  static const Key completeNotYetKey = Key('focus_complete_not_yet');
  static const Key breakBackKey = Key('focus_break_back');
  static const Key breakSkipKey = Key('focus_break_skip');

  /// 停止键必须持续按住这么久、进度圈走满才会结束专注。
  static const Duration stopHoldDuration = Duration(milliseconds: 1400);
  static const Key rootGuardKey = Key('focus_root_guard');

  final AppStrings strings;
  final FocusTask task;
  final int initialMinutes;
  final int totalSessions;

  static Future<FocusOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    required FocusTask task,
  }) => Navigator.of(context).push<FocusOutcome>(
    MaterialPageRoute<FocusOutcome>(
      builder: (BuildContext _) => FocusFlowPage(strings: strings, task: task),
    ),
  );

  @override
  State<FocusFlowPage> createState() => _FocusFlowPageState();
}

enum _Phase { setup, focus, breakTime, complete }

class _FocusFlowPageState extends State<FocusFlowPage> {
  static const List<int> _durations = <int>[15, 25, 50, 90];
  static const List<int> _breakChoices = <int>[5, 10, 15, 0];

  _Phase _phase = _Phase.setup;
  late int _minutes = widget.initialMinutes;
  int _breakMinutes = 5;
  int _session = 1;
  bool _silenced = true;
  FocusSound _sound = FocusSound.rain;
  double _volume = 0.4;

  Duration _remaining = Duration.zero;
  Timer? _ticker;
  bool _running = false;

  /// 休息结束后回到设置页（F04 的 Take a break），否则回到下一轮专注。
  bool _breakReturnsToSetup = false;

  bool _nextSubtaskDone = false;
  FocusStore? _focus;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _focus = FocusStoreScope.maybeOf(context);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int get _phaseTotalMinutes =>
      _phase == _Phase.breakTime ? _breakMinutes : _minutes;

  /// 专注和休息进行中都不允许返回，只能走停止 / 跳过休息。
  bool get _locked => _phase == _Phase.focus || _phase == _Phase.breakTime;

  void _showLockedHint(AppStrings s) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.focusLockedHint),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted || !_running) return;
      if (_remaining.inSeconds <= 1) {
        _phaseEnded();
        return;
      }
      setState(() => _remaining -= const Duration(seconds: 1));
    });
  }

  void _startFocus() {
    setState(() {
      _phase = _Phase.focus;
      _session = 1;
      _remaining = Duration(minutes: _minutes);
      _running = true;
      _nextSubtaskDone = false;
      _breakReturnsToSetup = false;
    });
    _startTicker();
  }

  void _phaseEnded() {
    _ticker?.cancel();
    if (_phase == _Phase.focus) {
      unawaited(_recordFocus(_minutes));
      if (_session >= widget.totalSessions) {
        _finish();
        return;
      }
      setState(() {
        _session += 1;
        _phase = _Phase.breakTime;
        _remaining = Duration(minutes: _breakMinutes);
        _running = true;
      });
      _startTicker();
      return;
    }

    if (_phase == _Phase.breakTime) {
      if (_breakReturnsToSetup || _session >= widget.totalSessions) {
        setState(() {
          _phase = _Phase.setup;
          _running = false;
          _breakReturnsToSetup = false;
          _session = 1;
          _remaining = Duration.zero;
        });
        return;
      }
      setState(() {
        _phase = _Phase.focus;
        _remaining = Duration(minutes: _minutes);
        _running = true;
      });
      _startTicker();
    }
  }

  void _finish() {
    _ticker?.cancel();
    setState(() {
      _phase = _Phase.complete;
      _running = false;
      _remaining = Duration.zero;
    });
  }

  /// 提前停止也按整分钟记录，不足一分钟不落库。
  void _stop() {
    if (_phase == _Phase.focus) {
      final int elapsed = (_minutes * 60 - _remaining.inSeconds) ~/ 60;
      if (elapsed >= 1) unawaited(_recordFocus(elapsed));
    }
    _finish();
  }

  Future<void> _recordFocus(int minutes) async {
    final FocusStore? store = _focus;
    if (store == null || minutes < 1) return;
    try {
      await store.recordSession(taskId: widget.task.taskId, minutes: minutes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).focusRecordFailed)),
      );
    }
  }

  void _pause() {
    if (_running) {
      _ticker?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _startTicker();
    }
  }

  void _backToFocus() {
    _ticker?.cancel();
    if (_breakReturnsToSetup || _session >= widget.totalSessions) {
      setState(() {
        _phase = _Phase.setup;
        _running = false;
        _breakReturnsToSetup = false;
        _session = 1;
        _remaining = Duration.zero;
      });
      return;
    }
    setState(() {
      _phase = _Phase.focus;
      _remaining = Duration(minutes: _minutes);
      _running = true;
    });
    _startTicker();
  }

  void _takeBreak() {
    _ticker?.cancel();
    setState(() {
      _phase = _Phase.breakTime;
      _remaining = Duration(minutes: _breakMinutes);
      _running = true;
      _breakReturnsToSetup = true;
    });
    _startTicker();
  }

  void _startAnother() {
    _ticker?.cancel();
    setState(() {
      _phase = _Phase.setup;
      _running = false;
      _session = 1;
      _remaining = Duration.zero;
      _nextSubtaskDone = false;
      _breakReturnsToSetup = false;
    });
  }

  void _close() => Navigator.of(context).pop(const FocusOutcome());

  void _markDone() =>
      Navigator.of(context).pop(const FocusOutcome(taskDone: true));

  Future<void> _openSound() async {
    await FocusSoundSheet.show(
      context,
      strings: widget.strings,
      sound: _sound,
      volume: _volume,
      onChanged: (FocusSoundSelection value) => setState(() {
        _sound = value.sound;
        _volume = value.volume;
      }),
    );
  }

  void _cycleBreak() => setState(() {
    final int index = _breakChoices.indexOf(_breakMinutes);
    _breakMinutes = _breakChoices[(index + 1) % _breakChoices.length];
  });

  Future<void> _openSessionMenu() async {
    final AppStrings s = widget.strings;
    final bool? end = await AnchorSheet.show<bool>(
      context,
      height: 168,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Builder(
          builder: (BuildContext sheetContext) => Column(
            children: <Widget>[
              CaptureNavRow(
                icon: Icons.stop_circle_outlined,
                label: s.focusEndSession,
                value: '',
                showChevron: false,
                onTap: () => Navigator.of(sheetContext).pop(true),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || end != true) return;
    _finish();
  }

  void _showTodaySummary() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.strings.focusGoalSummary(75, 120)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return PopScope(
      key: FocusFlowPage.rootGuardKey,
      canPop: !_locked,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop) return;
        _showLockedHint(s);
      },
      child: Scaffold(
        backgroundColor: c.bgCanvas,
        body: SafeArea(
          top: false,
          child: switch (_phase) {
            _Phase.setup => _setup(s, c),
            _Phase.focus || _Phase.breakTime => _runningView(s, c),
            _Phase.complete => _complete(s, c),
          },
        ),
      ),
    );
  }

  // ── F01 ───────────────────────────────────────────────────────────────────
  Widget _setup(AppStrings s, AppSemanticColors c) {
    return Column(
      children: <Widget>[
        _topBar(
          title: s.focusPageTitle,
          leading: Icons.close_rounded,
          onLeading: _close,
          trailing: <Widget>[
            AnchorRoundIconButton(
              icon: Icons.schedule_rounded,
              label: s.focusToday,
              size: 48,
              onTap: _showTodaySummary,
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            children: <Widget>[
              _taskChip(s, c),
              const SizedBox(height: 24),
              Center(
                child: FocusRing(
                  progress: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        s.captureFocusRemaining(Duration(minutes: _minutes)),
                        style: AppTextStyles.displayLarge.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        s.focusReady,
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: <Widget>[
                  for (int i = 0; i < _durations.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _durationCard(_durations[i], s, c)),
                  ],
                ],
              ),
              const SizedBox(height: 24),
              _settingsCard(s, c),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.paddingOf(context).bottom + 12,
          ),
          child: AnchorActionButton(
            key: FocusFlowPage.startKey,
            label: s.focusStart,
            icon: Icons.play_arrow_rounded,
            onTap: _startFocus,
          ),
        ),
      ],
    );
  }

  Widget _durationCard(int minutes, AppStrings s, AppSemanticColors c) {
    final bool selected = _minutes == minutes;
    return Semantics(
      button: true,
      selected: selected,
      label: s.focusMinutesShort(minutes),
      child: GestureDetector(
        onTap: () => setState(() => _minutes = minutes),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: selected ? null : Border.all(color: c.borderSubtle),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                '$minutes',
                style: AppTextStyles.numberMedium.copyWith(
                  color: selected ? c.textOnPrimary : c.textPrimary,
                ),
              ),
              Text(
                s.focusMinutesShort(minutes).replaceFirst('$minutes ', ''),
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: selected ? c.textOnPrimary : c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingsCard(AppStrings s, AppSemanticColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          _settingRow(
            c,
            icon: Icons.notifications_off_outlined,
            label: s.focusSilenceNotifications,
            trailing: _toggle(c),
          ),
          _divider(c),
          _settingRow(
            c,
            icon: Icons.headphones_outlined,
            label: s.focusSoundLabel,
            value: _sound.label(s),
            onTap: _openSound,
          ),
          _divider(c),
          _settingRow(
            c,
            icon: Icons.replay_rounded,
            label: s.focusBreaksLabel,
            value: s.focusBreakAfterEach(_breakMinutes),
            onTap: _cycleBreak,
          ),
        ],
      ),
    );
  }

  Widget _settingRow(
    AppSemanticColors c, {
    required IconData icon,
    required String label,
    String? value,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 66,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: c.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              if (value != null) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  value,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
              if (onTap != null) ...<Widget>[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: c.borderStrong,
                ),
              ],
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle(AppSemanticColors c) {
    return Semantics(
      toggled: _silenced,
      child: GestureDetector(
        onTap: () => setState(() => _silenced = !_silenced),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 51,
          height: 31,
          padding: const EdgeInsets.all(2),
          alignment: _silenced ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: _silenced ? c.bgPrimary : c.borderStrong,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Container(
            width: 27,
            height: 27,
            decoration: BoxDecoration(
              // bgPrimary 在浅色下是黑、深色下是白，用 textOnPrimary 反相。
              color: c.textOnPrimary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider(AppSemanticColors c) =>
      Divider(height: 1, thickness: 1, color: c.borderSubtle);

  // ── F02 / F03 ─────────────────────────────────────────────────────────────
  Widget _runningView(AppStrings s, AppSemanticColors c) {
    final bool onBreak = _phase == _Phase.breakTime;
    final double progress = _phaseTotalMinutes == 0
        ? 0
        : (_remaining.inSeconds / (_phaseTotalMinutes * 60)).clamp(0.0, 1.0);

    return Column(
      children: <Widget>[
        _topBar(
          title: onBreak
              ? s.focusBreakTitle
              : s.focusSessionOf(_session, widget.totalSessions),
          // 专注中不提供任何返回入口：只能长按停止。休息可以显式关闭。
          leading: onBreak ? Icons.keyboard_arrow_down_rounded : null,
          onLeading: onBreak ? _close : null,
          trailing: onBreak
              ? <Widget>[
                  AnchorRoundIconButton(
                    icon: Icons.more_horiz_rounded,
                    label: s.captureMore,
                    size: 48,
                    onTap: _openSessionMenu,
                  ),
                ]
              : const <Widget>[],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            children: <Widget>[
              if (onBreak) Center(child: _breakPill(s, c)) else _taskChip(s, c),
              const SizedBox(height: 22),
              Center(
                child: FocusRing(
                  progress: progress,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        s.captureFocusRemaining(_remaining),
                        style: AppTextStyles.displayLarge.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        onBreak
                            ? s.focusOfBreak(_breakMinutes)
                            : s.focusOfDuration(_minutes),
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (!onBreak)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _statusPill(
                      c,
                      key: const Key('focus_silence_pill'),
                      icon: _silenced
                          ? Icons.notifications_off_outlined
                          : Icons.notifications_active_outlined,
                      label: _silenced
                          ? s.focusSilenced
                          : s.focusNotificationsOn,
                      onTap: () => setState(() => _silenced = !_silenced),
                    ),
                    _statusPill(
                      c,
                      key: const Key('focus_sound_pill'),
                      icon: Icons.headphones_outlined,
                      label: _sound == FocusSound.off
                          ? '${s.focusSoundLabel} · ${s.focusSoundOff}'
                          : s.focusSoundVolume(
                              _sound.label(s),
                              (_volume * 100).round(),
                            ),
                      onTap: _openSound,
                    ),
                  ],
                )
              else
                _breakSuggestions(s, c),
              if (!onBreak &&
                  (widget.task.nextSubtask?.isNotEmpty ?? false)) ...<Widget>[
                const SizedBox(height: 18),
                _nextSubtask(s, c),
              ],
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.paddingOf(context).bottom + 12,
          ),
          child: onBreak ? _breakActions(s, c) : _focusControls(s, c),
        ),
      ],
    );
  }

  Widget _focusControls(AppStrings s, AppSemanticColors c) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            _HoldToStopButton(
              key: FocusFlowPage.stopKey,
              label: s.focusHoldToStop,
              onCompleted: _stop,
            ),
            Semantics(
              button: true,
              child: GestureDetector(
                key: FocusFlowPage.pauseKey,
                onTap: _pause,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: c.bgPrimary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 36,
                    color: c.textOnPrimary,
                  ),
                ),
              ),
            ),
            _roundControl(
              key: FocusFlowPage.skipKey,
              icon: Icons.skip_next_rounded,
              size: 64,
              onTap: () => setState(() => _nextSubtaskDone = true),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.focusHoldToStop,
          style: AppTextStyles.bodySmallRegular.copyWith(color: c.textTertiary),
        ),
      ],
    );
  }

  Widget _roundControl({
    required Key key,
    required IconData icon,
    required double size,
    required VoidCallback onTap,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: c.bgSurface,
            shape: BoxShape.circle,
            border: Border.all(color: c.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 24, color: c.textPrimary),
        ),
      ),
    );
  }

  Widget _statusPill(
    AppSemanticColors c, {
    Key? key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: c.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: c.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _breakPill(AppStrings s, AppSemanticColors c) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_outlined, size: 18, color: c.textPrimary),
          const SizedBox(width: 8),
          Text(
            s.focusBreakPill,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakSuggestions(AppStrings s, AppSemanticColors c) {
    final List<(IconData, String)> ideas = <(IconData, String)>[
      (Icons.water_drop_outlined, s.focusDrinkWater),
      (Icons.monitor_heart_outlined, s.focusStretch),
      (Icons.wb_sunny_outlined, s.focusLookOutside),
    ];
    return Row(
      children: <Widget>[
        for (int i = 0; i < ideas.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 88,
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    alignment: Alignment.center,
                    child: Icon(ideas[i].$1, size: 18, color: c.textPrimary),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    ideas[i].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _breakActions(AppStrings s, AppSemanticColors c) {
    return Row(
      children: <Widget>[
        Expanded(
          child: AnchorActionButton(
            key: FocusFlowPage.breakSkipKey,
            label: s.focusSkipBreak,
            outlined: true,
            onTap: _backToFocus,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnchorActionButton(
            key: FocusFlowPage.breakBackKey,
            label: s.focusBackToFocus,
            icon: Icons.play_arrow_rounded,
            onTap: _backToFocus,
          ),
        ),
      ],
    );
  }

  Widget _nextSubtask(AppStrings s, AppSemanticColors c) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            s.focusNextSubtask,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => setState(() => _nextSubtaskDone = !_nextSubtaskDone),
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: <Widget>[
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: _nextSubtaskDone ? c.bgPrimary : null,
                    borderRadius: BorderRadius.circular(7),
                    border: _nextSubtaskDone
                        ? null
                        : Border.all(color: c.borderStrong, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: _nextSubtaskDone
                      ? Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: c.textOnPrimary,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.task.nextSubtask!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: _nextSubtaskDone ? c.textTertiary : c.textPrimary,
                      decoration: _nextSubtaskDone
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── F04 ───────────────────────────────────────────────────────────────────
  Widget _complete(AppStrings s, AppSemanticColors c) {
    final int todayMinutes = _focus == null
        ? 50 + _minutes
        : (_focus!.summary?.focusMinutesToday ?? _minutes);

    return Column(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 8,
            20,
            0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnchorRoundIconButton(
              icon: Icons.close_rounded,
              label: s.cancelLabel,
              size: 48,
              onTap: _close,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            children: <Widget>[
              Text(
                s.focusCompleteLabel,
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '$_minutes',
                    style: AppTextStyles.displayLarge.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        s.focusMinutesFocusedUnit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingH2.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _todayCard(s, c, todayMinutes),
              const SizedBox(height: 16),
              _finishCard(s, c),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.paddingOf(context).bottom + 12,
          ),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: AnchorActionButton(
                      label: s.focusTakeBreak,
                      outlined: true,
                      onTap: _takeBreak,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnchorActionButton(
                      label: s.focusStartAnother,
                      icon: Icons.play_arrow_rounded,
                      onTap: _startAnother,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _todayCard(AppStrings s, AppSemanticColors c, int minutes) {
    final int filled = (minutes / 15).round().clamp(0, 8);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                s.focusToday,
                style: AppTextStyles.bodyLargeMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                s.focusGoalSummary(minutes, 120),
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              for (int i = 0; i < 8; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: i < filled ? c.bgPrimary : c.bgSubtle,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text(
                '9 AM',
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
              const Spacer(),
              Text(
                s.focusNow,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _finishCard(AppStrings s, AppSemanticColors c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            s.focusDidYouFinish,
            style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.borderStrong, width: 1.5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          color: widget.task.highlighted
                              ? c.highlightMarker
                              : Colors.transparent,
                          child: Text(
                            widget.task.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyLargeMedium.copyWith(
                              color: widget.task.highlighted
                                  ? c.highlightOnMarker
                                  : c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: c.textTertiary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.task.timeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmallRegular.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                          if (widget.task.projectLabel.isNotEmpty) ...<Widget>[
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: c.accentSky,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                widget.task.projectLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmallRegular.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                          ],
                          if (widget
                              .task
                              .subtaskProgress
                              .isNotEmpty) ...<Widget>[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.checklist_rounded,
                              size: 14,
                              color: c.textTertiary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              widget.task.subtaskProgress,
                              style: AppTextStyles.bodySmallRegular.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.task.priority != null) ...<Widget>[
                  const SizedBox(width: 8),
                  PriorityBadge(priority: widget.task.priority!),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: AnchorActionButton(
                  key: FocusFlowPage.completeNotYetKey,
                  label: s.focusNotYet,
                  outlined: true,
                  onTap: _close,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnchorActionButton(
                  key: FocusFlowPage.completeDoneKey,
                  label: s.focusMarkDone,
                  icon: Icons.check_rounded,
                  onTap: _markDone,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 共用 ──────────────────────────────────────────────────────────────────
  Widget _topBar({
    required String title,
    IconData? leading,
    VoidCallback? onLeading,
    List<Widget> trailing = const <Widget>[],
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 8,
        20,
        0,
      ),
      child: AnchorPageTopBar(
        title: title,
        leadingIcon: leading ?? Icons.arrow_back,
        showLeading: leading != null && onLeading != null,
        onBack: onLeading,
        trailing: trailing,
      ),
    );
  }

  Widget _taskChip(AppStrings s, AppSemanticColors c) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.borderStrong, width: 1.5),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  widget.task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLargeMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: c.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 长按停止：按住时外圈进度走满才触发，松手或滑走立即取消。
class _HoldToStopButton extends StatefulWidget {
  const _HoldToStopButton({
    super.key,
    required this.label,
    required this.onCompleted,
  });

  final String label;
  final VoidCallback onCompleted;

  @override
  State<_HoldToStopButton> createState() => _HoldToStopButtonState();
}

class _HoldToStopButtonState extends State<_HoldToStopButton>
    with SingleTickerProviderStateMixin {
  static const double _size = 64;
  static const double _ringGap = 7;

  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: FocusFlowPage.stopHoldDuration,
  )..addStatusListener(_onStatus);

  bool _fired = false;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _fired) return;
    _fired = true;
    unawaited(HapticFeedback.mediumImpact());
    widget.onCompleted();
  }

  void _begin() {
    _fired = false;
    _hold.forward(from: 0);
  }

  void _cancel() {
    if (_fired) return;
    _hold
      ..stop()
      ..value = 0;
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (TapDownDetails _) => _begin(),
        onTapUp: (TapUpDetails _) => _cancel(),
        onTapCancel: _cancel,
        child: AnimatedBuilder(
          animation: _hold,
          builder: (BuildContext context, Widget? _) {
            final double value = _hold.value;
            return SizedBox(
              width: _size + _ringGap * 2,
              height: _size + _ringGap * 2,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  if (value > 0)
                    SizedBox(
                      width: _size + _ringGap * 2,
                      height: _size + _ringGap * 2,
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 3,
                        color: c.accentOrange,
                        backgroundColor: c.borderSubtle,
                      ),
                    ),
                  Container(
                    width: _size,
                    height: _size,
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.borderDefault),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.stop_rounded,
                      size: 24,
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
