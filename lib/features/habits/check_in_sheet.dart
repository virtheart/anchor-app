import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';
import 'package:anchor_app/features/habits/widgets/habit_value_slider.dart';

/// G04 Check-in sheet：计数型习惯的打卡弹层。
///
/// 弹出方式与 D06 一致（`showModalBottomSheet` + 顶部圆角 28 + grabber）。
/// 值控件按单位量级换形态：
///   · 目标小且单位适合画格子（杯 / 次 / 份，3–12）→ 一排格子直接点选；
///   · 其余（步数、页、分钟、英里、千卡）→ 滑块拖动 + 加减微调。
/// 之所以不统一用加减号：「走 8000 步」按一次 + 只加 500，要点十几次；
/// 反过来「8 杯水」用滑块又不好点准，所以两套并存。
///
/// 返回值是保存下来的数值；关掉（点遮罩 / 下滑）返回 null，调用方据此决定
/// 是否写入 store。
Future<int?> showCheckInSheet(BuildContext context, {required Habit habit}) =>
    AnchorSheet.showAdaptive<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (BuildContext ctx) => _CheckInSheet(habit: habit),
    );

class _CheckInSheet extends StatefulWidget {
  const _CheckInSheet({required this.habit});

  final Habit habit;

  @override
  State<_CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<_CheckInSheet> {
  late int _value = widget.habit.progress;
  final TextEditingController _note = TextEditingController();

  HabitUnit get _unit => widget.habit.unit;

  bool get _showsGrid => _unit.showsGrid(widget.habit.goal);

  /// 目标至少两档才值得上滑块（3 英里的三段滑块不如直接点加号）。
  bool get _showsSlider => !_showsGrid && widget.habit.goal >= _unit.step * 2;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _set(int next) {
    final int max = widget.habit.goal;
    setState(() => _value = next.clamp(0, max));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Habit habit = widget.habit;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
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
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                HabitIconTile(icon: habit.icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        s.habitName(habit.nameKey),
                        style: AppTextStyles.headingH5.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.habitGoalLine(
                          habit.goal,
                          s.habitUnit(habit.unit.key),
                        ),
                        style: AppTextStyles.bodySmallMedium.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_showsGrid) ...<Widget>[
              const SizedBox(height: 18),
              _UnitGrid(
                cup: _unit.gridIsCup,
                goal: habit.goal,
                value: _value,
                onPick: (int i) => _set(i + 1),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                _StepButton(
                  key: const Key('checkin_minus'),
                  icon: Icons.remove,
                  filled: false,
                  label: s.habitDecrease,
                  onTap: _value > 0 ? () => _set(_value - _unit.step) : null,
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // 数字可直接点开输入：滑块粗调，剩下的几位自己敲（如 9878）。
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: <Widget>[
                            EditableValueField(
                              key: const Key('checkin_value'),
                              value: _value,
                              min: 0,
                              max: habit.goal,
                              style: AppTextStyles.numberLarge.copyWith(
                                color: c.textPrimary,
                              ),
                              onChanged: _set,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '/ ${habit.goal}',
                              style: AppTextStyles.numberMedium.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        s.habitUnit(habit.unit.key),
                        style: AppTextStyles.captionMedium.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _StepButton(
                  key: const Key('checkin_plus'),
                  icon: Icons.add,
                  filled: true,
                  label: s.habitIncrease,
                  onTap: _value < habit.goal
                      ? () => _set(_value + _unit.step)
                      : null,
                ),
              ],
            ),
            // 大数量给滑块：拖一下就到，精确值点上面的数字直接敲。
            if (_showsSlider)
              HabitValueSlider(
                key: const Key('checkin_slider'),
                value: _value,
                min: 0,
                max: habit.goal,
                onChanged: _set,
              ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: c.bgSubtle,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: <Widget>[
                  Icon(Icons.edit_outlined, size: 18, color: c.textTertiary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const Key('checkin_note'),
                      controller: _note,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: s.habitAddNote,
                        hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                          color: c.textTertiary,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 56,
              child: FilledButton(
                key: const Key('checkin_save'),
                style: FilledButton.styleFrom(
                  backgroundColor: c.bgPrimary,
                  foregroundColor: c.textOnPrimary,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.of(context).pop(_value),
                child: Text(
                  s.habitSaveCheckIn,
                  style: AppTextStyles.headingH5.copyWith(
                    color: c.textOnPrimary,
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

/// 一排格子：杯型画成水杯（达成后从底部灌蓝），其余画成实心小格。
///
/// 点第 i 格 = 直接设成 i+1，比按十次加号快。
class _UnitGrid extends StatelessWidget {
  const _UnitGrid({
    required this.cup,
    required this.goal,
    required this.value,
    required this.onPick,
  });

  final bool cup;
  final int goal;
  final int value;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    // 12 格时挨得紧一些，否则 6 格以内可以放松点。
    final double gap = goal > 8 ? 6 : 10;
    return SizedBox(
      key: const Key('checkin_grid'),
      height: 50,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < goal; i++) ...<Widget>[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: GestureDetector(
                key: Key('checkin_cell_$i'),
                onTap: () => onPick(i),
                behavior: HitTestBehavior.opaque,
                child: cup
                    ? _CupCell(filled: i < value)
                    : _BlockCell(filled: i < value),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 水杯：外框是画布色，达成后底部升起一块蓝色，像水位。
class _CupCell extends StatelessWidget {
  const _CupCell({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(8),
        bottom: Radius.circular(12),
      ),
      child: Container(
        color: c.bgCanvas,
        alignment: Alignment.bottomCenter,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: filled ? 36 : 0,
          color: c.accentSky,
        ),
      ),
    );
  }
}

/// 小格（次 / 份）：未达成是描边空块，达成后整块填蓝。
class _BlockCell extends StatelessWidget {
  const _BlockCell({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: filled ? c.accentSky : c.bgCanvas,
        borderRadius: BorderRadius.circular(10),
        border: filled ? null : Border.all(color: c.borderDefault),
      ),
    );
  }
}

/// 56 的加减圆钮：减号描边、加号实心（与设计稿一致）。
class _StepButton extends StatelessWidget {
  const _StepButton({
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
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? c.bgPrimary : c.bgSurface,
            border: filled ? null : Border.all(color: c.borderDefault),
          ),
          child: Icon(
            icon,
            size: 20,
            color: filled
                ? c.textOnPrimary.withValues(alpha: enabled ? 1 : 0.4)
                : c.textPrimary.withValues(alpha: enabled ? 1 : 0.4),
          ),
        ),
      ),
    );
  }
}
