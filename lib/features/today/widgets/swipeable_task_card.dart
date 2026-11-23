import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/widgets/task_card.dart';

/// B04 的滑动手势平移到 B01 的任务卡上（node 2010:355）。
///
/// 手势是卡片上的叠加层，跟 B02 的 Morning / Afternoon 分组无关，所以删掉
/// List 视图后照样能用：右滑露出 Done（完成），左滑露出 Tomorrow / Delete
/// （改期 / 删除）。卡片本体仍是复用的 [TaskCard]。
class SwipeableTaskCard extends StatefulWidget {
  const SwipeableTaskCard({
    super.key,
    required this.task,
    required this.strings,
    required this.onToggleDone,
    required this.onReschedule,
    required this.confirmDelete,
    required this.onDelete,
    this.onTap,
    this.note,
  });

  final TodayTask task;
  final AppStrings strings;
  final VoidCallback onToggleDone;
  final VoidCallback onReschedule;

  /// 卡片时间位置的覆盖提示，例如「已逾期 2 天」。
  final String? note;

  /// 卡片正文的点击（C07 任务详情）；滑动打开时点卡片只负责收起。
  final VoidCallback? onTap;

  /// 删除前的二次确认，由页面层提供（M02 对话框规格）。
  /// 返回 false 时卡片回弹归位，不调用 [onDelete]。
  final Future<bool> Function() confirmDelete;
  final VoidCallback onDelete;

  /// 左滑露出的两个动作：72 + 8 + 72 = 152（设计稿 Actions 宽 152）。
  static const double actionsWidth = 152;

  /// 右滑露出的完成动作：72（设计稿 Done 方块 72×72）。
  static const double doneWidth = 72;

  @override
  State<SwipeableTaskCard> createState() => _SwipeableTaskCardState();
}

class _SwipeableTaskCardState extends State<SwipeableTaskCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _offset = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    lowerBound: -SwipeableTaskCard.actionsWidth,
    upperBound: SwipeableTaskCard.doneWidth,
    value: 0,
  );

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _drag(double delta) {
    _offset.stop();
    _offset.value = (_offset.value + delta).clamp(
      -SwipeableTaskCard.actionsWidth,
      SwipeableTaskCard.doneWidth,
    );
  }

  void _settle() {
    final double value = _offset.value;
    if (value >= 36) {
      widget.onToggleDone();
      _animateTo(0);
    } else if (value <= -72) {
      _animateTo(-SwipeableTaskCard.actionsWidth);
    } else {
      _animateTo(0);
    }
  }

  Future<void> _animateTo(double target) => _offset.animateTo(
    target,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOutCubic,
  );

  /// B04 的 Delete 是破坏性动作：先弹 M02 规格的确认框。
  /// 取消时把卡片弹回原位，确认后才交给页面移除。
  Future<void> _tapDelete() async {
    final bool confirmed = await widget.confirmDelete();
    if (!mounted) return;
    if (confirmed) {
      widget.onDelete();
    } else {
      _animateTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppStrings s = widget.strings;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: SizedBox(
        height: 72,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 0,
              top: 0,
              width: SwipeableTaskCard.doneWidth,
              height: 72,
              child: _ActionButton(
                label: s.done,
                icon: Icons.check,
                background: c.bgPrimary,
                foreground: c.textOnPrimary,
                onTap: () {
                  widget.onToggleDone();
                  _animateTo(0);
                },
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              width: SwipeableTaskCard.actionsWidth,
              height: 72,
              child: Row(
                children: <Widget>[
                  _ActionButton(
                    label: s.actionTomorrow,
                    icon: Icons.calendar_today_outlined,
                    background: c.bgPrimary,
                    foreground: c.textOnPrimary,
                    onTap: () {
                      widget.onReschedule();
                      _animateTo(0);
                    },
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    label: s.actionDelete,
                    icon: Icons.delete_outline,
                    background: c.bgDanger,
                    // 红底两态都用白字，不跟 textOnPrimary 反色。
                    foreground: AppSemanticColors.light.textOnContrast,
                    onTap: _tapDelete,
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _offset,
                builder: (BuildContext context, Widget? child) =>
                    Transform.translate(
                      offset: Offset(_offset.value, 0),
                      child: GestureDetector(
                        onHorizontalDragUpdate: (DragUpdateDetails d) =>
                            _drag(d.delta.dx),
                        onHorizontalDragEnd: (DragEndDetails details) =>
                            _settle(),
                        onTap: _offset.value < -10
                            ? () => _animateTo(0)
                            : widget.onTap,
                        child: TaskCard(
                          task: widget.task,
                          strings: s,
                          note: widget.note,
                          onToggle: widget.onToggleDone,
                        ),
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(icon, size: 20, color: foreground),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppTextStyles.labelSmallSemiBold.copyWith(
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// B04 底部那颗黑色提示胶囊（node 2010:355 的 Hint）。
/// 平移到 B01 时放在任务列表末尾，不遮挡任何卡片。
class SwipeHint extends StatelessWidget {
  const SwipeHint({super.key, required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Center(
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.bgPrimary,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.swap_horiz, size: 16, color: c.textOnPrimary),
              const SizedBox(width: 8),
              Text(
                strings.swipeHint,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
