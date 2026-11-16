import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H07：Ask Docket 对话（node 2016:3705）。
///
/// 从 H01 的最近对话进入时带 [rich] 示例回复（三条可移动任务 + 两个动作）；
/// 从输入条直接提问则给通用回复。发送、复制、反馈、重试都是真的，
/// 「Move to Monday」只改本页状态，不触碰任务列表。
class AssistantChatPage extends StatefulWidget {
  const AssistantChatPage({
    super.key,
    required this.strings,
    required this.question,
    this.rich = false,
  });

  final AppStrings strings;
  final String question;
  final bool rich;

  static const Key moveMondayKey = Key('assistant_chat_move_monday');
  static const Key pickDaysKey = Key('assistant_chat_pick_days');
  static const Key moreKey = Key('assistant_chat_more');

  @override
  State<AssistantChatPage> createState() => _AssistantChatPageState();
}

class _ChatMessage {
  const _ChatMessage.user(this.text) : isUser = true, rich = false;

  const _ChatMessage.docket(this.text) : isUser = false, rich = false;

  const _ChatMessage.rich(this.text) : isUser = false, rich = true;

  final String text;
  final bool isUser;
  final bool rich;
}

class _AssistantChatPageState extends State<AssistantChatPage> {
  final ScrollController _scroll = ScrollController();
  late final List<_ChatMessage> _messages;
  bool _movedToMonday = false;
  int _feedback = 0;

  @override
  void initState() {
    super.initState();
    _messages = <_ChatMessage>[
      _ChatMessage.user(widget.question),
      if (widget.rich)
        _ChatMessage.rich(widget.strings.assistantText('chat_intro'))
      else
        _ChatMessage.docket(widget.strings.assistantText('chat_generic')),
    ];
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    setState(() {
      _messages
        ..add(_ChatMessage.user(text))
        ..add(
          _ChatMessage.docket(widget.strings.assistantText('chat_generic')),
        );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _reset() {
    setState(() {
      _messages
        ..clear()
        ..add(_ChatMessage.user(widget.question))
        ..add(
          widget.rich
              ? _ChatMessage.rich(widget.strings.assistantText('chat_intro'))
              : _ChatMessage.docket(
                  widget.strings.assistantText('chat_generic'),
                ),
        );
      _movedToMonday = false;
      _feedback = 0;
    });
  }

  Future<void> _openMore() async {
    final AppStrings s = widget.strings;
    final bool? reset = await AnchorSheet.show<bool>(
      context,
      height: 192,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: <Widget>[
            CaptureNavRow(
              icon: Icons.refresh_rounded,
              label: s.assistantStartOver,
              value: '',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(true),
            ),
            CaptureNavRow(
              icon: Icons.close_rounded,
              label: s.cancelLabel,
              value: '',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
    if (!mounted || reset != true) return;
    _reset();
  }

  void _copy() {
    final AppStrings s = widget.strings;
    Clipboard.setData(
      ClipboardData(
        text:
            '${s.assistantText('chat_intro')}\n${s.assistantText('chat_free')}',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.assistantCopied),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _pickDays() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.strings.assistantPickDaysHint),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            AssistantTopBar(
              title: s.assistantTitle,
              trailing: AnchorRoundIconButton(
                key: AssistantChatPage.moreKey,
                icon: Icons.more_horiz_rounded,
                label: s.captureMore,
                size: 40,
                iconSize: 20,
                onTap: _openMore,
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: <Widget>[
                  for (final _ChatMessage message in _messages)
                    _message(message, s, c),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              child: AssistantComposer(
                strings: s,
                hint: s.assistantReplyHint,
                onSend: _send,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(_ChatMessage message, AppStrings s, AppSemanticColors c) {
    if (message.isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: c.bgPrimary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.xl),
                  topRight: Radius.circular(AppRadius.xl),
                  bottomLeft: Radius.circular(AppRadius.xl),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Text(
                message.text,
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (message.rich) return _richReply(message.text, s, c);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const DocketMark(size: 28, radius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                message.text,
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _richReply(String intro, AppStrings s, AppSemanticColors c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const DocketMark(size: 28, radius: 8),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  intro,
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Container(
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: c.borderSubtle),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: <Widget>[
                  for (
                    int i = 0;
                    i < assistantChatTasks.length;
                    i++
                  ) ...<Widget>[
                    if (i > 0)
                      Divider(height: 1, thickness: 1, color: c.borderSubtle),
                    SizedBox(
                      height: 41,
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: assistantChatTasks[i].dot.colorOf(c),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.assistantText(assistantChatTasks[i].titleKey),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyLargeRegular.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            s.assistantText(assistantChatTasks[i].durationKey),
                            style: AppTextStyles.bodyMediumRegular.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Text(
              s.assistantText('chat_free'),
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              children: <Widget>[
                if (!_movedToMonday)
                  AssistantPillButton(
                    key: AssistantChatPage.moveMondayKey,
                    label: s.assistantText('move_monday'),
                    icon: Icons.check_rounded,
                    filled: true,
                    onTap: () => setState(() => _movedToMonday = true),
                  )
                else
                  Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: c.bgSuccessSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: c.textSuccess,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          s.assistantText('moved_monday'),
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textSuccess,
                          ),
                        ),
                      ],
                    ),
                  ),
                AssistantPillButton(
                  key: AssistantChatPage.pickDaysKey,
                  label: s.assistantPickDays,
                  icon: Icons.calendar_today_outlined,
                  onTap: _pickDays,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Row(
              children: <Widget>[
                _feedbackIcon(
                  icon: Icons.copy_rounded,
                  label: s.assistantText('copy'),
                  color: c.textTertiary,
                  onTap: _copy,
                ),
                const SizedBox(width: 22),
                _feedbackIcon(
                  icon: _feedback == 1
                      ? Icons.thumb_up_alt_rounded
                      : Icons.thumb_up_alt_outlined,
                  label: s.assistantText('helpful'),
                  color: _feedback == 1 ? c.textPrimary : c.textTertiary,
                  onTap: () => setState(() => _feedback = 1),
                ),
                const SizedBox(width: 22),
                _feedbackIcon(
                  icon: _feedback == -1
                      ? Icons.thumb_down_alt_rounded
                      : Icons.thumb_down_alt_outlined,
                  label: s.assistantText('not_helpful'),
                  color: _feedback == -1 ? c.textDanger : c.textTertiary,
                  onTap: () => setState(() => _feedback = -1),
                ),
                const SizedBox(width: 22),
                _feedbackIcon(
                  icon: Icons.replay_rounded,
                  label: s.assistantText('retry'),
                  color: c.textTertiary,
                  onTap: _reset,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _feedbackIcon({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
