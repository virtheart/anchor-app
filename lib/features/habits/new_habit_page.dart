import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';
import 'package:anchor_app/features/habits/widgets/habit_value_slider.dart';

/// G02 New habit：新建习惯（全屏页，左上角 X 关闭）。
///
/// 流程：从十几个快捷模板（喝水 / 晨跑 / 走路 / 健身 / 冥想 / 阅读 / 外语 / 日记…）
/// 里挑一个预填名称、图标、单位、每日目标和频率 → 改名称 / 频率 / 每日目标 /
/// 提醒 / 是否上日历 → Start habit 写入 store 并返回 true，G01 刷新后会看到它。
///
/// 模板分两类：计数型带「每日目标」，布尔型（如「十点后不看屏幕」）没有这一段，
/// 否则会出现一个 0 目标、按不动的加减器。目标加减按单位步长走：分钟 +5、
/// 走路 +500 步，不会出现「从 0 加到 8000 点 8000 次」的情况。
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

  /// null = 编辑模式或手改过表单，此时没有哪个模板处于选中态。
  HabitTemplate? _template = HabitsStore.defaultTemplate;
  HabitIcon _icon = HabitsStore.defaultTemplate.icon;
  HabitUnit _unit = HabitsStore.defaultTemplate.unit;
  int _goal = HabitsStore.defaultTemplate.goal;
  HabitCadence _cadence = HabitCadence.everyDay;
  HabitSection _section = HabitSection.morning;
  TimeOfDay _reminder = const TimeOfDay(hour: 21, minute: 30);
  bool _onCalendar = false;
  bool _seeded = false;
  bool _saving = false;

  bool get _isEditing => widget.editing != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 首次拿到 AppStrings 后才能把名称写进输入框（initState 里取不到）。
    if (_seeded) return;
    _seeded = true;
    final Habit? editing = widget.editing;
    if (editing == null) {
      _applyTemplate(HabitsStore.defaultTemplate);
    } else {
      _template = null;
      _icon = editing.icon;
      _unit = editing.unit;
      _goal = editing.goal;
      _cadence = editing.cadence;
      _section = editing.section;
      _onCalendar = editing.onCalendar;
      _reminder = _parseTime(editing.reminderTime) ?? _reminder;
      _name.text = AppStrings.of(context).habitName(editing.nameKey);
    }
  }

  static TimeOfDay? _parseTime(String? value) {
    if (value == null) return null;
    final List<String> parts = value.split(':');
    if (parts.length < 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  static String _formatTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}:00';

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
      _cadence = t.cadence;
      _section = t.section;
      _name.text = AppStrings.of(context).habitNameForGoal(t.nameKey, t.goal);
    });
  }

  /// 改目标时同步改名字 —— 但只在「名字还是模板默认名」时。
  /// 用户自己敲的名字（比如「每天遛狗」）不能被目标数字覆盖掉。
  void _changeGoal(int next) {
    final HabitTemplate? t = _template;
    final AppStrings s = AppStrings.of(context);
    final bool untouched =
        t != null && _name.text.trim() == s.habitNameForGoal(t.nameKey, _goal);
    setState(() {
      _goal = next;
      if (untouched) _name.text = s.habitNameForGoal(t.nameKey, next);
    });
  }

  Future<void> _pickReminder() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _reminder,
    );
    if (picked != null) setState(() => _reminder = picked);
  }

  Future<void> _submit() async {
    final String name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final Habit? editing = widget.editing;
    try {
      if (editing == null) {
        await widget.store.addHabit(
          name: name,
          icon: _icon,
          cadence: _cadence,
          goal: _goal,
          unit: _unit,
          section: _section,
          reminderTime: _formatTime(_reminder),
          onCalendar: _onCalendar,
        );
      } else {
        await widget.store.updateHabit(
          editing.id,
          name: name,
          cadence: _cadence,
          goal: _goal,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).habitActionFailed)),
      );
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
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
                // 模板有十四个：横滑一行会把大半藏起来（用户就只会用到最前面几个），
                // 所以换成换行铺开，一屏内所有类型都能直接点到。
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final HabitTemplate t in HabitsStore.templates)
                      _TemplateChip(
                        template: t,
                        label: s.habitTemplate(t.key),
                        selected: t.key == _template?.key,
                        onTap: () => _applyTemplate(t),
                      ),
                  ],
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
                    step: _unit.step,
                    min: _unit.minGoal,
                    max: _unit.maxGoal,
                    labelDecrease: s.habitDecrease,
                    labelIncrease: s.habitIncrease,
                    onChanged: _changeGoal,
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
                onPressed: _name.text.trim().isEmpty || _saving
                    ? null
                    : _submit,
                child: _saving
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.textOnPrimary,
                        ),
                      )
                    : Text(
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

/// 每日目标：减号描边、中间大数字、加号实心，计数型下面再加一条滑块。
///
/// 加减按 [step] 走（分钟 5、走路 500 步），但「走 8000 步」按加号要点十几次，
/// 所以真正的主控件是滑块，加减号退化成微调。
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.value,
    required this.unit,
    required this.step,
    required this.min,
    required this.max,
    required this.labelDecrease,
    required this.labelIncrease,
    required this.onChanged,
  });

  final int value;
  final String unit;
  final int step;
  final int min;
  final int max;
  final String labelDecrease;
  final String labelIncrease;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      // 没有滑块时（理论上走不到，计数型都会带滑块）保持设计稿的 88 高。
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            // 64 = 数字 40 + 单位 16 + 可点击数字的上下留白 8。
            height: 64,
            child: Row(
              children: <Widget>[
                _RoundStep(
                  key: const Key('goal_decrease'),
                  icon: Icons.remove,
                  filled: false,
                  label: labelDecrease,
                  onTap: value - step >= min
                      ? () => onChanged(value - step)
                      : null,
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      // 目标值可以点开直接输入（滑块只能拖个大概）。
                      EditableValueField(
                        key: const Key('goal_value'),
                        value: value,
                        min: min,
                        max: max,
                        style: AppTextStyles.numberLarge.copyWith(
                          color: c.textPrimary,
                        ),
                        onChanged: onChanged,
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
                  key: const Key('goal_increase'),
                  icon: Icons.add,
                  filled: true,
                  label: labelIncrease,
                  onTap: value + step <= max
                      ? () => onChanged(value + step)
                      : null,
                ),
              ],
            ),
          ),
          HabitValueSlider(
            key: const Key('goal_slider'),
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _RoundStep extends StatelessWidget {
  const _RoundStep({
    super.key,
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
