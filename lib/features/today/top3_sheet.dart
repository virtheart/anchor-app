import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/today/top3_suggestions.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// 选择「决定今天走向的三件事」的底部弹层。
///
/// 规则：最多 3 件、顺序即优先级；已有选择视为手动项，推荐只补剩余空槽。
class TopThreeSheet extends StatefulWidget {
  const TopThreeSheet({
    super.key,
    required this.strings,
    required this.store,
    required this.day,
  });

  final AppStrings strings;
  final TaskStore store;
  final DateTime day;

  static Future<bool?> show(
    BuildContext context, {
    required AppStrings strings,
    required TaskStore store,
    required DateTime day,
  }) {
    final double height = (MediaQuery.sizeOf(context).height * 0.82)
        .clamp(480, 680)
        .toDouble();
    return AnchorSheet.show<bool>(
      context,
      height: height,
      child: TopThreeSheet(strings: strings, store: store, day: day),
    );
  }

  @override
  State<TopThreeSheet> createState() => _TopThreeSheetState();
}

class _TopThreeSheetState extends State<TopThreeSheet> {
  late List<TaskData> _selected;
  late final List<Top3Suggestion> _suggestions;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final List<TaskData> existing = widget.store.top3For(widget.day);
    _selected = List<TaskData>.of(existing);
    _suggestions = buildTop3Suggestions(
      tasks: widget.store.tasks,
      today: widget.day,
      limit: 50,
    );
    // 推荐只填剩余空槽，绝不覆盖已存在（手动）的选择。
    final Set<String> selectedIds = _selected
        .map((TaskData task) => task.id)
        .toSet();
    for (final Top3Suggestion suggestion in _suggestions) {
      if (_selected.length >= 3) break;
      if (selectedIds.contains(suggestion.task.id)) continue;
      _selected.add(suggestion.task);
      selectedIds.add(suggestion.task.id);
    }
  }

  Top3Suggestion? _suggestionFor(TaskData task) {
    for (final Top3Suggestion suggestion in _suggestions) {
      if (suggestion.task.id == task.id) return suggestion;
    }
    return null;
  }

  String _reasonFor(TaskData task) {
    final Top3Suggestion? suggestion = _suggestionFor(task);
    if (suggestion != null) return suggestion.reason(widget.strings);
    if (task.isRecurring) {
      final DateTime? missed = task.missedOn;
      if (missed != null && missed.isBefore(widget.day)) {
        return widget.strings.top3ReasonMissed(
          DateTime(widget.day.year, widget.day.month, widget.day.day)
              .difference(DateTime(missed.year, missed.month, missed.day))
              .inDays
              .clamp(1, 366),
        );
      }
      return widget.strings.top3ReasonManual;
    }
    final DateTime? end = task.endOn ?? task.scheduledOn;
    if (end != null && end.isBefore(widget.day)) {
      return widget.strings.top3ReasonOverdue(
        DateTime(
          widget.day.year,
          widget.day.month,
          widget.day.day,
        ).difference(DateTime(end.year, end.month, end.day)).inDays,
      );
    }
    return widget.strings.top3ReasonManual;
  }

  void _toggle(TaskData task) {
    final int index = _selected.indexWhere(
      (TaskData item) => item.id == task.id,
    );
    setState(() {
      if (index >= 0) {
        _selected.removeAt(index);
        return;
      }
      if (_selected.length >= 3) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.strings.topThreeLimitReached)),
        );
        return;
      }
      _selected.add(task);
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final TaskData task = _selected.removeAt(oldIndex);
      _selected.insert(newIndex, task);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.store.setTop3(
        widget.day,
        _selected.map((TaskData task) => task.id).toList(growable: false),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.strings.topThreeSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Set<String> selectedIds = _selected
        .map((TaskData task) => task.id)
        .toSet();
    final List<Top3Suggestion> candidates = _suggestions
        .where(
          (Top3Suggestion suggestion) =>
              !selectedIds.contains(suggestion.task.id),
        )
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.topThreeSheetTitle,
                  style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
                ),
              ),
              Text(
                s.topThreeCount(_selected.length),
                style: AppTextStyles.labelMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.topThreeSheetHint,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: <Widget>[
                _sectionTitle(s.topThreeSelected, c),
                const SizedBox(height: 8),
                if (_selected.isEmpty)
                  _emptySelected(c)
                else
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: _selected.length,
                    onReorderItem: _reorder,
                    itemBuilder: (BuildContext context, int index) {
                      final TaskData task = _selected[index];
                      return _SelectedRow(
                        key: ValueKey<String>(task.id),
                        index: index,
                        task: task,
                        reason: _reasonFor(task),
                        strings: s,
                        onRemove: () => _toggle(task),
                      );
                    },
                  ),
                const SizedBox(height: 16),
                _sectionTitle(s.topThreeCandidates, c),
                const SizedBox(height: 8),
                if (candidates.isEmpty)
                  Text(
                    s.topThreeNoCandidates,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  )
                else
                  for (final Top3Suggestion suggestion in candidates)
                    _CandidateRow(
                      key: ValueKey<String>(suggestion.task.id),
                      suggestion: suggestion,
                      strings: s,
                      onTap: () => _toggle(suggestion.task),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnchorActionButton(
            label: _saving ? '…' : s.topThreeSave,
            onTap: _saving ? () {} : _save,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, AppSemanticColors c) => Text(
    text,
    style: AppTextStyles.labelMediumSemiBold.copyWith(color: c.textSecondary),
  );

  Widget _emptySelected(AppSemanticColors c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
    decoration: BoxDecoration(
      color: c.bgSubtle,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      widget.strings.topThreeEmptyBody,
      style: AppTextStyles.bodySmallRegular.copyWith(color: c.textSecondary),
    ),
  );
}

class _SelectedRow extends StatelessWidget {
  const _SelectedRow({
    super.key,
    required this.index,
    required this.task,
    required this.reason,
    required this.strings,
    required this.onRemove,
  });

  final int index;
  final TaskData task;
  final String reason;
  final AppStrings strings;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.borderDefault),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.bgContrast,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${index + 1}',
              style: AppTextStyles.labelSmallSemiBold.copyWith(
                color: c.textOnContrast,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(Icons.close_rounded, size: 18, color: c.textTertiary),
            tooltip: strings.actionRemove,
          ),
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.drag_handle_rounded,
                size: 20,
                color: c.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({
    super.key,
    required this.suggestion,
    required this.strings,
    required this.onTap,
  });

  final Top3Suggestion suggestion;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TaskData task = suggestion.task;
    final bool recommended = suggestion.tier != Top3Tier.advance;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.add_circle_outline_rounded,
              size: 20,
              color: c.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMediumRegular.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    suggestion.reason(strings),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: suggestion.tier == Top3Tier.overdue
                          ? c.textDanger
                          : c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (recommended)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  strings.topThreeRecommended,
                  style: AppTextStyles.captionRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
