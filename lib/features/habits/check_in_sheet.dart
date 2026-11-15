import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/habits/widgets/habit_icon_tile.dart';

/// G04 Check-in sheet：计数型习惯的打卡弹层。
///
/// 弹出方式与 D06 一致（`showModalBottomSheet` + 顶部圆角 28 + grabber）。
/// 顶部那排「杯子」只在单位是杯且有 12 杯以内时出现 —— 换成「读 20 页」
/// 画 20 个格子会挤成一排竖线，所以其余单位只用中间的数字加减。
///
/// 返回值是保存下来的数值；关掉（点遮罩 / 下滑）返回 null，调用方据此决定
/// 是否写入 store。
Future<int?> showCheckInSheet(BuildContext context, {required Habit habit}) =>
    showModalBottomSheet<int>(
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

  bool get _showGlasses =>
      widget.habit.unit == HabitUnit.glasses &&
      widget.habit.goal > 0 &&
      widget.habit.goal <= 12;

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
            if (_showGlasses) ...<Widget>[
              const SizedBox(height: 18),
              _GlassRow(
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
                  onTap: _value > 0 ? () => _set(_value - 1) : null,
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: <Widget>[
                          Text(
                            '$_value',
                            style: AppTextStyles.numberLarge.copyWith(
                              color: c.textPrimary,
                            ),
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
                  onTap: _value < habit.goal ? () => _set(_value + 1) : null,
                ),
              ],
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

/// 一排「杯子」：已达成的底部灌蓝，未达成的留空杯。
class _GlassRow extends StatelessWidget {
  const _GlassRow({
    required this.goal,
    required this.value,
    required this.onPick,
  });

  final int goal;
  final int value;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 50,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < goal; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => onPick(i),
                behavior: HitTestBehavior.opaque,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                    bottom: Radius.circular(12),
                  ),
                  child: Container(
                    color: c.bgCanvas,
                    alignment: Alignment.bottomCenter,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      height: i < value ? 36 : 0,
                      color: c.accentSky,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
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
