import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// D02 Inbox triage：一次一条，把收件箱里的任务分到六种归宿。
///
/// 设计稿没有原型连线，流程按控件语义推断：
///   Today / Tomorrow / Pick date → 进「本周」（带具体日期）
///   Project                      → 选一个项目放进去
///   Someday                      → 进「以后再说」
///   Delete                       → 二次确认后删除
/// 处理完一条就前进一条；队列走完自动返回，与「3 of 6」的进度条同步。
class TriagePage extends StatefulWidget {
  const TriagePage({super.key, required this.store});

  final InboxStore store;

  @override
  State<TriagePage> createState() => _TriagePageState();
}

class _TriagePageState extends State<TriagePage> {
  /// 进页时拍下的队列快照：动作只推进游标，队列长度与 `3 of 6` 同步。
  late final List<InboxTask> _queue = widget.store.triageQueue;
  int _index = 0;

  /// 一次动作尚未落库时忽略后续点击，避免连点导致索引 +2 跳过一条。
  bool _busy = false;

  InboxTask? get _current => _index < _queue.length ? _queue[_index] : null;

  void _advance() {
    if (_index + 1 >= _queue.length) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _index++);
  }

  Future<void> _apply(InboxBucket bucket, {String? dueKey}) async {
    final InboxTask? task = _current;
    if (task == null || _busy) return;
    _busy = true;
    try {
      await widget.store.schedule(task.id, bucket, dueKey: dueKey);
      if (mounted) _advance();
    } catch (_) {
      _showSyncError();
    } finally {
      _busy = false;
    }
  }

  /// 「选日期」：弹出系统日期选择器，按真实日期排期。
  Future<void> _pickDate() async {
    final InboxTask? task = _current;
    if (task == null || _busy) return;
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime last = DateTime(today.year, today.month, today.day + 365);
    final DateTime initial = task.scheduledOn ?? today;
    final DateTime safeInitial = initial.isBefore(today)
        ? today
        : (initial.isAfter(last) ? last : initial);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: today,
      lastDate: last,
    );
    if (!mounted || picked == null) return;
    _busy = true;
    try {
      await widget.store.scheduleOn(task.id, picked);
      if (mounted) _advance();
    } catch (_) {
      _showSyncError();
    } finally {
      _busy = false;
    }
  }

  void _showSyncError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).networkErrorTitle),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 建议条里的日期：真实任务看 [InboxTask.scheduledOn]（与列表同一套格式化），
  /// 示例数据才回落到 `dueKey` 文案；都没有时按 bucket 说「明天 / 以后」。
  String _suggestionDue(AppStrings s, InboxTask task) {
    final DateTime? on = task.scheduledOn;
    if (on != null) {
      final String day = MaterialLocalizations.of(context).formatMediumDate(on);
      final TimeOfDay? time = task.scheduledTime;
      return time == null ? day : '$day · ${time.format(context)}';
    }
    final String? dueKey = task.dueKey;
    if (dueKey != null) return s.inboxDue(dueKey);
    return task.bucket == InboxBucket.someday
        ? s.triageSomeday
        : s.triageTomorrow;
  }

  Future<void> _pickProject() async {
    final InboxTask? task = _current;
    if (task == null || _busy) return;
    final String? projectId = await AnchorSheet.showAdaptive<String>(
      context: context,
      backgroundColor: AppSemanticColors.of(context).bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (BuildContext ctx) => _ProjectPickerSheet(
        store: widget.store,
        title: AppStrings.of(ctx).triagePickProjectTitle,
      ),
    );
    if (!mounted || projectId == null) return;
    _busy = true;
    try {
      await widget.store.assignToProject(task.id, projectId);
      if (mounted) _advance();
    } catch (_) {
      _showSyncError();
    } finally {
      _busy = false;
    }
  }

  Future<void> _delete() async {
    final InboxTask? task = _current;
    if (task == null || _busy) return;
    final AppStrings s = AppStrings.of(context);
    final bool ok = await AnchorDialog.show(
      context,
      title: s.deleteConfirmTitle,
      description: s.deleteConfirmDescription(s.inboxTaskTitle(task.titleKey)),
      primaryLabel: s.deleteConfirmPrimary,
      secondaryLabel: s.cancelLabel,
      icon: Icons.delete_outline,
      badgeIcon: Icons.priority_high,
      destructive: true,
    );
    if (!mounted || !ok) return;
    _busy = true;
    try {
      await widget.store.deleteTask(task.id);
      if (mounted) _advance();
    } catch (_) {
      _showSyncError();
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InboxTask? task = _current;

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 6 : 62;
    final double bottom = MediaQuery.viewPaddingOf(context).bottom;

    if (task == null) {
      // 队列走空（例如从 D01 点进来时只剩这一条）：直接回上一页。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return Material(color: c.bgCanvas);
    }

    // 必须由 Material 提供 DefaultTextStyle：直接返回 ColoredBox 时 Text 会落到
    // Flutter 的 _errorTextStyle（红字 + 黄色双下划线），真机上就是满屏黄线。
    return Material(
      color: c.bgCanvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, top, 20, bottom + 16),
        child: Column(
          children: <Widget>[
            AnchorPageTopBar(
              title: s.triageAction,
              leadingIcon: Icons.close,
              trailingText: s.triageStep(_index + 1, _queue.length),
            ),
            const SizedBox(height: 10),
            _Progress(completed: _index + 1, total: _queue.length),
            const SizedBox(height: 28),
            // 卡片固定 340（设计稿高度），剩下的空间让给下面的动作格；
            // 用 Expanded 会让卡片吃满整屏，动作格反而贴到卡片底边。
            SizedBox(
              height: 340,
              child: GestureDetector(
                onVerticalDragEnd: (DragEndDetails d) {
                  if ((d.primaryVelocity ?? 0) < -240) _advance();
                },
                child: _TriageCard(
                  task: task,
                  strings: s,
                  suggestionDue: _suggestionDue(s, task),
                  projectName: task.projectId == null
                      ? null
                      : s.inboxProjectName(
                          widget.store.projectById(task.projectId!)?.name ?? '',
                        ),
                ),
              ),
            ),
            const SizedBox(height: 36),
            _ActionGrid(
              onToday: () => _apply(InboxBucket.thisWeek, dueKey: 'today'),
              onTomorrow: () =>
                  _apply(InboxBucket.thisWeek, dueKey: 'tomorrow'),
              onPickDate: _pickDate,
              onProject: _pickProject,
              onSomeday: () => _apply(InboxBucket.someday),
              onDelete: _delete,
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.arrow_upward, size: 16, color: c.textSecondary),
                const SizedBox(width: 6),
                Text(
                  s.triageSwipeUp,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 6 段进度条：已完成段实心，剩余段 `border/default`。
class _Progress extends StatelessWidget {
  const _Progress({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      children: <Widget>[
        for (int i = 0; i < total; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i < completed ? c.bgPrimary : c.borderDefault,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 卡片 + 后面两层「还有几张」的叠影（设计稿缩进 10 / 20、透明度 0.8 / 0.5）。
class _TriageCard extends StatelessWidget {
  const _TriageCard({
    required this.task,
    required this.strings,
    required this.suggestionDue,
    required this.projectName,
  });

  final InboxTask task;
  final AppStrings strings;

  /// 建议条里的日期文案（Today / Nov 21 · 4:00 PM / Someday）。
  final String suggestionDue;

  /// 建议条里的地点：任务所属项目名，没有项目就写「个人」。
  final String? projectName;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Stack(
      alignment: Alignment.topCenter,
      children: <Widget>[
        Positioned(
          top: 24,
          left: 20,
          right: 20,
          child: _Ghost(opacity: 0.5, height: 300, color: c),
        ),
        Positioned(
          top: 12,
          left: 10,
          right: 10,
          child: _Ghost(opacity: 0.8, height: 300, color: c),
        ),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 340),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.inbox_outlined, size: 16, color: c.textTertiary),
                  const SizedBox(width: 8),
                  Text(
                    strings.inboxSource(task.addedAtKey ?? 'addedToday'),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                strings.inboxTaskTitle(task.titleKey),
                style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
              ),
              if (task.noteKey != null) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  strings.inboxTaskTitle(task.noteKey!),
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
              // 建议条贴卡片底部（设计稿在标题与备注下方留白，建议条压在底边）。
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: <Widget>[
                    const Text('👁', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        strings.triageSuggestion(
                          projectName ?? strings.triagePersonal,
                          suggestionDue,
                          10,
                        ),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: c.textPrimary,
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
    );
  }
}

class _Ghost extends StatelessWidget {
  const _Ghost({
    required this.opacity,
    required this.height,
    required this.color,
  });

  final double opacity;
  final double height;
  final AppSemanticColors color;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: opacity,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: color.bgSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.borderSubtle),
      ),
    ),
  );
}

/// 六个动作格：3 列 × 2 行，格高 72、圆角 18。
class _ActionGrid extends StatelessWidget {
  const _ActionGrid({
    required this.onToday,
    required this.onTomorrow,
    required this.onPickDate,
    required this.onProject,
    required this.onSomeday,
    required this.onDelete,
  });

  final VoidCallback onToday;
  final VoidCallback onTomorrow;
  final VoidCallback onPickDate;
  final VoidCallback onProject;
  final VoidCallback onSomeday;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            _Tile(
              icon: Icons.wb_sunny_outlined,
              label: s.triageToday,
              onTap: onToday,
              slot: 'today',
            ),
            const SizedBox(width: 10),
            _Tile(
              icon: Icons.wb_twilight,
              label: s.triageTomorrow,
              onTap: onTomorrow,
              emphasized: true,
              slot: 'tomorrow',
            ),
            const SizedBox(width: 10),
            _Tile(
              icon: Icons.calendar_today_outlined,
              label: s.triagePickDate,
              onTap: onPickDate,
              slot: 'pick_date',
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            _Tile(
              icon: Icons.folder_outlined,
              label: s.triageProject,
              onTap: onProject,
              slot: 'project',
            ),
            const SizedBox(width: 10),
            _Tile(
              icon: Icons.inventory_2_outlined,
              label: s.triageSomeday,
              onTap: onSomeday,
              slot: 'someday',
            ),
            const SizedBox(width: 10),
            _Tile(
              icon: Icons.delete_outline,
              label: s.triageDelete,
              onTap: onDelete,
              slot: 'delete',
            ),
          ],
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.slot,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String slot;

  /// 设计稿里 `Tomorrow` 是黑底（默认推荐动作）。
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color fg = emphasized ? c.textOnPrimary : c.textPrimary;
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          key: Key('triage_$slot'),
          onTap: onTap,
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              color: emphasized ? c.bgPrimary : c.bgSurface,
              borderRadius: BorderRadius.circular(18),
              border: emphasized ? null : Border.all(color: c.borderSubtle),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 22, color: fg),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `Project` 动作弹出的项目选择表。
class _ProjectPickerSheet extends StatelessWidget {
  const _ProjectPickerSheet({required this.store, required this.title});

  final InboxStore store;
  final String title;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 12),
            for (final InboxProject p in store.projects)
              Semantics(
                button: true,
                label: s.inboxProjectName(p.name),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(p.id),
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.borderSubtle)),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(p.icon.data, size: 20, color: p.color.colorOf(c)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.inboxProjectName(p.name),
                            style: AppTextStyles.bodyMediumMedium.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${p.done}/${p.total}',
                          style: AppTextStyles.numberXSmall.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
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
