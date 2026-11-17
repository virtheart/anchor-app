import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/new_habit_page.dart';
import 'package:anchor_app/features/habits/streak_milestone_page.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// G03 Habit detail：单条习惯的详情。
///
/// 流程：
///   左上返回 → 回 G01
///   右上铅笔 → 复用 G02 的表单（编辑模式），保存后本条习惯的
///              名称 / 频率 / 每日目标更新
///   右上「…」→ 二次确认后删除，删除即返回 G01
///
/// 热力图用 [habitHeatmap] 生成 5×7 的确定性图案（同一习惯每次一致），
/// 今天那格是黄框，未来的格子留空。
class HabitDetailPage extends StatelessWidget {
  const HabitDetailPage({
    super.key,
    required this.store,
    required this.habitId,
  });

  final HabitsStore store;
  final String habitId;

  Future<void> _edit(BuildContext context) async {
    final Habit? habit = store.byId(habitId);
    if (habit == null) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => NewHabitPage(store: store, editing: habit),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final AppStrings s = AppStrings.of(context);
    final bool ok = await AnchorDialog.show(
      context,
      title: s.habitDeleteTitle,
      description: s.habitDeleteBody,
      primaryLabel: s.habitDelete,
      secondaryLabel: s.cancelLabel,
      icon: Icons.delete_outline,
      destructive: true,
    );
    if (!ok) return;
    try {
      await store.removeHabit(habitId);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.habitActionFailed)));
      return;
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  /// 服务端只存 `HH:mm:ss`，G03 头部要的是 `8:30 AM` / `08:30`。
  static String? _reminderLabel(AppStrings s, String? raw) {
    if (raw == null) return null;
    final List<String> parts = raw.split(':');
    if (parts.length < 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return s.time(TimeOfDay(hour: hour, minute: minute));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;
    final double bottom = 16 + MediaQuery.viewPaddingOf(context).bottom;

    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, Widget? _) {
        final Habit? habit = store.byId(habitId);
        if (habit == null) return const SizedBox.shrink();

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, top > 0 ? top + 6 : 62, 20, 0),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: <Widget>[
                      AnchorRoundIconButton(
                        icon: Icons.arrow_back,
                        label: s.backLabel,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      AnchorRoundIconButton(
                        key: const Key('habit_edit'),
                        icon: Icons.edit_outlined,
                        label: s.habitEdit,
                        onTap: () => _edit(context),
                      ),
                      const SizedBox(width: 8),
                      AnchorRoundIconButton(
                        key: const Key('habit_more'),
                        icon: Icons.more_horiz,
                        label: s.habitDelete,
                        onTap: () => _delete(context),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, bottom),
                  children: <Widget>[
                    _Header(
                      habit: habit,
                      strings: s,
                      time:
                          habit.detailTime ??
                          _reminderLabel(s, habit.reminderTime),
                    ),
                    const SizedBox(height: 16),
                    _StatsRow(
                      habit: habit,
                      strings: s,
                      // 连续天数够到里程碑（21 天）时才把「连续」卡做成入口，
                      // G06 的文案是设计稿里那套「三周阅读」，只有这个量级
                      // 才对得上，所以不无条件开放。
                      onStreakTap: habit.streak >= 21
                          ? () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => const StreakMilestonePage(),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _HeatmapCard(
                      habit: habit,
                      strings: s,
                      todayIndex: store.isDemo ? 30 : store.todayIndex,
                    ),
                    const SizedBox(height: 16),
                    _LogCard(habit: habit, strings: s, demo: store.isDemo),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.habit,
    required this.strings,
    required this.time,
  });

  final Habit habit;
  final AppStrings strings;
  final String? time;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      children: <Widget>[
        HabitIconTile(icon: habit.icon, size: 52, iconSize: 26, radius: 16),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                strings.habitName(habit.nameKey),
                style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                strings.habitDetailSubtitle(
                  goalText: habit.goalText != null
                      ? strings.habitGoalText(habit.goalText!)
                      : (habit.counted
                            ? '${habit.goal} ${strings.habitUnit(habit.unit.key)}'
                            : null),
                  cadence: strings.habitCadence(habit.cadence.key),
                  time: time,
                ),
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 三张数字卡：连续 / 最佳 / 达成率。
class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.habit,
    required this.strings,
    this.onStreakTap,
  });

  final Habit habit;
  final AppStrings strings;
  final VoidCallback? onStreakTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _StatCard(
            value: '${habit.streak}',
            label: strings.habitStreakLabel,
            onTap: onStreakTap,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _StatCard(
            value: '${habit.best}',
            label: strings.habitBestLabel,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _StatCard(
            value: '${habit.rate}%',
            label: strings.habitRateLabel,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label, this.onTap});

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Widget card = Container(
      // 24 内边距 + 2 描边之外还要放得下 32 的数字与 16 的标签。
      height: 76,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            value,
            style: AppTextStyles.numberMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.captionMedium.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}

/// 最近 5 周热力图：7 列（周一→周日）× 5 行，今天那格是黄底黑框。
class _HeatmapCard extends StatelessWidget {
  const _HeatmapCard({
    required this.habit,
    required this.strings,
    required this.todayIndex,
  });

  final Habit habit;
  final AppStrings strings;
  final int todayIndex;

  static const double _cell = 30;
  static const double _gap = 6;

  /// 服务端给的是 35 格扁平数组；示例模式仍用确定性图案兜底。
  List<List<int>> get _grid {
    if (habit.heatmap.length == 35) {
      return <List<int>>[
        for (int w = 0; w < 5; w++) habit.heatmap.sublist(w * 7, w * 7 + 7),
      ];
    }
    return habitHeatmap(habit.id, todayIndex: todayIndex);
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<List<int>> grid = _grid;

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
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.habitLast5Weeks,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              _LegendDot(color: c.bgPrimary, label: strings.habitLegendDone),
              const SizedBox(width: 10),
              _LegendDot(
                color: c.borderDefault,
                label: strings.habitLegendMissed,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (int d = 0; d < 7; d++) ...<Widget>[
                      if (d > 0) const SizedBox(width: _gap),
                      SizedBox(
                        width: _cell,
                        child: Text(
                          strings.weekdayLetter(d + 1),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: c.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: _gap),
                for (int w = 0; w < grid.length; w++) ...<Widget>[
                  if (w > 0) const SizedBox(height: _gap),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (int d = 0; d < 7; d++) ...<Widget>[
                        if (d > 0) const SizedBox(width: _gap),
                        _HeatCell(kind: grid[w][d]),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.kind});

  /// 0 = 未来、1 = 错过、2 = 完成、3 = 今天。
  final int kind;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final (Color fill, Color? border) = switch (kind) {
      3 => (c.highlightMarker, c.textPrimary),
      2 => (c.bgPrimary, null),
      0 => (c.bgSubtle, null),
      _ => (Colors.transparent, c.borderDefault),
    };
    return Container(
      width: _HeatmapCard._cell,
      height: _HeatmapCard._cell,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: border == null ? null : Border.all(color: border, width: 1.5),
      ),
    );
  }
}

/// 最近三天打卡记录：`Today 3.1 mi · 26:40`。
class _LogCard extends StatelessWidget {
  const _LogCard({
    required this.habit,
    required this.strings,
    required this.demo,
  });

  final Habit habit;
  final AppStrings strings;

  /// 示例模式没有真实记录，按设计稿生成三行占位。
  final bool demo;

  String _value(HabitLog log) {
    if (!habit.counted) return strings.habitLegendDone;
    return '${log.value} ${strings.habitUnit(habit.unit.key)}';
  }

  /// 今日 + 前两天各一条。跑步用设计稿那组「距离 · 用时」；
  /// 其余计数型写当天的量，布尔型只写完成 —— 都套跑步数据会像假数据。
  List<(DateTime, String)> _rows() {
    final DateTime today = DateTime.now();
    if (habit.logs.isNotEmpty) {
      return <(DateTime, String)>[
        for (final HabitLog log in habit.logs.take(3))
          (DateTime(log.date.year, log.date.month, log.date.day), _value(log)),
      ];
    }
    if (!demo) return const <(DateTime, String)>[];
    if (habit.goalText != null) {
      return <(DateTime, String)>[
        (today, strings.habitLogValue('3.1', '26:40')),
        (
          today.subtract(const Duration(days: 1)),
          strings.habitLogValue('2.8', '24:05'),
        ),
        (
          today.subtract(const Duration(days: 2)),
          strings.habitLogValue('3.4', '28:12'),
        ),
      ];
    }
    final String value = habit.counted
        ? '${habit.goal} ${strings.habitUnit(habit.unit.key)}'
        : strings.habitLegendDone;
    return <(DateTime, String)>[
      (today, value),
      (today.subtract(const Duration(days: 1)), value),
      (today.subtract(const Duration(days: 2)), value),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<(DateTime, String)> rows = _rows();
    final DateTime now = DateTime.now();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: rows.isEmpty
          ? SizedBox(
              height: 72,
              child: Center(
                child: Text(
                  strings.habitNoCheckIns,
                  style: AppTextStyles.bodySmallMedium.copyWith(
                    color: c.textTertiary,
                  ),
                ),
              ),
            )
          : Column(
              children: <Widget>[
                for (int i = 0; i < rows.length; i++) ...<Widget>[
                  if (i > 0) Divider(height: 1, color: c.borderSubtle),
                  SizedBox(
                    height: 46,
                    child: Row(
                      children: <Widget>[
                        Text(
                          HabitWeek.sameDay(rows[i].$1, now)
                              ? strings.todayTag
                              : strings.weekdayShort(rows[i].$1),
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          rows[i].$2,
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
