import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/sharing_api.dart';
import 'package:anchor_app/core/sharing_scope.dart';
import 'package:anchor_app/core/sharing_store.dart';
import 'package:anchor_app/features/sharing/collaboration_pro_guard.dart';
import 'package:anchor_app/features/sharing/sharing_data.dart';
import 'package:anchor_app/features/sharing/widgets/member_avatar.dart';
import 'package:anchor_app/features/sharing/widgets/sharing_bits.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// J02 Invite：邀请成员（node 2029:6544）。
///
/// 顶部是收件人标签 + 邮箱输入框，下面依次是角色与邀请语。接上 SharingScope
/// 后逐个调用邀请接口（后端一封邮件只对应一个邮箱）；没有 Scope 时按演示态
/// 把标签列表回传给 J01。
class InvitePage extends StatefulWidget {
  const InvitePage({
    super.key,
    required this.projectName,
    required this.projectId,
  });

  final String projectName;
  final String projectId;

  static const Key sendKey = Key('sharing_send_invite');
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
  final List<String> _recipients = <String>[];
  MemberRole _role = MemberRole.editor;
  bool _prefilledMessage = false;
  bool _sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilledMessage) return;
    _message.text = AppStrings.of(context)
        .sharingInviteMessage(widget.projectName);
    _prefilledMessage = true;
  }

  @override
  void dispose() {
    _input.dispose();
    _message.dispose();
    super.dispose();
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );

  void _addRecipient(String raw) {
    final String value = raw.trim().toLowerCase();
    if (value.isEmpty) return;
    if (!value.contains('@') || value.endsWith('@') || value.startsWith('@')) {
      _input.clear();
      _toast(AppStrings.of(context).sharingInviteInvalid);
      return;
    }
    if (_recipients.contains(value)) {
      _input.clear();
      return;
    }
    setState(() {
      _recipients.add(value);
      _input.clear();
    });
  }

  void _removeRecipient(int index) =>
      setState(() => _recipients.removeAt(index));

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

  Future<void> _send(AppStrings s) async {
    if (_recipients.isEmpty) {
      _toast(s.sharingAddOneFirst);
      return;
    }
    if (_sending) return;
    final SharingStore? sharing = SharingScope.maybeOf(context);
    if (sharing == null) {
      Navigator.of(context).pop(<InviteResult>[
        for (final String email in _recipients)
          InviteResult(recipient: email, role: _role),
      ]);
      return;
    }

    setState(() => _sending = true);
    final List<InviteResult> sent = <InviteResult>[];
    String? failure;
    ApiException? proError;
    for (final String email in _recipients) {
      try {
        await sharing.invite(
          widget.projectId,
          email: email,
          role: _role,
          message: _message.text.trim(),
        );
        sent.add(InviteResult(recipient: email, role: _role));
      } on ApiException catch (error) {
        // 需要 Pro：立刻停下并给出会员引导，不要继续逐个尝试、也不要报通用失败。
        if (error.isProRequired) {
          proError = error;
          break;
        }
        failure ??= error.detail;
      }
    }
    if (!mounted) return;
    setState(() => _sending = false);
    if (proError != null) {
      await handleCollaborationError(context, proError);
      return;
    }
    if (sent.isEmpty) {
      _toast(failure ?? s.sharingActionFailed);
      return;
    }
    Navigator.of(context).pop(sent);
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
            recipient: _recipients[i],
            onRemove: () => _removeRecipient(i),
          ),
        SizedBox(
          // 与设计稿一致：单个收件人标签后紧跟输入框（384 宽机型也能同行）。
          width: 140,
          child: TextField(
            key: InvitePage.inputKey,
            controller: _input,
            keyboardType: TextInputType.emailAddress,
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
