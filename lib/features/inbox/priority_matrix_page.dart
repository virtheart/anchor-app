import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// D07 Priority matrix：把还没完成的任务按「优先级 + 是否排期」分成四格。
///
/// 设计稿没有真正的「紧急 / 重要」字段，四格的归属规则写在
/// [InboxStore.quadrantOf]：P1 → 先做，P2 有日期 → 安排，P2 无日期 → 委派，
/// P3 → 稍后。勾选任务会直接从格子里消失（完成即不该再占用注意力）。
///
/// 设计稿的提示条写着「把任务拖到别的格子改优先级」，所以这里真的实现了
/// 拖拽（长按拖动，避免和列表滚动抢手势）：落到哪格就按那一格重写优先级。
/// 点一下仍然是勾选完成。
class PriorityMatrixPage extends StatefulWidget {
  const PriorityMatrixPage({super.key, required this.store});

  final InboxStore store;

  @override
  State<PriorityMatrixPage> createState() => _PriorityMatrixPageState();
}

enum _MatrixFilter { all, dated, urgent }

class _PriorityMatrixPageState extends State<PriorityMatrixPage> {
  _MatrixFilter _filter = _MatrixFilter.all;

  List<InboxTask> _tasksFor(PriorityQuadrant quadrant) {
    final List<InboxTask> all = widget.store.quadrantTasks(quadrant);
    return switch (_filter) {
      _MatrixFilter.all => all,
      _MatrixFilter.dated => <InboxTask>[
        for (final InboxTask t in all)
          if (t.dueKey != null) t,
      ],
      _MatrixFilter.urgent => <InboxTask>[
        for (final InboxTask t in all)
          if (t.priority == InboxPriority.p1) t,
      ],
    };
  }

  Future<void> _pickFilter() async {
    final _MatrixFilter? next = await AnchorSheet.showAdaptive<_MatrixFilter>(
      context: context,
      backgroundColor: AppSemanticColors.of(context).bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (BuildContext ctx) {
        final AppStrings s = AppStrings.of(ctx);
        final AppSemanticColors c = AppSemanticColors.of(ctx);
        final List<(_MatrixFilter, String)> items = <(_MatrixFilter, String)>[
          (_MatrixFilter.all, s.notificationsAll),
          (_MatrixFilter.dated, s.searchChipDueWeek),
          (_MatrixFilter.urgent, s.browsePriorityOne),
        ];
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final (_MatrixFilter value, String label) in items)
                  GestureDetector(
                    key: Key('matrix_filter_${value.name}'),
                    onTap: () => Navigator.of(ctx).pop(value),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: c.borderSubtle),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              label,
                              style: AppTextStyles.bodyLargeRegular.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          if (value == _filter)
                            Icon(Icons.check, size: 20, color: c.textPrimary),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || next == null) return;
    setState(() => _filter = next);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop : 62;
    final double bottom = MediaQuery.viewPaddingOf(context).bottom + 16;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: AnimatedBuilder(
        animation: widget.store,
        builder: (BuildContext context, Widget? _) => Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(20, top, 20, 0),
              child: AnchorPageTopBar(
                title: s.priorityMatrixTitle,
                trailing: <Widget>[
                  AnchorRoundIconButton(
                    key: const Key('matrix_filter'),
                    icon: Icons.filter_list,
                    label: s.notificationsAll,
                    onTap: _pickFilter,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 20, 20, bottom),
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _Quadrant(
                          quadrant: PriorityQuadrant.doFirst,
                          tasks: _tasksFor(PriorityQuadrant.doFirst),
                          onToggle: widget.store.toggleAnyTaskDone,
                          onDrop: (String id) => widget.store.moveToQuadrant(
                            id,
                            PriorityQuadrant.doFirst,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Quadrant(
                          quadrant: PriorityQuadrant.schedule,
                          tasks: _tasksFor(PriorityQuadrant.schedule),
                          onToggle: widget.store.toggleAnyTaskDone,
                          onDrop: (String id) => widget.store.moveToQuadrant(
                            id,
                            PriorityQuadrant.schedule,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _Quadrant(
                          quadrant: PriorityQuadrant.delegate,
                          tasks: _tasksFor(PriorityQuadrant.delegate),
                          onToggle: widget.store.toggleAnyTaskDone,
                          onDrop: (String id) => widget.store.moveToQuadrant(
                            id,
                            PriorityQuadrant.delegate,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Quadrant(
                          quadrant: PriorityQuadrant.later,
                          tasks: _tasksFor(PriorityQuadrant.later),
                          onToggle: widget.store.toggleAnyTaskDone,
                          onDrop: (String id) => widget.store.moveToQuadrant(
                            id,
                            PriorityQuadrant.later,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.touch_app_outlined,
                          size: 18,
                          color: c.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.priorityDragHint,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Quadrant extends StatelessWidget {
  const _Quadrant({
    required this.quadrant,
    required this.tasks,
    required this.onToggle,
    required this.onDrop,
  });

  final PriorityQuadrant quadrant;
  final List<InboxTask> tasks;
  final ValueChanged<String> onToggle;

  /// 任务被拖进这一格：交给 store 改优先级。
  final ValueChanged<String> onDrop;

  String _title(AppStrings s) => switch (quadrant) {
    PriorityQuadrant.doFirst => s.priorityDoFirst,
    PriorityQuadrant.schedule => s.prioritySchedule,
    PriorityQuadrant.delegate => s.priorityDelegate,
    PriorityQuadrant.later => s.priorityLater,
  };

  String _hint(AppStrings s) => switch (quadrant) {
    PriorityQuadrant.doFirst => s.priorityDoFirstHint,
    PriorityQuadrant.schedule => s.priorityScheduleHint,
    PriorityQuadrant.delegate => s.priorityDelegateHint,
    PriorityQuadrant.later => s.priorityLaterHint,
  };

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool first = quadrant == PriorityQuadrant.doFirst;

    return DragTarget<String>(
      onAcceptWithDetails: (DragTargetDetails<String> details) =>
          onDrop(details.data),
      builder:
          (
            BuildContext context,
            List<String?> candidates,
            List<dynamic> rejected,
          ) {
            final bool hovering = candidates.isNotEmpty;
            return Container(
              constraints: const BoxConstraints(minHeight: 300),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(
                  color: hovering ? c.textPrimary : c.borderSubtle,
                  width: hovering ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: first ? c.bgPrimary : c.bgSubtle,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${quadrant.rank}',
                          style: AppTextStyles.numberXSmall.copyWith(
                            color: first ? c.textOnPrimary : c.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _title(s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMediumMedium.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _hint(s),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.captionRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final InboxTask task in tasks)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _MatrixTask(
                        task: task,
                        strings: s,
                        onTap: () => onToggle(task.id),
                      ),
                    ),
                ],
              ),
            );
          },
    );
  }
}

class _MatrixTask extends StatelessWidget {
  const _MatrixTask({
    required this.task,
    required this.strings,
    required this.onTap,
  });

  final InboxTask task;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Widget pill = Semantics(
      button: true,
      label: strings.inboxTaskTitle(task.titleKey),
      child: GestureDetector(
        key: Key('matrix_task_${task.id}'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.bgSubtle,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.borderStrong),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.inboxTaskTitle(task.titleKey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // 长按再拖：普通 Draggable 会和列表的纵向滚动抢手势。
    return LongPressDraggable<String>(
      data: task.id,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(width: 150, child: pill),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: pill),
      child: pill,
    );
  }
}
