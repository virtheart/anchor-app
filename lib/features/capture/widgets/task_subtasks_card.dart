import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';

/// 24 的方形勾选框：完成态黑底白勾，未完成描边。
class TaskCheckbox extends StatelessWidget {
  const TaskCheckbox({
    super.key,
    required this.done,
    required this.onTap,
    this.size = 24,
  });

  final bool done;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      checked: done,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: done ? c.bgPrimary : c.bgSurface,
            borderRadius: BorderRadius.circular(size * 0.3),
            border: done ? null : Border.all(color: c.borderStrong, width: 1.5),
          ),
          alignment: Alignment.center,
          child: done
              ? Icon(
                  Icons.check_rounded,
                  size: size * 0.66,
                  color: c.textOnPrimary,
                )
              : null,
        ),
      ),
    );
  }
}

/// C07 的紧凑子任务卡：标题 + 计数 + 四行；点标题进入 C08。
class TaskSubtasksCard extends StatelessWidget {
  const TaskSubtasksCard({
    super.key,
    required this.strings,
    required this.detail,
    required this.onToggle,
    required this.onOpen,
  });

  final AppStrings strings;
  final TaskDetail detail;
  final void Function(int index) onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GestureDetector(
            onTap: onOpen,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: <Widget>[
                Text(
                  strings.captureSubtasks,
                  style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
                ),
                const Spacer(),
                Text(
                  '${detail.doneSubtasks}/${detail.subtasks.length}',
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < detail.subtasks.length; i++)
            _SubtaskRow(
              key: Key('detail_subtask_$i'),
              strings: strings,
              subtask: detail.subtasks[i],
              onToggle: () => onToggle(i),
            ),
        ],
      ),
    );
  }
}

/// C08 的完整子任务卡：子任务 + Docket 建议 + 行内新增。
class TaskSubtasksFullCard extends StatefulWidget {
  const TaskSubtasksFullCard({
    super.key,
    required this.strings,
    required this.detail,
    required this.onToggle,
    required this.onAcceptSuggestion,
    required this.onAddSubtask,
  });

  final AppStrings strings;
  final TaskDetail detail;
  final void Function(int index) onToggle;
  final void Function(int index) onAcceptSuggestion;
  final ValueChanged<String> onAddSubtask;

  static const Key addRowKey = Key('subtasks_add_row');
  static const Key addFieldKey = Key('subtasks_add_field');

  @override
  State<TaskSubtasksFullCard> createState() => _TaskSubtasksFullCardState();
}

class _TaskSubtasksFullCardState extends State<TaskSubtasksFullCard> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _adding = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startAdd() {
    setState(() => _adding = true);
    _focus.requestFocus();
  }

  void _submit() {
    final String value = _text.text.trim();
    if (value.isEmpty) {
      setState(() => _adding = false);
      return;
    }
    widget.onAddSubtask(value);
    _text.clear();
    setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TaskDetail detail = widget.detail;

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                s.captureSubtasks,
                style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
              ),
              const Spacer(),
              Text(
                '${detail.doneSubtasks}/${detail.subtasks.length}',
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < detail.subtasks.length; i++)
            _SubtaskRow(
              key: Key('subtasks_full_row_$i'),
              strings: s,
              subtask: detail.subtasks[i],
              onToggle: () => widget.onToggle(i),
            ),
          if (detail.suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: c.highlightMarker,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 13,
                    color: c.highlightOnMarker,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  s.captureSuggestedBy,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < detail.suggestions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 8),
              _suggestionRow(i, detail.suggestions[i], c),
            ],
          ],
          const SizedBox(height: 8),
          if (_adding)
            Row(
              children: <Widget>[
                Icon(Icons.add_rounded, size: 22, color: c.textTertiary),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: TaskSubtasksFullCard.addFieldKey,
                    controller: _text,
                    focusNode: _focus,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textPrimary,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: s.captureNewSubtaskHint,
                      hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textTertiary,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _submit,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.check_rounded,
                      size: 22,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            )
          else
            GestureDetector(
              key: TaskSubtasksFullCard.addRowKey,
              onTap: _startAdd,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                height: 48,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.add_rounded, size: 22, color: c.textTertiary),
                    const SizedBox(width: 10),
                    Text(
                      s.captureAddSubtask,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _suggestionRow(
    int index,
    TaskSubtask suggestion,
    AppSemanticColors c,
  ) {
    final AppStrings s = widget.strings;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.add_circle_outline, size: 20, color: c.textPrimary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.taskDetailText(suggestion.key),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          GestureDetector(
            key: Key('suggestion_add_$index'),
            onTap: () => widget.onAcceptSuggestion(index),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                s.captureAdd,
                style: AppTextStyles.bodyLargeMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtaskRow extends StatelessWidget {
  const _SubtaskRow({
    super.key,
    required this.strings,
    required this.subtask,
    required this.onToggle,
  });

  final AppStrings strings;
  final TaskSubtask subtask;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String title = strings.taskDetailText(subtask.key);

    return SizedBox(
      height: 44,
      child: Row(
        children: <Widget>[
          TaskCheckbox(done: subtask.done, onTap: onToggle),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: subtask.done ? c.textSecondary : c.textPrimary,
                decoration: subtask.done
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                decorationColor: c.textSecondary,
              ),
            ),
          ),
          Icon(Icons.drag_indicator, size: 20, color: c.textTertiary),
        ],
      ),
    );
  }
}
