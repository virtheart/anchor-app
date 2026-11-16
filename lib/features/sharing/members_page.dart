import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/sharing/invite_page.dart';
import 'package:anchor_app/features/sharing/sharing_data.dart';
import 'package:anchor_app/features/sharing/widgets/member_avatar.dart';
import 'package:anchor_app/features/sharing/widgets/sharing_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// J01 Members：项目成员列表（node 2029:6473）。
///
/// 成员卡（Owner / Editor 角色）、Pending 邀请、链接权限三块；顶部
/// 「Invite people」进 J02，返回后把新的邀请落成 Pending 行。
class MembersPage extends StatefulWidget {
  const MembersPage({super.key, required this.store, required this.projectId});

  final InboxStore store;
  final String projectId;

  static const Key inviteKey = Key('sharing_invite_people');
  static const Key inviteLinkKey = Key('sharing_invite_link');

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
  late List<SharingMember> _members;
  final List<SharingMember> _pending = <SharingMember>[sharingPendingSam];
  bool _linkCanEdit = false;

  @override
  void initState() {
    super.initState();
    final InboxProject? project = widget.store.projectById(widget.projectId);
    _members = membersForProject(project?.members ?? 1);
  }

  Future<void> _changeRole(AppStrings s, int index) async {
    final MemberRole? role = await SharingOptionSheet.show<MemberRole>(
      context,
      title: s.sharingRoleTitle,
      value: _members[index].role,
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
    if (role == null || !mounted) return;
    setState(() => _members[index] = _members[index].copyWith(role: role));
  }

  Future<void> _changeLinkAccess(AppStrings s) async {
    final MemberRole? role = await SharingOptionSheet.show<MemberRole>(
      context,
      title: s.sharingLinkAccessTitle,
      value: _linkCanEdit ? MemberRole.editor : MemberRole.viewer,
      options: <SharingOption<MemberRole>>[
        SharingOption<MemberRole>(
          value: MemberRole.viewer,
          label: s.sharingLinkCanView,
        ),
        SharingOption<MemberRole>(
          value: MemberRole.editor,
          label: s.sharingLinkCanEdit,
        ),
      ],
    );
    if (role == null || !mounted) return;
    setState(() => _linkCanEdit = role == MemberRole.editor);
  }

  Future<void> _openInvite(AppStrings s, String projectName) async {
    final List<InviteResult>? results = await InvitePage.show(
      context,
      projectName: projectName,
      projectId: widget.projectId,
    );
    if (results == null || results.isEmpty || !mounted) return;
    setState(() {
      _pending.addAll(results.map((InviteResult r) => r.toPending()));
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.sharingInviteSent(results.length)),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _resend(AppStrings s) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(s.sharingInviteResent),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InboxProject? project = widget.store.projectById(widget.projectId);
    if (project == null) return ColoredBox(color: c.bgCanvas);

    final String projectName = s.inboxProjectName(project.name);
    final double top = MediaQuery.viewPaddingOf(context).top;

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
                AnchorActionButton(
                  key: MembersPage.inviteKey,
                  label: s.sharingInvitePeople,
                  icon: Icons.person_add_alt_1_outlined,
                  onTap: () => _openInvite(s, projectName),
                ),
                const SizedBox(height: 16),
                _membersCard(c, s),
                const SizedBox(height: 16),
                Text(
                  s.sharingPending,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textTertiary,
                  ),
                ),
                const SizedBox(height: 16),
                for (int i = 0; i < _pending.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  _pendingCard(c, s, _pending[i]),
                ],
                const SizedBox(height: 16),
                _linkCard(c, s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _membersCard(AppSemanticColors c, AppStrings s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: c.borderSubtle),
    ),
    child: Column(
      children: <Widget>[
        for (int i = 0; i < _members.length; i++) ...<Widget>[
          if (i > 0) Divider(height: 1, thickness: 1, color: c.borderSubtle),
          _memberRow(c, s, _members[i], i),
        ],
      ],
    ),
  );

  Widget _memberRow(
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
                label: s.sharingRoleLabel(member.role.name),
                onTap: () => _changeRole(s, index),
              ),
          ],
        ),
      ),
    );
  }

  Widget _pendingCard(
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
                  s.sharingRoleLabel(member.role.name),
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
          onTap: () => _resend(s),
          behavior: HitTestBehavior.opaque,
          child: Text(
            s.sharingResend,
            style: AppTextStyles.bodySmallMedium.copyWith(color: c.textPrimary),
          ),
        ),
      ],
    ),
  );

  Widget _linkCard(AppSemanticColors c, AppStrings s) => GestureDetector(
    key: MembersPage.inviteLinkKey,
    onTap: () => _changeLinkAccess(s),
    behavior: HitTestBehavior.opaque,
    child: Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      ),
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
            alignment: Alignment.center,
            child: Icon(Icons.link, size: 20, color: c.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.sharingAnyoneLink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _linkCanEdit ? s.sharingLinkCanEdit : s.sharingLinkCanView,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, size: 20, color: c.textTertiary),
        ],
      ),
    ),
  );
}
