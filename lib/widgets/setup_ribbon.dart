import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// Setup ribbon 中每一段的三种状态，逐项来自 A05/A07/A08–A11：
/// done 已完成（深色底白字）、active 当前（黄色底深字）、pending 未开始（浅灰）。
enum SetupSegmentState { pending, active, done }

/// A05/A07 的两段 ribbon（Email / Verify）与 A08–A11 的四段 ribbon
/// （Focus / Hours / Calendar / Reminders）共用同一个组件。
class SetupRibbon extends StatelessWidget {
  const SetupRibbon({
    super.key,
    required this.labels,
    required this.activeIndex,
    this.onTap,
  });

  final List<String> labels;
  final int activeIndex;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppOnboardingMetrics.ribbonRadius),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppOnboardingMetrics.ribbonPadding),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < labels.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppOnboardingMetrics.ribbonGap),
              Expanded(
                child: _Segment(
                  label: labels[i],
                  state: i == activeIndex
                      ? SetupSegmentState.active
                      : i < activeIndex
                          ? SetupSegmentState.done
                          : SetupSegmentState.pending,
                  onTap: onTap == null ? null : () => onTap!(i),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.state, this.onTap});

  final String label;
  final SetupSegmentState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color bg = state == SetupSegmentState.done
        ? c.bgPrimary
        : state == SetupSegmentState.active
            ? c.highlightMarker
            : c.bgSubtle;
    final Color fg = state == SetupSegmentState.done
        ? c.textOnPrimary
        : state == SetupSegmentState.active
            // 黄色块上的文字两态都是 ink，不能跟着 text/primary 翻白。
            ? c.highlightOnMarker
            : c.textSecondary;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppOnboardingMetrics.segmentRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppOnboardingMetrics.segmentRadius),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmallSemiBold.copyWith(color: fg),
          ),
        ),
      ),
    );
  }
}
