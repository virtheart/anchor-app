import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/capture/widgets/capture_chips.dart';
import 'package:anchor_app/features/capture/widgets/capture_input.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';

/// C01 的记录卡（设计稿 `Smart Capture` 370×226、圆角 24、白底 + 描边 + 双层阴影）。
///
/// 高度不写死：16 内边距 + 28 头部 + 52 输入 + 30 chip + 40 底部 + 3 个 14 间距
/// = 226，正好是稿上的尺寸，输入变多时自然长高。
class CaptureCard extends StatelessWidget {
  const CaptureCard({
    super.key,
    required this.strings,
    required this.draft,
    required this.controller,
    required this.focusNode,
    required this.projects,
    required this.projectId,
    required this.onChanged,
    required this.onProject,
    required this.onSend,
    required this.onVoice,
    required this.onSchedule,
  });

  static const Key cardKey = Key('capture_card');

  /// 设计稿的卡片阴影：近距离一层 + 远距离一层。
  static const List<BoxShadow> shadow = <BoxShadow>[
    BoxShadow(color: Color(0x1415161B), blurRadius: 6, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x1A15161B), blurRadius: 40, offset: Offset(0, 16)),
  ];

  final AppStrings strings;
  final CaptureDraft draft;
  final CaptureTextController controller;
  final FocusNode focusNode;

  /// 可投递的项目（收件箱之外）。来自 InboxStore，空列表就只剩收件箱一项。
  final List<InboxProject> projects;

  /// null = 收件箱。
  final String? projectId;
  final ValueChanged<String> onChanged;
  final ValueChanged<String?> onProject;
  final VoidCallback onSend;
  final VoidCallback onVoice;

  /// C03：点日期 chip / 「安排」chip 手动选时间。
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      key: cardKey,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: c.bgElevated,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        border: Border.all(color: c.borderDefault),
        boxShadow: shadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 28,
            child: Row(
              children: <Widget>[
                _DestinationPill(
                  strings: strings,
                  projects: projects,
                  projectId: projectId,
                  onProject: onProject,
                ),
                const Spacer(),
                Text(
                  strings.captureDetails(draft.detailCount),
                  key: const Key('capture_count'),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CaptureInput(
            controller: controller,
            focusNode: focusNode,
            strings: strings,
            onChanged: onChanged,
            onSubmitted: onSend,
          ),
          const SizedBox(height: 14),
          CaptureChips(
            draft: draft,
            strings: strings,
            onSchedule: onSchedule,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    strings.captureHint,
                    maxLines: 2,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _RoundAction(
                  key: const Key('capture_voice'),
                  icon: Icons.mic_none,
                  onTap: onVoice,
                  label: strings.captureVoice,
                ),
                const SizedBox(width: 8),
                _RoundAction(
                  key: const Key('capture_send'),
                  icon: Icons.arrow_upward,
                  onTap: draft.isEmpty ? null : onSend,
                  label: strings.captureTitle,
                  primary: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 左上角的目的地胶囊（设计稿 94×28、`bg/subtle`、12/600 + chevron）。
class _DestinationPill extends StatelessWidget {
  const _DestinationPill({
    required this.strings,
    required this.projects,
    required this.projectId,
    required this.onProject,
  });

  final AppStrings strings;
  final List<InboxProject> projects;
  final String? projectId;
  final ValueChanged<String?> onProject;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InboxProject? selected = _selected();

    return PopupMenuButton<String>(
      key: const Key('capture_destination'),
      tooltip: strings.captureDestination,
      position: PopupMenuPosition.under,
      color: c.bgElevated,
      onSelected: (String value) => onProject(value.isEmpty ? null : value),
      itemBuilder: (BuildContext _) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: '',
          child: _DestinationRow(
            label: strings.captureDestination,
            icon: Icons.inbox_outlined,
            selected: projectId == null,
          ),
        ),
        for (final InboxProject p in projects)
          PopupMenuItem<String>(
            value: p.id,
            child: _DestinationRow(
              label: strings.inboxProjectName(p.name),
              icon: p.icon.data,
              selected: p.id == projectId,
            ),
          ),
      ],
      child: Container(
        height: 28,
        padding: const EdgeInsets.only(left: 10, right: 10, top: 6, bottom: 6),
        decoration: BoxDecoration(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              selected?.icon.data ?? Icons.inbox_outlined,
              size: 16,
              color: c.textPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              selected == null
                  ? strings.captureDestination
                  : strings.inboxProjectName(selected.name),
              maxLines: 1,
              style: AppTextStyles.labelSmallSemiBold.copyWith(
                color: c.textPrimary,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down, size: 14, color: c.textPrimary),
          ],
        ),
      ),
    );
  }

  InboxProject? _selected() {
    for (final InboxProject p in projects) {
      if (p.id == projectId) return p;
    }
    return null;
  }
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.label,
    required this.icon,
    required this.selected,
  });

  final String label;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: c.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: c.textPrimary,
            ),
          ),
        ),
        if (selected) Icon(Icons.check, size: 18, color: c.textPrimary),
      ],
    );
  }
}

/// 底部的圆形动作：语音（白底描边）与发送（实心 `bg/primary`）。
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    super.key,
    required this.icon,
    required this.onTap,
    required this.label,
    this.primary = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool enabled = onTap != null;
    final Color fg = primary
        ? c.textOnPrimary
        : (enabled ? c.textPrimary : c.textDisabled);

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: primary
                ? (enabled ? c.bgPrimary : c.bgMuted)
                : c.bgSurface,
            shape: BoxShape.circle,
            border: primary ? null : Border.all(color: c.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: fg),
        ),
      ),
    );
  }
}
