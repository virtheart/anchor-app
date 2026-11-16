import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C06 点 Save 回传的优先级与标签。
class PriorityLabelsValue {
  const PriorityLabelsValue({
    required this.priority,
    required this.labels,
  });

  final TaskPriority priority;
  final List<String> labels;
}

/// C06 Priority & labels：P1–P4 卡片 + 标签筛选 / 新建 + Save。
class PriorityLabelsSheet extends StatefulWidget {
  const PriorityLabelsSheet({
    super.key,
    required this.strings,
    required this.priority,
    required this.labels,
  });

  final AppStrings strings;
  final TaskPriority priority;
  final List<String> labels;

  static const Key filterKey = Key('priority_labels_filter');
  static const Key saveKey = Key('priority_labels_save');
  static const Key createKey = Key('priority_labels_create');

  static Future<PriorityLabelsValue?> show(
    BuildContext context, {
    required AppStrings strings,
    required TaskPriority priority,
    required List<String> labels,
  }) => AnchorSheet.show<PriorityLabelsValue>(
    context,
    height: CaptureSheetScaffold.sheetHeight(context, 620),
    child: PriorityLabelsSheet(
      strings: strings,
      priority: priority,
      labels: labels,
    ),
  );

  @override
  State<PriorityLabelsSheet> createState() => _PriorityLabelsSheetState();
}

class _PriorityLabelsSheetState extends State<PriorityLabelsSheet> {
  late TaskPriority _priority = widget.priority;
  late final List<String> _all = <String>[
    ...widget.strings.captureDefaultLabels,
    for (final String label in widget.labels)
      if (!widget.strings.captureDefaultLabels.contains(label)) label,
  ];
  late final Set<String> _selected = <String>{...widget.labels};

  final TextEditingController _filter = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  String get _trimmed => _query.trim();

  bool get _canCreate {
    final String name = _trimmed;
    if (name.isEmpty) return false;
    return !_all.any((String label) => label.toLowerCase() == name.toLowerCase());
  }

  void _createLabel() {
    final String name = _trimmed;
    if (!_canCreate) return;
    setState(() {
      _all.add(name);
      _selected.add(name);
      _filter.clear();
      _query = '';
    });
  }

  void _done() => Navigator.of(context).pop(
    PriorityLabelsValue(
      priority: _priority,
      labels: _selected.toList(growable: false),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<String> visible = _all
        .where(
          (String label) =>
              _trimmed.isEmpty ||
              label.toLowerCase().contains(_trimmed.toLowerCase()),
        )
        .toList(growable: false);

    return CaptureSheetScaffold(
      strings: s,
      title: s.capturePriorityLabelsTitle,
      onDone: _done,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (final TaskPriority p in TaskPriority.values) ...<Widget>[
                if (p != TaskPriority.p1) const SizedBox(width: 8),
                Expanded(child: _priorityCard(p, s, c)),
              ],
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Text(
                s.captureLabels,
                style: AppTextStyles.bodyLargeMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                s.captureLabelsSelected(_selected.length),
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: PriorityLabelsSheet.filterKey,
            controller: _filter,
            onChanged: (String value) => setState(() => _query = value),
            onSubmitted: (_) => _createLabel(),
            textInputAction: TextInputAction.done,
            style: AppTextStyles.bodyLargeRegular.copyWith(
              color: c.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: c.bgSubtle,
              hintText: s.captureFindLabel,
              hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textTertiary,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: c.textTertiary,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 44,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_canCreate) ...<Widget>[
            _createChip(c),
            const SizedBox(height: 8),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String label in visible) _labelChip(label, c),
            ],
          ),
          const SizedBox(height: 24),
          AnchorActionButton(
            key: PriorityLabelsSheet.saveKey,
            label: s.captureSaveLabel,
            onTap: _done,
          ),
        ],
      ),
    );
  }

  Widget _priorityCard(
    TaskPriority p,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final bool selected = _priority == p;
    final Color accent = p.colorOf(c);
    // P4 是「无优先级」，选中态沿用中性黑而不是浅灰，保证文字对比度。
    final Color selectedFill = p == TaskPriority.p4 ? c.bgPrimary : accent;
    final Color foreground = selected ? c.textOnPrimary : c.textPrimary;
    final Color subtitle = selected
        ? c.textOnPrimary.withValues(alpha: 0.82)
        : c.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: 'P${p.index + 1} ${s.taskDetailText(p.nameKey)}',
      child: GestureDetector(
        onTap: () => setState(() => _priority = p),
        child: Container(
          height: 92,
          decoration: BoxDecoration(
            color: selected ? selectedFill : p.softColorOf(c),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: selected
                ? null
                : Border.all(color: accent.withValues(alpha: 0.34)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                Icons.flag_outlined,
                size: 22,
                color: selected ? c.textOnPrimary : accent,
              ),
              const SizedBox(height: 6),
              Text(
                p.label,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: foreground,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                s.taskDetailText(p.nameKey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmallRegular.copyWith(color: subtitle),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _createChip(AppSemanticColors c) {
    return GestureDetector(
      key: PriorityLabelsSheet.createKey,
      onTap: _createLabel,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.add_rounded, size: 16, color: c.textPrimary),
            const SizedBox(width: 6),
            Text(
              widget.strings.captureCreateLabel(_trimmed),
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _labelChip(String label, AppSemanticColors c) {
    final bool selected = _selected.contains(label);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: () => setState(() {
          if (!_selected.remove(label)) _selected.add(label);
        }),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? c.bgSubtle : c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: selected ? null : Border.all(color: c.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                selected ? Icons.check_rounded : Icons.tag,
                size: 15,
                color: c.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
