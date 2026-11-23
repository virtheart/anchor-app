import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/sharing_api.dart';
import 'package:anchor_app/core/sharing_scope.dart';
import 'package:anchor_app/core/sharing_store.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/sharing/collaboration_pro_guard.dart';

/// L01「Shared projects」：只列通过邀请加入、有多名成员的项目。
///
/// 设计稿 L 分区没有这一页。按业务口径，个人项目（members = 1）不属于
/// 共享项目，所以这里直接用 [InboxStore.sharedProjects] 过滤，和 L01
/// 行尾的数字保持同一个来源；行内保留完成进度与成员数，点进 D04 继续
/// 看任务与成员。顶部汇总发给当前账号的待处理邀请，可直接接受 / 拒绝。
class SharedProjectsPage extends StatefulWidget {
  const SharedProjectsPage({super.key, required this.store});

  final InboxStore store;

  static const Key listKey = Key('shared_projects_list');
  static const Key invitationsKey = Key('shared_invitations');

  @override
  State<SharedProjectsPage> createState() => _SharedProjectsPageState();
}

class _SharedProjectsPageState extends State<SharedProjectsPage> {
  SharingStore? _sharing;
  bool _requested = false;
  String? _notice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sharing = SharingScope.maybeOf(context);
    if (_requested) return;
    _requested = true;
    final SharingStore? sharing = _sharing;
    if (sharing != null) unawaited(sharing.loadMyInvitations());
  }

  Future<void> _accept(AppStrings s, MyInvitationData invitation) async {
    try {
      await _sharing!.accept(invitation);
      await widget.store.refresh();
      if (mounted) setState(() => _notice = null);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (await handleCollaborationError(context, error)) return;
      if (mounted) {
        setState(() => _notice = error.detail ?? s.sharingActionFailed);
      }
    }
  }

  Future<void> _decline(AppStrings s, MyInvitationData invitation) async {
    try {
      await _sharing!.decline(invitation);
      if (mounted) setState(() => _notice = null);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (await handleCollaborationError(context, error)) return;
      if (mounted) {
        setState(() => _notice = error.detail ?? s.sharingActionFailed);
      }
    }
  }

  void _open(BuildContext context, InboxProject project) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ProjectPage(
            store: widget.store,
            projectId: project.id,
            initialView: project.defaultView,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SettingsPageScaffold(
      title: s.profileSharedProjects,
      children: <Widget>[
        AnimatedBuilder(
          animation: Listenable.merge(<Listenable?>[widget.store, _sharing]),
          builder: (BuildContext context, Widget? _) {
            final List<MyInvitationData> invitations =
                _sharing?.myInvitations ?? const <MyInvitationData>[];
            final List<InboxProject> projects = widget.store.sharedProjects;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (_notice != null) ...<Widget>[
                  Text(
                    _notice!,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.accentRed,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (invitations.isNotEmpty) ...<Widget>[
                  Text(
                    s.sharingInvitations,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Column(
                    key: SharedProjectsPage.invitationsKey,
                    children: <Widget>[
                      for (int i = 0; i < invitations.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 10),
                        _InvitationCard(
                          invitation: invitations[i],
                          strings: s,
                          colors: c,
                          onAccept: () => _accept(s, invitations[i]),
                          onDecline: () => _decline(s, invitations[i]),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                if (projects.isEmpty)
                  _SharedProjectsEmpty(strings: s, colors: c)
                else ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      s.sharedProjectsCount(projects.length),
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  SettingsSection(
                    label: '',
                    showLabel: false,
                    rows: <Widget>[
                      for (final InboxProject project in projects)
                        SettingsRow(
                          key: Key('shared_project_${project.id}'),
                          tile: _ProjectTile(project: project),
                          icon: project.icon.data,
                          title: s.inboxProjectName(project.name),
                          subtitle: s.sharedProjectMeta(
                            project.done,
                            project.total,
                            project.members,
                          ),
                          showChevron: true,
                          height: 62,
                          onTap: () => _open(context, project),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    required this.invitation,
    required this.strings,
    required this.colors,
    required this.onAccept,
    required this.onDecline,
  });

  final MyInvitationData invitation;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final InboxProjectColor color = InboxProjectColor.values.firstWhere(
      (InboxProjectColor value) => value.name == invitation.projectColor,
      orElse: () => InboxProjectColor.blue,
    );
    return Container(
      key: Key('shared_invitation_${invitation.id}'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: colors.borderDefault),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.group_outlined,
                  size: 18,
                  color: color.colorOf(colors),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      invitation.projectName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.sharingInvitationFrom(
                        invitation.inviterName,
                        strings.sharingRoleLabel(invitation.role.name),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _PillButton(
                key: Key('shared_invitation_accept_${invitation.id}'),
                label: strings.sharingAccept,
                filled: true,
                colors: colors,
                onTap: onAccept,
              ),
              const SizedBox(width: 8),
              _PillButton(
                key: Key('shared_invitation_decline_${invitation.id}'),
                label: strings.sharingDecline,
                filled: false,
                colors: colors,
                onTap: onDecline,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    super.key,
    required this.label,
    required this.filled,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final AppSemanticColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: filled ? colors.bgPrimary : null,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: filled ? null : Border.all(color: colors.borderDefault),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: filled ? colors.textOnPrimary : colors.textPrimary,
        ),
      ),
    ),
  );
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({required this.project});

  final InboxProject project;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: c.borderDefault),
      ),
      alignment: Alignment.center,
      child: Icon(project.icon.data, size: 16, color: project.color.colorOf(c)),
    );
  }
}

class _SharedProjectsEmpty extends StatelessWidget {
  const _SharedProjectsEmpty({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
    child: Column(
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.bgSubtle,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.group_outlined,
            size: 22,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          strings.sharedProjectsEmptyTitle,
          style: AppTextStyles.headingH5.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          strings.sharedProjectsEmptyBody,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmallRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
