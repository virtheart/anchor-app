import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';

/// G02 New habit：新建习惯（全屏页，左上角 X 关闭）。
///
/// 流程：四个快捷模板（Water / Stretch / Read / Sleep）预填名称与目标 →
/// 改名称 / 频率 / 每日目标 / 提醒 / 是否上日历 → Start habit 写入 store
/// 并返回 true，G01 刷新后会看到这条新习惯。
///
/// 布尔型模板（Sleep）没有「每日目标」，此时整段 Daily goal 不渲染，
/// 否则会出现一个 0 目标、按不动的加减器。
class NewHabitPage extends StatefulWidget {
  const NewHabitPage({super.key, required this.store, this.editing});

  final HabitsStore store;

  /// 传入则是「编辑习惯」（G03 的铅笔），否则是新建。
  final Habit? editing;

  @override
  State<NewHabitPage> createState() => _NewHabitPageState();
}

class _NewHabitPageState extends State<NewHabitPage> {
  final TextEditingController _name = TextEditingController();

  HabitTemplate _template = HabitsStore.templates[2];
  HabitIcon _icon = HabitsStore.templates[2].icon;
  HabitUnit _unit = HabitsStore.templates[2].unit;
  int _goal = HabitsStore.templates[2].goal;
  HabitCadence _cadence = HabitCadence.everyDay;
  TimeOfDay _reminder = const TimeOfDay(hour: 21, minute: 30);
  bool _onCalendar = false;
  bool _seeded = false;

  bool get _isEditing => widget.editing != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 首次拿到 AppStrings 后才能把名称写进输入框（initState 里取不到）。
    if (_seeded) return;
    _seeded = true;
    final Habit? editing = widget.editing;
    if (editing == null) {
      _applyTemplate(HabitsStore.templates[2]);
    } else {
      _icon = editing.icon;
      _unit = editing.unit;
      _goal = editing.goal;
      _cadence = editing.cadence;
      _name.text = AppStrings.of(context).habitName(editing.nameKey);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _applyTemplate(HabitTemplate t) {
    setState(() {
      _template = t;
      _icon = t.icon;
      _unit = t.unit;
      _goal = t.goal;
      _name.text = AppStrings.of(context).habitName(t.nameKey);
    });
  }

  Future<void> _pickReminder() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _reminder,
    );
    if (picked != null) setState(() => _reminder = picked);
  }

  void _submit() {
    final String name = _name.text.trim();
    if (name.isEmpty) return;
    final Habit? editing = widget.editing;
    if (editing == null) {
      widget.store.addHabit(
        name: name,
        icon: _icon,
        cadence: _cadence,
        goal: _goal,
        unit: _unit,
      );
    } else {
      widget.store.updateHabit(
        editing.id,
        name: name,
        cadence: _cadence,
        goal: _goal,
      );
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;
    final bool counted = _goal > 0;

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
                  _CloseButton(onTap: () => Navigator.of(context).pop(false)),
                  Expanded(
                    child: Text(
                      _isEditing ? s.editHabitTitle : s.newHabitTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: <Widget>[
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: HabitsStore.templates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (BuildContext ctx, int i) {
                      final HabitTemplate t = HabitsStore.templates[i];
                      return _TemplateChip(
                        template: t,
                        label: s.habitTemplate(t.key),
                        selected: t.key == _template.key,
                        onTap: () => _applyTemplate(t),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _NameField(
                  controller: _name,
                  icon: _icon,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                _Label(s.newHabitHowOften),
                const SizedBox(height: 16),
                _Segmented<HabitCadence>(
                  value: _cadence,
                  options: <HabitCadence, String>{
                    HabitCadence.everyDay: s.cadenceEveryDay,
                    HabitCadence.weekdays: s.cadenceWeekdays,
                    HabitCadence.threePerWeek: s.cadenceThreePerWeek,
                  },
                  onChanged: (HabitCadence v) => setState(() => _cadence = v),
                ),
                if (counted) ...<Widget>[
                  const SizedBox(height: 16),
                  _Label(s.newHabitDailyGoal),
                  const SizedBox(height: 16),
                  _GoalCard(
                    value: _goal,
                    unit: s.habitUnit(_unit.key),
                    labelDecrease: s.habitDecrease,
                    labelIncrease: s.habitIncrease,
                    onChanged: (int v) => setState(() => _goal = v),
                  ),
                ],
                const SizedBox(height: 16),
                _SettingsGroup(
                  children: <Widget>[
                    _SettingsRow(
                      icon: Icons.notifications_none,
                      title: s.newHabitReminder,
                      value: _reminder.format(context),
                      onTap: _pickReminder,
                    ),
                    Divider(height: 1, color: c.borderSubtle),
                    _SettingsRow(
                      icon: Icons.calendar_today_outlined,
                      title: s.newHabitShowOnCalendar,
                      trailing: Switch(
                        value: _onCalendar,
                        onChanged: (bool v) => setState(() => _onCalendar = v),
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
              0,
              20,
              16 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: SizedBox(
              height: 56,
              width: double.infinity,
              child: FilledButton(
                key: const Key('new_habit_start'),
                style: FilledButton.styleFrom(
                  backgroundColor: c.bgPrimary,
                  foregroundColor: c.textOnPrimary,
                  disabledBackgroundColor: c.bgPrimary.withValues(alpha: 0.4),
                  shape: const StadiumBorder(),
                ),
                onPressed: _name.text.trim().isEmpty ? null : _submit,
                child: Text(
                  _isEditing ? s.saveLabel : s.newHabitStart,
                  style: AppTextStyles.headingH5.copyWith(
                    color: c.textOnPrimary,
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

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: AppStrings.of(context).closeLabel,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: c.bgSurface,
            shape: BoxShape.circle,
            border: Border.all(color: c.borderDefault),
          ),
          child: Icon(Icons.close, size: 18, color: c.textPrimary),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.labelMedium.copyWith(
        color: AppSemanticColors.of(context).textPrimary,
      ),
    );
  }
}

/// 顶部四个快捷模板：图标 + 短标签的胶囊。
class _TemplateChip extends StatelessWidget {
  const _TemplateChip({
    required this.template,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final HabitTemplate template;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 34,
        padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
        decoration: BoxDecoration(
          color: selected ? c.bgPrimary : c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: selected ? null : Border.all(color: c.borderDefault),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              template.icon.data,
              size: 16,
              color: selected ? c.textOnPrimary : c.textPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: selected ? c.textOnPrimary : c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 名称输入：左侧图标随模板变，聚焦时描边变深。
class _NameField extends StatefulWidget {
  const _NameField({
    required this.controller,
    required this.icon,
    required this.onChanged,
  });

  final TextEditingController controller;
  final HabitIcon icon;
  final ValueChanged<String> onChanged;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: _focus.hasFocus ? c.borderFocus : c.borderSubtle,
        ),
      ),
      child: Row(
        children: <Widget>[
          HabitIconTile(icon: widget.icon, size: 40, iconSize: 20, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              key: const Key('new_habit_name'),
              controller: widget.controller,
              focusNode: _focus,
              onChanged: widget.onChanged,
              style: AppTextStyles.bodyLargeMedium.copyWith(
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: AppStrings.of(context).newHabitNameHint,
                hintStyle: AppTextStyles.bodyLargeMedium.copyWith(
                  color: c.textTertiary,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 分段选择：浅灰轨道 + 白色选中药丸（G02 频率 / G05 周期共用同一形态）。
class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: <Widget>[
          for (final MapEntry<T, String> e in options.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(e.key),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: e.key == value ? c.bgSurface : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    e.value,
                    style:
                        (e.key == value
                                ? AppTextStyles.labelSmallSemiBold
                                : AppTextStyles.labelSmall)
                            .copyWith(
                              color: e.key == value
                                  ? c.textPrimary
                                  : c.textSecondary,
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

/// 每日目标：减号描边、中间大数字、加号实心。
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.value,
    required this.unit,
    required this.labelDecrease,
    required this.labelIncrease,
    required this.onChanged,
  });

  final int value;
  final String unit;
  final String labelDecrease;
  final String labelIncrease;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 88,
      // 描边占掉 2px，垂直内边距收到 15 才能刚好放下 40 + 16 的两行数字。
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          _RoundStep(
            icon: Icons.remove,
            filled: false,
            label: labelDecrease,
            onTap: value > 1 ? () => onChanged(value - 1) : null,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '$value',
                  style: AppTextStyles.numberLarge.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                Text(
                  unit,
                  style: AppTextStyles.captionMedium.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _RoundStep(
            icon: Icons.add,
            filled: true,
            label: labelIncrease,
            onTap: value < 99 ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _RoundStep extends StatelessWidget {
  const _RoundStep({
    required this.icon,
    required this.filled,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final bool filled;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? c.bgPrimary : c.bgSurface,
            border: filled ? null : Border.all(color: c.borderDefault),
          ),
          child: Icon(
            icon,
            size: 18,
            color: filled
                ? c.textOnPrimary.withValues(alpha: enabled ? 1 : 0.4)
                : c.textPrimary.withValues(alpha: enabled ? 1 : 0.4),
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.value,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 56,
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: c.borderDefault),
              ),
              child: Icon(icon, size: 18, color: c.textPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.labelMedium.copyWith(color: c.textPrimary),
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: AppTextStyles.numberXSmall.copyWith(
                  color: c.textSecondary,
                ),
              ),
            if (value != null)
              Icon(Icons.chevron_right, size: 18, color: c.textTertiary),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
