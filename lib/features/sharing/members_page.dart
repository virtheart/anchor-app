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
import 'package:anchor_app/features/sharing/invite_page.dart';
import 'package:anchor_app/features/sharing/sharing_data.dart';
import 'package:anchor_app/features/sharing/widgets/member_avatar.dart';
import 'package:anchor_app/features/sharing/widgets/sharing_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// J01 Members：项目成员列表（node 2029:6473）。
///
/// 成员卡（Owner / Editor 角色）与 Pending 邀请。接上 SharingScope 后读真实
/// 成员与待接受邀请；没有 Scope（设计稿预览 / 组件测试）时回退到示例团队。
/// 只有 Owner 能改角色、邀请与重发；Editor / Viewer 看到只读名单。
class MembersPage extends StatefulWidget {
  const MembersPage({super.key, required this.store, required this.projectId});

  final InboxStore store;
  final String projectId;

  static const Key inviteKey = Key('sharing_invite_people');

  static Future<void> show(
    BuildContext context, {
    required InboxStore store,
    required String projectId,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext _) =>
          MembersPage(store: store, projectId: projectId),
    ),
  );

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  SharingStore? _sharing;
  bool _requested = false;
  final List<SharingMember> _demoPending = <SharingMember>[sharingPendingSam];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sharing = SharingScope.maybeOf(context);
    if (_requested) return;
    _requested = true;
    final SharingStore? sharing = _sharing;
    if (sharing == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(sharing.loadProject(widget.projectId));
    });
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );

  Future<void> _changeRole(
    AppStrings s,
    MemberRole current,
    Future<void> Function(MemberRole role) save,
  ) async {
    final MemberRole? role = await SharingOptionSheet.show<MemberRole>(
      context,
      title: s.sharingRoleTitle,
      value: current,
      options: <SharingOption<MemberRole>>[
        SharingOption<MemberRole>(
          value: MemberRole.editor,
          label: s.sharingRoleLabel('editor'),
        ),
        SharingOption<MemberRole>(
          value: MemberRole.viewer,
          label: s.sharingRoleLabel('viewer'),
        ),
      ],
    );
    if (role == null || role == current || !mounted) return;
    try {
      await save(role);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (await handleCollaborationError(context, error)) return;
      if (mounted) _toast(error.detail ?? s.sharingActionFailed);
    }
  }

  Future<void> _openInvite(AppStrings s, String projectName) async {
    final List<InviteResult>? results = await InvitePage.show(
      context,
      projectName: projectName,
      projectId: widget.projectId,
    );
    if (results == null || results.isEmpty || !mounted) return;
    final SharingStore? sharing = _sharing;
    if (sharing != null) {
      await sharing.loadProject(widget.projectId, force: true);
    } else {
      setState(() {
        _demoPending.addAll(
          results.map((InviteResult result) => result.toPending()),
        );
      });
    }
    if (!mounted) return;
    _toast(s.sharingInviteSent(results.length));
  }

  Future<void> _resend(
    AppStrings s,
    SharingStore sharing,
    ProjectInvitationData invitation,
  ) async {
    try {
      await sharing.resend(widget.projectId, invitation.id);
      if (mounted) _toast(s.sharingInviteResent);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (await handleCollaborationError(context, error)) return;
      if (mounted) _toast(error.detail ?? s.sharingActionFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable?>[widget.store, _sharing]),
      builder: (BuildContext context, Widget? _) {
        final InboxProject? project = widget.store.projectById(
          widget.projectId,
        );
        if (project == null) return ColoredBox(color: c.bgCanvas);
        final ProjectMembership? membership = _sharing?.membershipFor(
          widget.projectId,
        );
        final bool owner =
            membership == null || membership.myRole == MemberRole.owner;
        final String projectName = s.inboxProjectName(project.name);

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, top > 0 ? top : 62, 20, 0),
                child: AnchorPageTopBar(
                  title: s.sharingMembersTitle(projectName),
                  trailing: const <Widget>[SizedBox(width: 40)],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: <Widget>[
                    if (owner) ...<Widget>[
                      AnchorActionButton(
                        key: MembersPage.inviteKey,
                        label: s.sharingInvitePeople,
                        icon: Icons.person_add_alt_1_outlined,
                        onTap: () => _openInvite(s, projectName),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _membersCard(c, s, project, membership),
                    if (owner) ...<Widget>[
                      const SizedBox(height: 16),
                      Text(
                        s.sharingPending,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: c.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (membership == null)
                        for (final (int i, SharingMember member)
                            in _demoPending.indexed) ...<Widget>[
                          if (i > 0) const SizedBox(height: 10),
                          _demoPendingCard(c, s, member),
                        ]
                      else if (_sharing != null)
                        for (final (int i, ProjectInvitationData invitation)
                            in _sharing!
                                .invitationsFor(widget.projectId)
                                .indexed) ...<Widget>[
                          if (i > 0) const SizedBox(height: 10),
                          _pendingCard(c, s, invitation),
                        ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _membersCard(
    AppSemanticColors c,
    AppStrings s,
    InboxProject project,
    ProjectMembership? membership,
  ) {
    final List<Widget> rows = <Widget>[
      if (membership != null)
        for (final (int i, SharingMemberData member)
            in membership.members.indexed)
          _remoteMemberRow(c, s, member, membership, i)
      else
        for (final (int i, SharingMember member) in membersForProject(
          project.members,
        ).indexed)
          _demoMemberRow(c, s, member, i),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.borderSubtle),
            rows[i],
          ],
        ],
      ),
    );
  }

  Widget _remoteMemberRow(
    AppSemanticColors c,
    AppStrings s,
    SharingMemberData member,
    ProjectMembership membership,
    int index,
  ) {
    final bool owner = member.role == MemberRole.owner;
    final bool canChange = membership.myRole == MemberRole.owner && !owner;
    final DateTime? joinedAt = member.joinedAt;
    final String subtitle = joinedAt == null
        ? s.sharingRoleLabel(member.role.name)
        : s.sharingJoined(
            MaterialLocalizations.of(context).formatMediumDate(joinedAt),
          );

    return SizedBox(
      key: Key('sharing_member_${member.userId}'),
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            MemberAvatar(
              name: member.displayName,
              avatarKey: member.userId,
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    member.isMe
                        ? s.sharingYou(member.displayName)
                        : member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
            if (canChange)
              SharingRolePill(
                label: s.sharingRoleLabel(member.role.name),
                onTap: () => _changeRole(
                  s,
                  member.role,
                  (MemberRole role) => _sharing!.updateRole(
                    widget.projectId,
                    member.userId,
                    role,
                  ),
                ),
              )
            else
              Text(
                s.sharingRoleLabel(member.role.name),
                style: AppTextStyles.labelSmall.copyWith(color: c.textTertiary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _demoMemberRow(
    AppSemanticColors c,
    AppStrings s,
    SharingMember member,
    int index,
  ) {
    final bool owner = member.role == MemberRole.owner;
    return SizedBox(
      key: Key('sharing_member_${member.key}'),
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            MemberAvatar(name: member.name, avatarKey: member.key, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    owner ? s.sharingYou(member.name) : member.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    member.email,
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
            if (owner)
              Text(
                s.sharingRoleLabel('owner'),
                style: AppTextStyles.labelSmall.copyWith(color: c.textTertiary),
              )
            else
              SharingRolePill(
                label: s.sharingRoleLabel(_demoRole(member)),
                onTap: () => _changeRole(
                  s,
                  _demoRoles[member.key] ?? member.role,
                  (MemberRole role) async => setState(() {
                    _demoRoles[member.key] = role;
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  final Map<String, MemberRole> _demoRoles = <String, MemberRole>{};

  String _demoRole(SharingMember member) =>
      (_demoRoles[member.key] ?? member.role).name;

  Widget _demoPendingCard(
    AppSemanticColors c,
    AppStrings s,
    SharingMember member,
  ) => Container(
    height: 72,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: c.borderSubtle),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.mail_outline, size: 18, color: c.textTertiary),
        ),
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
                s.sharingPendingMeta(
                  member.pendingDays,
                  s.sharingRoleLabel(_demoRole(member)),
                ),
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
        GestureDetector(
          onTap: () => _toast(s.sharingInviteResent),
          behavior: HitTestBehavior.opaque,
          child: Text(
            s.sharingResend,
            style: AppTextStyles.bodySmallMedium.copyWith(color: c.textPrimary),
          ),
        ),
      ],
    ),
  );

  Widget _pendingCard(
    AppSemanticColors c,
    AppStrings s,
    ProjectInvitationData invitation,
  ) {
    final DateTime? createdAt = invitation.createdAt;
    final int days = createdAt == null
        ? 0
        : DateTime.now().difference(createdAt).inDays;
    return Container(
      key: Key('sharing_pending_${invitation.id}'),
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.borderDefault),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.mail_outline, size: 18, color: c.textTertiary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  invitation.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.sharingPendingMeta(
                    days,
                    s.sharingRoleLabel(invitation.role.name),
                  ),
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
          GestureDetector(
            onTap: () => _resend(s, _sharing!, invitation),
            behavior: HitTestBehavior.opaque,
            child: Text(
              s.sharingResend,
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
