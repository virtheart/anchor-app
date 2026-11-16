import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/sharing/sharing_data.dart';
import 'package:anchor_app/features/sharing/widgets/member_avatar.dart';
import 'package:anchor_app/features/sharing/widgets/sharing_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// J03 Assign sheet：把项目任务分配给成员（node 2029:6609）。
///
/// 从项目页的任务行打开；选中成员后写回 `InboxStore`，项目列表的负责人
/// 立刻更新。返回被分配人的名字，调用方用它弹回执。
class AssignTaskSheet extends StatefulWidget {
  const AssignTaskSheet({
    super.key,
    required this.store,
    required this.task,
    required this.project,
  });

  final InboxStore store;
  final InboxTask task;
  final InboxProject project;

  static const Key assignKey = Key('sharing_assign_confirm');
  static const Key slackToggleKey = Key('sharing_slack_toggle');

  static Future<String?> show(
    BuildContext context, {
    required InboxStore store,
    required InboxTask task,
    required InboxProject project,
  }) => AnchorSheet.show<String>(
    context,
    height: 520,
    child: AssignTaskSheet(store: store, task: task, project: project),
  );

  @override
  State<AssignTaskSheet> createState() => _AssignTaskSheetState();
}

class _AssignTaskSheetState extends State<AssignTaskSheet> {
  late final List<SharingMember> _members = membersForProject(
    widget.project.members,
  );
  late String _selectedKey = widget.task.assigneeKey ?? _members.first.key;
  bool _notifySlack = true;

  SharingMember get _selected =>
      _members.firstWhere((SharingMember m) => m.key == _selectedKey);

  void _assign() {
    widget.store.assignTask(widget.task.id, _selectedKey);
    Navigator.of(context).pop(_selected.name);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            s.sharingAssignTitle,
            style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            s.inboxTaskTitle(widget.task.titleKey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < _members.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _memberRow(c, s, _members[i]),
          ],
          const SizedBox(height: 14),
          _slackRow(c, s),
          const SizedBox(height: 14),
          AnchorActionButton(
            key: AssignTaskSheet.assignKey,
            label: s.sharingAssignTo(_selected.name),
            icon: Icons.person_outline,
            onTap: _assign,
          ),
        ],
      ),
    );
  }

  Widget _memberRow(AppSemanticColors c, AppStrings s, SharingMember member) {
    final bool selected = member.key == _selectedKey;
    return GestureDetector(
      key: Key('sharing_assign_member_${member.key}'),
      onTap: () => setState(() => _selectedKey = member.key),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 58,
        padding: const EdgeInsets.only(
          left: 12,
          right: 14,
          top: 8,
          bottom: 8,
        ),
        decoration: BoxDecoration(
          color: selected ? c.bgSubtle : c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: selected ? null : Border.all(color: c.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            MemberAvatar(name: member.name, avatarKey: member.key, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    member.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.sharingTasksToday(member.todayTasks),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: selected ? c.bgPrimary : null,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? c.bgPrimary : c.borderStrong,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.textOnPrimary,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _slackRow(AppSemanticColors c, AppStrings s) => SizedBox(
    height: 54,
    child: Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: c.borderSubtle),
          ),
          alignment: Alignment.center,
          child: const SlackMark(size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                s.sharingNotifySlack,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                s.sharingSlackChannel,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _Toggle(
          key: AssignTaskSheet.slackToggleKey,
          value: _notifySlack,
          label: s.sharingNotifySlack,
          onChanged: (bool v) => setState(() => _notifySlack = v),
        ),
      ],
    ),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  static const double width = 51;
  static const double height = 31;
  static const double knob = 27;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: value ? c.bgPrimary : c.bgMuted,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Align(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: knob,
              height: knob,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
