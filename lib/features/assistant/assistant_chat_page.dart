import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart' show ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart' show parseClockTime;
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// H07：Ask Anchor 对话（node 2016:3705）。
///
/// 从 H01 进入时把问题发给 `/app/assistant/chat`；模型可返回移动 / 完成 /
/// 改优先级 / 新建任务四类动作，用户点「应用这些调整」后才写回真实任务。
class AssistantChatPage extends StatefulWidget {
  const AssistantChatPage({
    super.key,
    required this.strings,
    required this.question,
    this.rich = false,
    this.inboxStore,
    this.api,
  });

  final AppStrings strings;
  final String question;
  final bool rich;
  final InboxStore? inboxStore;
  final AssistantApi? api;

  static const Key moveMondayKey = Key('assistant_chat_move_monday');
  static const Key pickDaysKey = Key('assistant_chat_pick_days');
  static const Key moreKey = Key('assistant_chat_more');
  static const Key applyKey = Key('assistant_chat_apply');

  @override
  State<AssistantChatPage> createState() => _AssistantChatPageState();
}

class _ChatMessage {
  _ChatMessage.user(this.text)
    : isUser = true,
      rich = false,
      loading = false,
      isError = false,
      isAi = false,
      actions = const <AssistantActionData>[];

  _ChatMessage.docket(
    this.text, {
    this.actions = const <AssistantActionData>[],
    this.isError = false,
    this.isAi = false,
  }) : isUser = false,
       rich = false,
       loading = false;

  _ChatMessage.rich(this.text)
    : isUser = false,
      rich = true,
      loading = false,
      isError = false,
      isAi = false,
      actions = const <AssistantActionData>[];

  _ChatMessage.loading()
    : text = '',
      isUser = false,
      rich = false,
      loading = true,
      isError = false,
      isAi = false,
      actions = const <AssistantActionData>[];

  final String text;
  final bool isUser;
  final bool rich;
  final bool loading;
  final bool isError;

  /// 服务端确认由模型生成时展示「AI生成」标识。
  final bool isAi;
  final List<AssistantActionData> actions;
  bool applied = false;
}

class _AssistantChatPageState extends State<AssistantChatPage> {
  final ScrollController _scroll = ScrollController();
  final List<_ChatMessage> _messages = <_ChatMessage>[];
  final List<AssistantChatMessage> _conversation = <AssistantChatMessage>[];

  AssistantApi? _api;
  bool _initialized = false;
  bool _applying = false;
  bool _movedToMonday = false;
  int _feedback = 0;

  bool get _sample => _api == null;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AuthRepository? auth = AuthScope.maybeOf(context);
    _api = widget.api ?? (auth == null ? null : DioAssistantApi(auth));
    if (_api == null) {
      _resetSample();
    } else {
      _conversation.add(AssistantChatMessage.user(widget.question));
      _messages.add(_ChatMessage.user(widget.question));
      unawaited(_request());
    }
  }

  void _resetSample() {
    _messages
      ..clear()
      ..add(_ChatMessage.user(widget.question))
      ..add(
        widget.rich
            ? _ChatMessage.rich(widget.strings.assistantText('chat_intro'))
            : _ChatMessage.docket(widget.strings.assistantText('chat_generic')),
      );
    _movedToMonday = false;
    _feedback = 0;
  }

  Future<void> _request() async {
    final AssistantApi? api = _api;
    if (api == null) return;
    setState(() => _messages.add(_ChatMessage.loading()));
    _scrollToEnd();
    try {
      final AssistantChatData reply = await api.chat(
        _conversation.length > 10
            ? _conversation.sublist(_conversation.length - 10)
            : List<AssistantChatMessage>.of(_conversation),
      );
      if (!mounted) return;
      _conversation.add(AssistantChatMessage.assistant(reply.reply));
      setState(() {
        _removeLoading();
        _messages.add(
          _ChatMessage.docket(
            reply.reply,
            actions: reply.actions,
            isAi: reply.source == 'deepseek',
          ),
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _removeLoading();
        _messages.add(
          _ChatMessage.docket(
            error is ApiException
                ? (error.detail ?? widget.strings.assistantPlanFailed)
                : widget.strings.assistantPlanFailed,
            isError: true,
          ),
        );
      });
    }
    _scrollToEnd();
  }

  void _removeLoading() {
    _messages.removeWhere((_ChatMessage message) => message.loading);
  }

  void _send(String text) {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (_sample) {
      setState(() {
        _messages
          ..add(_ChatMessage.user(trimmed))
          ..add(
            _ChatMessage.docket(widget.strings.assistantText('chat_generic')),
          );
      });
      _scrollToEnd();
      return;
    }
    setState(() => _messages.add(_ChatMessage.user(trimmed)));
    _conversation.add(AssistantChatMessage.user(trimmed));
    unawaited(_request());
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _reset() {
    if (_sample) {
      setState(_resetSample);
      return;
    }
    setState(() {
      _messages.clear();
      _conversation.clear();
      _messages.add(_ChatMessage.user(widget.question));
      _conversation.add(AssistantChatMessage.user(widget.question));
    });
    unawaited(_request());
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

  void _copy(_ChatMessage message) {
    final AppStrings s = widget.strings;
    Clipboard.setData(
      ClipboardData(
        text: message.rich
            ? '${s.assistantText('chat_intro')}\n${s.assistantText('chat_free')}'
            : message.text,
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

  Future<void> _apply(_ChatMessage message) async {
    final InboxStore? store = widget.inboxStore;
    final AppStrings s = widget.strings;
    if (store == null || _applying || message.applied) return;
    setState(() => _applying = true);
    int count = 0;
    try {
      for (final AssistantActionData action in message.actions) {
        switch (action.type) {
          case 'move_task':
            final String? id = action.taskId;
            final DateTime? day = action.scheduledOn;
            if (id == null || day == null || !store.hasTask(id)) continue;
            await store.rescheduleTask(id, day, time: action.scheduledTime);
          case 'complete_task':
            final String? id = action.taskId;
            if (id == null || !store.hasTask(id)) continue;
            await store.setTaskDone(id, true);
          case 'set_priority':
            final String? id = action.taskId;
            final int? priority = action.priority;
            if (id == null || priority == null || !store.hasTask(id)) continue;
            await store.setTaskPriority(id, priority);
          case 'create_task':
            final String? title = action.title;
            if (title == null || title.trim().isEmpty) continue;
            await store.addCaptured(
              title: title,
              scheduledOn: action.scheduledOn,
              scheduledTime: parseClockTime(action.scheduledTime),
              priority: switch (action.priority ?? 4) {
                1 => InboxPriority.p1,
                2 => InboxPriority.p2,
                3 => InboxPriority.p3,
                _ => InboxPriority.p4,
              },
              projectId: action.projectId,
            );
          default:
            continue;
        }
        count += 1;
      }
      if (!mounted) return;
      setState(() {
        message.applied = true;
        _applying = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.assistantActionsApplied(count)),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _applying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? (error.detail ?? s.assistantPlanFailed)
                : s.assistantPlanFailed,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
                  for (int i = 0; i < _messages.length; i++)
                    _message(
                      _messages[i],
                      s,
                      c,
                      showFeedback: i == _messages.length - 1,
                    ),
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

  Widget _message(
    _ChatMessage message,
    AppStrings s,
    AppSemanticColors c, {
    required bool showFeedback,
  }) {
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

    if (message.loading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const DocketMark(size: 28, radius: 8),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.textTertiary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (message.rich) return _richReply(message.text, s, c);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const DocketMark(size: 28, radius: 8),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        message.text,
                        style: AppTextStyles.bodyLargeRegular.copyWith(
                          color: message.isError
                              ? c.textDanger
                              : c.textPrimary,
                        ),
                      ),
                      if (message.isAi) ...<Widget>[
                        const SizedBox(height: 6),
                        const AiGeneratedBadge(compact: true),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (message.actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 42),
              child: Container(
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: c.borderSubtle),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: <Widget>[
                    for (
                      int i = 0;
                      i < message.actions.length;
                      i++
                    ) ...<Widget>[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: c.borderSubtle),
                      _actionRow(message.actions[i], s, c),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 42),
              child: AssistantPillButton(
                key: AssistantChatPage.applyKey,
                label: message.applied
                    ? s.assistantActionsApplied(message.actions.length)
                    : s.assistantApplyActions,
                icon: message.applied
                    ? Icons.check_rounded
                    : Icons.check_circle_outline_rounded,
                filled: true,
                onTap: message.applied || _applying
                    ? () {}
                    : () => _apply(message),
              ),
            ),
          ],
          if (showFeedback) ...<Widget>[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(left: 42),
              child: Row(
                children: <Widget>[
                  _feedbackIcon(
                    icon: Icons.copy_rounded,
                    label: s.assistantText('copy'),
                    color: c.textTertiary,
                    onTap: () => _copy(message),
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
        ],
      ),
    );
  }

  Widget _actionRow(
    AssistantActionData action,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final String label = switch (action.type) {
      'move_task' => s.assistantActionMove,
      'complete_task' => s.assistantActionComplete,
      'set_priority' => s.assistantActionPriority,
      'create_task' => s.assistantActionCreate,
      _ => action.type,
    };
    final List<String> meta = <String>[
      if (action.title != null) action.title!,
      if (action.scheduledOn != null) s.calendarDateShort(action.scheduledOn!),
      if (action.scheduledTime != null) action.scheduledTime!,
      if (action.priority != null && action.type == 'set_priority')
        'P${action.priority}',
    ];
    return SizedBox(
      height: 48,
      child: Row(
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: c.accentPurple,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$label · ${meta.join(' · ')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textPrimary,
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
                  onTap: () =>
                      _copy(_ChatMessage.rich(s.assistantText('chat_intro'))),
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
