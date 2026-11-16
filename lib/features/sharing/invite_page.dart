import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/sharing/sharing_data.dart';
import 'package:anchor_app/features/sharing/widgets/member_avatar.dart';
import 'package:anchor_app/features/sharing/widgets/sharing_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// J02 Invite：邀请成员（node 2029:6544）。
///
/// 顶部是已添加的收件人标签 + 输入框，下面依次是角色、邀请语、推荐联系人与
/// 邀请链接；底部「Send invite」把标签列表回传给 J01，由 J01 落成 Pending。
class InvitePage extends StatefulWidget {
  const InvitePage({
    super.key,
    required this.projectName,
    required this.projectId,
  });

  final String projectName;
  final String projectId;

  static const Key sendKey = Key('sharing_send_invite');
  static const Key copyLinkKey = Key('sharing_copy_link');
  static const Key inputKey = Key('sharing_invite_input');
  static const Key roleKey = Key('sharing_invite_role');

  static Future<List<InviteResult>?> show(
    BuildContext context, {
    required String projectName,
    required String projectId,
  }) => Navigator.of(context).push<List<InviteResult>>(
    MaterialPageRoute<List<InviteResult>>(
      builder: (BuildContext _) =>
          InvitePage(projectName: projectName, projectId: projectId),
    ),
  );

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  final TextEditingController _input = TextEditingController();
  final TextEditingController _message = TextEditingController();

  /// 设计稿展示的是已经加了一位成员的状态，初始就带 Diego。
  final List<InviteResult> _recipients = <InviteResult>[
    const InviteResult(recipient: 'diego@ruiz.design', role: MemberRole.editor),
  ];
  final Set<String> _suggestedAdded = <String>{};
  MemberRole _role = MemberRole.editor;
  bool _prefilledMessage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilledMessage) return;
    final AppStrings s = AppStrings.of(context);
    _message.text = s.sharingInviteMessage('Diego', widget.projectName);
    _prefilledMessage = true;
  }

  @override
  void dispose() {
    _input.dispose();
    _message.dispose();
    super.dispose();
  }

  String get _linkSlug =>
      widget.projectId == 'q4' ? 'q4-launch' : widget.projectId;
  String get _link => 'docket.app/j/$_linkSlug';

  void _addRecipient(String raw) {
    final String value = raw.trim();
    if (value.isEmpty) return;
    if (_recipients.any((InviteResult r) => r.recipient == value)) {
      _input.clear();
      return;
    }
    setState(() {
      _recipients.add(InviteResult(recipient: value, role: _role));
      _input.clear();
    });
  }

  void _removeRecipient(int index) =>
      setState(() => _recipients.removeAt(index));

  void _addSuggested(SharingMember member) {
    setState(() {
      _suggestedAdded.add(member.key);
      if (!_recipients.any((InviteResult r) => r.recipient == member.email)) {
        _recipients.add(InviteResult(recipient: member.email, role: _role));
      }
    });
  }

  Future<void> _pickRole(AppStrings s) async {
    final MemberRole? role = await SharingOptionSheet.show<MemberRole>(
      context,
      title: s.sharingRoleTitle,
      value: _role,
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
    if (role != null && mounted) setState(() => _role = role);
  }

  void _copyLink(AppStrings s) {
    Clipboard.setData(ClipboardData(text: _link));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.sharingCopied),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _send(AppStrings s) {
    if (_recipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.sharingAddOneFirst),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop(<InviteResult>[
      for (final InviteResult r in _recipients)
        InviteResult(recipient: r.recipient, role: _role),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;
    final double bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: Column(
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(20, top > 0 ? top : 62, 20, 0),
            child: AnchorPageTopBar(
              title: s.sharingInviteTitle(widget.projectName),
              leadingIcon: Icons.close,
              trailing: const <Widget>[SizedBox(width: 40)],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: <Widget>[
                _recipientInput(c, s),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        s.sharingRole,
                        style: AppTextStyles.bodyMediumMedium.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    SharingRolePill(
                      key: InvitePage.roleKey,
                      label: s.sharingRoleLabel(_role.name),
                      onTap: () => _pickRole(s),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  constraints: const BoxConstraints(minHeight: 96),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: TextField(
                    controller: _message,
                    maxLines: null,
                    minLines: 2,
                    style: AppTextStyles.bodyMediumRegular.copyWith(
                      color: c.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.sharingSuggested,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textTertiary,
                  ),
                ),
                const SizedBox(height: 16),
                for (final SharingMember member in sharingSuggestions)
                  _suggestedRow(c, s, member),
                const SizedBox(height: 16),
                _copyLinkCard(c, s),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              bottom > 0 ? bottom + 12 : 20,
            ),
            child: AnchorActionButton(
              key: InvitePage.sendKey,
              label: s.sharingSendInvite,
              icon: Icons.send_outlined,
              onTap: () => _send(s),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recipientInput(AppSemanticColors c, AppStrings s) => Container(
    constraints: const BoxConstraints(minHeight: 50),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: c.textPrimary, width: 1.5),
    ),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (int i = 0; i < _recipients.length; i++)
          _RecipientChip(
            recipient: _recipients[i].recipient,
            onRemove: () => _removeRecipient(i),
          ),
        SizedBox(
          // 与设计稿一致：单个收件人标签后紧跟输入框（384 宽机型也能同行）。
          width: 140,
          child: TextField(
            key: InvitePage.inputKey,
            controller: _input,
            textInputAction: TextInputAction.done,
            onSubmitted: _addRecipient,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 5),
              hintText: s.sharingEmailHint,
              hintStyle: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textTertiary,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _suggestedRow(
    AppSemanticColors c,
    AppStrings s,
    SharingMember member,
  ) {
    final bool added = _suggestedAdded.contains(member.key);
    return SizedBox(
      height: 58,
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
          GestureDetector(
            key: Key('sharing_suggest_${member.key}'),
            onTap: added ? null : () => _addSuggested(member),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: c.bgSurface,
                shape: BoxShape.circle,
                border: Border.all(color: c.borderDefault),
              ),
              alignment: Alignment.center,
              child: Icon(
                added ? Icons.check : Icons.add,
                size: 16,
                color: c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _copyLinkCard(AppSemanticColors c, AppStrings s) => Container(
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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: c.borderDefault),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.link, size: 18, color: c.textPrimary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                s.sharingInviteLink,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _link,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          key: InvitePage.copyLinkKey,
          onTap: () => _copyLink(s),
          behavior: HitTestBehavior.opaque,
          child: Text(
            s.sharingCopy,
            style: AppTextStyles.labelSmall.copyWith(color: c.textPrimary),
          ),
        ),
      ],
    ),
  );
}

class _RecipientChip extends StatelessWidget {
  const _RecipientChip({required this.recipient, required this.onRemove});

  final String recipient;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 30,
      padding: const EdgeInsets.only(left: 4, right: 6),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MemberAvatar(
            name: recipient,
            avatarKey: recipient.split('@').first,
            size: 22,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              recipient,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmallSemiBold.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            behavior: HitTestBehavior.opaque,
            child: Icon(Icons.close, size: 12, color: c.textTertiary),
          ),
        ],
      ),
    );
  }
}
