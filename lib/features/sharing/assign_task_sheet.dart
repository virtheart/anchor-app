import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/sharing_api.dart';
import 'package:anchor_app/core/sharing_scope.dart';
import 'package:anchor_app/core/sharing_store.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/sharing/collaboration_pro_guard.dart';
import 'package:anchor_app/features/sharing/sharing_data.dart';
import 'package:anchor_app/features/sharing/widgets/member_avatar.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// J03 Assign sheet：把项目任务分配给成员（node 2029:6609）。
///
/// 从项目页的任务行打开；接上 SharingScope 后列出项目真实成员，选中即写回
/// `assignee_user_id`，返回被分配人的名字，调用方用它弹回执。没有 Scope 时
/// 退回示例团队。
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

typedef _Choice = ({String id, String name, MemberRole role});

class _AssignTaskSheetState extends State<AssignTaskSheet> {
  SharingStore? _sharing;
  bool _requested = false;
  String? _selectedId;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sharing = SharingScope.maybeOf(context);
    if (_requested) return;
    _requested = true;
    final SharingStore? sharing = _sharing;
    if (sharing == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(sharing.loadProject(widget.project.id));
    });
  }

  List<_Choice> _choices() {
    final ProjectMembership? membership = _sharing?.membershipFor(
      widget.project.id,
    );
    if (membership != null) {
      return <_Choice>[
        for (final SharingMemberData member in membership.members)
          (id: member.userId, name: member.displayName, role: member.role),
      ];
    }
    return <_Choice>[
      for (final SharingMember member in membersForProject(
        widget.project.members,
      ))
        (id: member.key, name: member.name, role: member.role),
    ];
  }

  Future<void> _assign(_Choice choice) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.store.assignTask(widget.task.id, choice.id);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      if (await handleCollaborationError(context, error)) return;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.detail ?? AppStrings.of(context).sharingActionFailed,
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (mounted) Navigator.of(context).pop(choice.name);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<_Choice> choices = _choices();
    if (choices.isEmpty) return const SizedBox.shrink();
    final String selectedId =
        _selectedId ??
        widget.task.assigneeId ??
        widget.task.assigneeKey ??
        choices.first.id;
    final _Choice selected = choices.firstWhere(
      (_Choice choice) => choice.id == selectedId,
      orElse: () => choices.first,
    );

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
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < choices.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: 8),
                    _memberRow(c, s, choices[i], choices[i].id == selected.id),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnchorActionButton(
            key: AssignTaskSheet.assignKey,
            label: s.sharingAssignTo(selected.name),
            icon: Icons.person_outline,
            onTap: () => _assign(selected),
          ),
        ],
      ),
    );
  }

  Widget _memberRow(
    AppSemanticColors c,
    AppStrings s,
    _Choice choice,
    bool selected,
  ) {
    return GestureDetector(
      key: Key('sharing_assign_member_${choice.id}'),
      onTap: () => setState(() => _selectedId = choice.id),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 58,
        padding: const EdgeInsets.only(left: 12, right: 14, top: 8, bottom: 8),
        decoration: BoxDecoration(
          color: selected ? c.bgSubtle : c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: selected ? null : Border.all(color: c.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            MemberAvatar(name: choice.name, avatarKey: choice.id, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    choice.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.sharingRoleLabel(choice.role.name),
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
}
