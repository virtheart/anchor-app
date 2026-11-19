import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/collaboration_api.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// C09 Activity：服务端活动流与评论混排，底部固定评论输入。
class TaskActivityPage extends StatefulWidget {
  const TaskActivityPage({super.key, required this.task, this.api});

  final TodayTask task;

  /// 测试注入；真机上从 AuthScope 构造 Dio 实现。
  final CollaborationApi? api;

  static const Key bellKey = Key('activity_bell');
  static const Key commentFieldKey = Key('activity_comment_field');
  static const Key sendKey = Key('activity_send');
  static const Key retryKey = Key('activity_retry');

  static Future<void> push(BuildContext context, {required TodayTask task}) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => TaskActivityPage(task: task),
        ),
      );

  @override
  State<TaskActivityPage> createState() => _TaskActivityPageState();
}

class _TaskActivityPageState extends State<TaskActivityPage> {
  CollaborationApi? _api;
  final TextEditingController _comment = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<TaskCommentData> _comments = const <TaskCommentData>[];
  List<TaskActivityData> _events = const <TaskActivityData>[];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  bool _notify = true;
  bool _notifyBusy = false;

  @override
  void initState() {
    super.initState();
    _comment.addListener(_onCommentChanged);
    _api = widget.api;
    if (_api != null) unawaited(_load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AuthRepository? auth = AuthScope.maybeOf(context);
    if (auth?.profile != null) {
      _notify = auth!.profile!.projectActivityEnabled;
    }
    if (_api == null && auth != null) {
      _api = DioCollaborationApi(auth);
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _comment
      ..removeListener(_onCommentChanged)
      ..dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onCommentChanged() => setState(() {});

  Future<void> _load() async {
    final CollaborationApi? api = _api;
    if (api == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<TaskCommentData> comments = await api.listComments(
        widget.task.id,
      );
      final List<TaskActivityData> activity = await api.listActivity(
        widget.task.id,
      );
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _events = activity
            .where((TaskActivityData item) => item.kind != 'comment_added')
            .toList(growable: false);
        _loading = false;
      });
      _scrollToEnd();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.detail ?? AppStrings.of(context).networkErrorTitle;
      });
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send() async {
    final String text = _comment.text.trim();
    final CollaborationApi? api = _api;
    if (text.isEmpty || _sending) return;
    if (api == null) return;
    setState(() => _sending = true);
    try {
      final TaskCommentData comment = await api.addComment(
        widget.task.id,
        text,
      );
      if (!mounted) return;
      setState(() {
        _comments = <TaskCommentData>[..._comments, comment];
        _sending = false;
      });
      _comment.clear();
      _scrollToEnd();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error.detail ?? AppStrings.of(context).networkErrorTitle,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _toggleNotify() async {
    final AuthRepository? auth = AuthScope.maybeOf(context);
    if (auth == null || auth.profile == null || _notifyBusy) return;
    final bool next = !_notify;
    setState(() => _notifyBusy = true);
    try {
      await auth.setNotificationPreferences(projectActivityEnabled: next);
      if (!mounted) return;
      setState(() {
        _notify = next;
        _notifyBusy = false;
      });
      final AppStrings s = AppStrings.of(context);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              next ? s.captureActivityNotifyOn : s.captureActivityNotifyOff,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } on ApiException {
      if (!mounted) return;
      setState(() => _notifyBusy = false);
    }
  }

  Future<void> _deleteComment(TaskCommentData comment) async {
    final CollaborationApi? api = _api;
    if (api == null) return;
    final AppStrings s = AppStrings.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(s.captureCommentDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.captureDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await api.deleteComment(widget.task.id, comment.id);
      if (!mounted) return;
      setState(() {
        _comments = _comments
            .where((TaskCommentData item) => item.id != comment.id)
            .toList(growable: false);
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.detail ?? s.networkErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  List<_FeedItem> _feed() {
    final List<_FeedItem> items = <_FeedItem>[
      for (final TaskActivityData event in _events)
        _FeedItem(at: event.createdAt, event: event),
      for (final TaskCommentData comment in _comments)
        _FeedItem(at: comment.createdAt, comment: comment),
    ];
    items.sort((_FeedItem a, _FeedItem b) => a.at.compareTo(b.at));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository? auth = AuthScope.maybeOf(context);
    final bool canNotify = auth?.profile != null;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 8,
              20,
              0,
            ),
            child: AnchorPageTopBar(
              title: s.captureActivity,
              trailing: <Widget>[
                if (canNotify)
                  AnchorRoundIconButton(
                    key: TaskActivityPage.bellKey,
                    icon: _notify
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_none_rounded,
                    label: _notify
                        ? s.captureActivityNotifyOn
                        : s.captureActivityNotifyOff,
                    size: 48,
                    onTap: _notifyBusy ? null : _toggleNotify,
                  ),
              ],
            ),
          ),
          Expanded(child: _body(s, c)),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: _composer(s, c),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(AppStrings s, AppSemanticColors c) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: TaskActivityPage.retryKey,
              onPressed: _load,
              child: Text(s.taskDetailText('retry')),
            ),
          ],
        ),
      );
    }
    final List<_FeedItem> feed = _feed();
    if (feed.isEmpty) {
      return Center(
        child: Text(
          s.captureNoActivity,
          style: AppTextStyles.bodyMediumRegular.copyWith(
            color: c.textTertiary,
          ),
        ),
      );
    }
    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemCount: feed.length,
      separatorBuilder: (BuildContext _, int _) => const SizedBox(height: 14),
      itemBuilder: (BuildContext context, int index) {
        final _FeedItem item = feed[index];
        final TaskCommentData? comment = item.comment;
        return comment == null
            ? _event(item.event!, s, c)
            : _commentTile(comment, s, c);
      },
    );
  }

  Widget _event(TaskActivityData entry, AppStrings s, AppSemanticColors c) {
    final IconData icon = switch (entry.kind) {
      'created' => Icons.add_circle_outline_rounded,
      'completed' => Icons.check_circle_outline_rounded,
      'reopened' => Icons.undo_rounded,
      'skipped' => Icons.skip_next_rounded,
      'assigned' => Icons.person_outline_rounded,
      'schedule_changed' => Icons.schedule_rounded,
      'attachment_added' => Icons.attach_file_rounded,
      _ => Icons.flag_outlined,
    };
    final String actor = entry.actor?.displayName ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: c.textTertiary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              actor.isEmpty ? entry.summary : '$actor · ${entry.summary}',
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            s.notificationMoment(entry.createdAt),
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentTile(
    TaskCommentData entry,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final AuthRepository? auth = AuthScope.maybeOf(context);
    final bool mine = auth?.user?.id == entry.author.id;
    final String author = mine ? s.captureYou : entry.author.displayName;
    return GestureDetector(
      onLongPress: mine ? () => _deleteComment(entry) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _avatar(author, c),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingH5.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.notificationMoment(entry.createdAt),
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: c.bgSurface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(AppRadius.lg),
                      bottomLeft: Radius.circular(AppRadius.lg),
                      bottomRight: Radius.circular(AppRadius.lg),
                    ),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Text(
                    entry.body,
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(String author, AppSemanticColors c) {
    final List<Color> palette = <Color>[
      c.accentSky,
      c.accentPurple,
      c.accentGreen,
      c.accentOrange,
      c.accentPink,
    ];
    final int seed = author.codeUnits.fold<int>(0, (int a, int b) => a + b);
    final Color color = palette[seed % palette.length];
    final String initials = author
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .take(2)
        .map((String part) => part.substring(0, 1))
        .join()
        .toUpperCase();

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppTextStyles.bodySmallMedium.copyWith(
          color: AppSemanticColors.light.textOnContrast,
        ),
      ),
    );
  }

  Widget _composer(AppStrings s, AppSemanticColors c) {
    final bool canSend = _comment.text.trim().isNotEmpty && !_sending;

    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 16, right: 6),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              key: TaskActivityPage.commentFieldKey,
              controller: _comment,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: s.captureWriteComment,
                hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ),
          ),
          IconButton(
            key: TaskActivityPage.sendKey,
            onPressed: canSend ? _send : null,
            icon: _sending
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.textTertiary,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            color: canSend ? c.textPrimary : c.textTertiary,
          ),
        ],
      ),
    );
  }
}

class _FeedItem {
  const _FeedItem({required this.at, this.event, this.comment});

  final DateTime at;
  final TaskActivityData? event;
  final TaskCommentData? comment;
}
