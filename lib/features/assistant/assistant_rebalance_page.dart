import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart' show ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H06：Rebalance（node 2016:3595）。
///
/// 请求 `/app/assistant/rebalance` 拿到未来 7 天真正的移动建议；用户可逐条
/// 开关，确认后通过 `InboxStore.rescheduleTask` 改任务日期。「Not now」直接
/// 退出，不改任何任务。
class AssistantRebalancePage extends StatefulWidget {
  const AssistantRebalancePage({
    super.key,
    required this.strings,
    this.inboxStore,
    this.api,
  });

  final AppStrings strings;
  final InboxStore? inboxStore;
  final AssistantApi? api;

  static const Key moreKey = Key('assistant_rebalance_more');
  static const Key moveKey = Key('assistant_rebalance_move');
  static const Key notNowKey = Key('assistant_rebalance_not_now');

  static Key toggleKey(int index) =>
      ValueKey<String>('assistant_rebalance_toggle_$index');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    InboxStore? inboxStore,
    AssistantApi? api,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantRebalancePage(
        strings: strings,
        inboxStore: inboxStore,
        api: api,
      ),
    ),
  );

  @override
  State<AssistantRebalancePage> createState() => _AssistantRebalancePageState();
}

class _MoveRow {
  _MoveRow({
    required this.title,
    required this.meta,
    this.taskId,
    this.toOn,
    this.time,
    this.minutes = 0,
    this.enabled = true,
  });

  final String title;
  final String meta;
  final String? taskId;
  final DateTime? toOn;
  final String? time;
  final int minutes;
  bool enabled;
}

class _AssistantRebalancePageState extends State<AssistantRebalancePage> {
  AssistantApi? _api;
  bool _initialized = false;
  bool _sample = false;
  bool _loading = false;
  bool _applying = false;
  String? _error;
  String? _summary;
  String _source = '';
  List<_MoveRow> _moves = const <_MoveRow>[];

  int get _count => _moves.where((_MoveRow row) => row.enabled).length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AuthRepository? auth = AuthScope.maybeOf(context);
    _api = widget.api ?? (auth == null ? null : DioAssistantApi(auth));
    if (_api == null) {
      _useSample();
    } else {
      _load();
    }
  }

  void _useSample() {
    final AppStrings s = widget.strings;
    _sample = true;
    _moves = <_MoveRow>[
      for (int i = 0; i < assistantRebalanceRows.length; i++)
        _MoveRow(
          title: s.assistantText(assistantRebalanceRows[i].titleKey),
          meta: s.assistantText(assistantRebalanceRows[i].metaKey),
          minutes: assistantRebalanceRows[i].minutes,
          enabled: i < 3,
        ),
    ];
  }

  Future<void> _load() async {
    final AssistantApi? api = _api;
    if (api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final AssistantRebalanceData result = await api.rebalance();
      if (!mounted) return;
      setState(() {
        _summary = result.summary;
        _source = result.source;
        _moves = <_MoveRow>[
          for (final AssistantMoveData move in result.moves)
            _MoveRow(
              taskId: move.taskId,
              title: move.title,
              meta: _moveMeta(move),
              toOn: move.toOn,
              time: move.scheduledTime,
            ),
        ];
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException
            ? (error.detail ?? widget.strings.assistantPlanFailed)
            : widget.strings.assistantPlanFailed;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _moveMeta(AssistantMoveData move) {
    final AppStrings s = widget.strings;
    final String range =
        '${s.calendarDateShort(move.fromOn)} → ${s.calendarDateShort(move.toOn)}';
    final String? time = move.scheduledTime;
    return time == null ? range : '$range · $time';
  }

  Future<void> _openMore() async {
    final AppStrings s = widget.strings;
    final bool? reset = await AnchorSheet.show<bool>(
      context,
      height: 192,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: <Widget>[
            CaptureNavRow(
              icon: Icons.refresh_rounded,
              label: s.assistantStartOver,
              value: '',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(true),
            ),
            CaptureNavRow(
              icon: Icons.close_rounded,
              label: s.cancelLabel,
              value: '',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
    if (!mounted || reset != true) return;
    if (_sample) {
      setState(_useSample);
    } else {
      await _load();
    }
  }

  Future<void> _move() async {
    if (_count == 0 || _applying) return;
    final List<_MoveRow> selected = <_MoveRow>[
      for (final _MoveRow row in _moves)
        if (row.enabled && row.taskId != null && row.toOn != null) row,
    ];
    final InboxStore? store = widget.inboxStore;
    if (_sample || store == null) {
      Navigator.of(context)
          .pop(AssistantOutcome(AssistantEffect.rebalanced, count: _count));
      return;
    }

    setState(() => _applying = true);
    try {
      for (final _MoveRow row in selected) {
        await store.rescheduleTask(row.taskId!, row.toOn, time: row.time);
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        AssistantOutcome(AssistantEffect.rebalanced, count: selected.length),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _applying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? (error.detail ?? widget.strings.assistantPlanFailed)
                : widget.strings.assistantPlanFailed,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            AssistantTopBar(
              title: s.assistantText('rebalance_title'),
              trailing: AnchorRoundIconButton(
                key: AssistantRebalancePage.moreKey,
                icon: Icons.more_horiz_rounded,
                label: s.captureMore,
                size: 40,
                iconSize: 20,
                onTap: _openMore,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: <Widget>[
                  _overbookedCard(s, c),
                  if (_loading) ...<Widget>[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(minHeight: 2),
                  ],
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _error!,
                            style: AppTextStyles.bodySmallRegular.copyWith(
                              color: c.textDanger,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: Text(s.assistantPlanRetry),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      const DocketMark(size: 20, radius: 6),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.assistantText('move_these'),
                          style: AppTextStyles.headingH5.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_moves.isEmpty && !_loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        s.assistantRebalanceEmpty,
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: c.borderSubtle),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < _moves.length; i++) ...<Widget>[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: c.borderSubtle,
                              ),
                            _moveRow(i, s, c),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: c.textPrimary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _sample
                              ? s.assistantRebalanceFit(_count)
                              : s.assistantRebalanceSelected(_count),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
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
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: c.borderSubtle),
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 112,
                      child: AnchorActionButton(
                        key: AssistantRebalancePage.notNowKey,
                        label: s.assistantText('not_now'),
                        outlined: true,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnchorActionButton(
                        key: AssistantRebalancePage.moveKey,
                        label: s.assistantMoveTasks(_count),
                        onTap: _count == 0 || _applying ? _noop : _move,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _noop() {}

  Widget _overbookedCard(AppStrings s, AppSemanticColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _sample
                          ? s.assistantText('overbooked_title')
                          : s.assistantText('action_rebalance'),
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _summary ?? s.assistantText('overbooked_meta'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    if (_source == 'deepseek') ...<Widget>[
                      const SizedBox(height: 6),
                      const AiGeneratedBadge(compact: true),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (_sample) ...<Widget>[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: SizedBox(
                height: 14,
                child: Stack(
                  children: <Widget>[
                    Container(color: c.accentRed),
                    FractionallySizedBox(
                      widthFactor: 5 / 7.5,
                      child: Container(color: c.bgPrimary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    s.assistantText('free_5h'),
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                ),
                Text(
                  s.assistantText('over_2h30'),
                  style: AppTextStyles.bodySmallMedium.copyWith(
                    color: c.textDanger,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _moveRow(int index, AppStrings s, AppSemanticColors c) {
    final _MoveRow row = _moves[index];
    return SizedBox(
      height: 64,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  row.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  row.meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmallRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            toggled: row.enabled,
            child: GestureDetector(
              key: AssistantRebalancePage.toggleKey(index),
              onTap: () => setState(() => row.enabled = !row.enabled),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 51,
                height: 31,
                padding: const EdgeInsets.all(2),
                alignment: row.enabled
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: row.enabled ? c.bgPrimary : c.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    color: c.textOnPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
