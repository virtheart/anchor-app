import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// C09 Activity：系统事件与评论混排，底部固定评论输入。
class TaskActivityPage extends StatefulWidget {
  const TaskActivityPage({
    super.key,
    required this.task,
    required this.store,
  });

  final TodayTask task;
  final TaskDetailStore store;

  static const Key bellKey = Key('activity_bell');
  static const Key commentFieldKey = Key('activity_comment_field');
  static const Key sendKey = Key('activity_send');

  static Future<void> push(
    BuildContext context, {
    required TodayTask task,
    required TaskDetailStore store,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext _) =>
          TaskActivityPage(task: task, store: store),
    ),
  );

  @override
  State<TaskActivityPage> createState() => _TaskActivityPageState();
}

class _TaskActivityPageState extends State<TaskActivityPage> {
  late TaskDetail _detail = widget.store.detailFor(widget.task);
  final TextEditingController _comment = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _notify = true;

  @override
  void initState() {
    super.initState();
    _comment.addListener(_onCommentChanged);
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

  void _save(TaskDetail next) {
    widget.store.save(next);
    setState(() => _detail = next);
  }

  void _toggleLike(int index) {
    final TaskActivityEntry entry = _detail.activity[index];
    final int delta = entry.liked ? -1 : 1;
    final List<TaskActivityEntry> next = <TaskActivityEntry>[
      ..._detail.activity,
    ];
    next[index] = entry.copyWith(
      liked: !entry.liked,
      likes: (entry.likes + delta).clamp(0, 999),
    );
    _save(_detail.copyWith(activity: next));
  }

  void _send() {
    final String text = _comment.text.trim();
    if (text.isEmpty) return;
    _save(
      _detail.copyWith(
        activity: <TaskActivityEntry>[
          ..._detail.activity,
          TaskActivityEntry(
            kind: TaskActivityKind.comment,
            textKey: text,
            timeKey: 'time_now',
            author: '__you__',
            mine: true,
          ),
        ],
      ),
    );
    _comment.clear();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _toggleNotify() {
    setState(() => _notify = !_notify);
    final AppStrings s = AppStrings.of(context);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _notify ? s.captureActivityNotifyOn : s.captureActivityNotifyOff,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _author(TaskActivityEntry entry, AppStrings s) =>
      entry.mine || entry.author == '__you__'
      ? s.captureYou
      : (entry.author ?? '');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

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
                AnchorRoundIconButton(
                  key: TaskActivityPage.bellKey,
                  icon: _notify
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_none_rounded,
                  label: _notify
                      ? s.captureActivityNotifyOn
                      : s.captureActivityNotifyOff,
                  size: 48,
                  onTap: _toggleNotify,
                ),
              ],
            ),
          ),
          Expanded(
            child: _detail.activity.isEmpty
                ? Center(
                    child: Text(
                      s.captureNoActivity,
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    itemCount: _detail.activity.length,
                    separatorBuilder: (BuildContext _, int _) =>
                        const SizedBox(height: 14),
                    itemBuilder: (BuildContext context, int index) {
                      final TaskActivityEntry entry = _detail.activity[index];
                      return entry.kind == TaskActivityKind.event
                          ? _event(entry, s, c)
                          : _commentTile(entry, index, s, c);
                    },
                  ),
          ),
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

  Widget _event(TaskActivityEntry entry, AppStrings s, AppSemanticColors c) {
    final IconData icon =
        entry.textKey == 'q4_event_subtasks'
        ? Icons.checklist_rounded
        : Icons.flag_outlined;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: c.textTertiary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.taskDetailText(entry.textKey),
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            s.taskDetailText(entry.timeKey),
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentTile(
    TaskActivityEntry entry,
    int index,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final String author = _author(entry, s);
    return Row(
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
                    s.taskDetailText(entry.timeKey),
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.taskDetailText(entry.textKey),
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    if (entry.likes > 0 || entry.liked) ...<Widget>[
                      const SizedBox(height: 6),
                      GestureDetector(
                        key: Key('activity_like_$index'),
                        onTap: () => _toggleLike(index),
                        behavior: HitTestBehavior.opaque,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              entry.liked
                                  ? Icons.thumb_up_alt_rounded
                                  : Icons.thumb_up_alt_outlined,
                              size: 15,
                              color: entry.liked
                                  ? c.textPrimary
                                  : c.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${entry.likes}',
                              style: AppTextStyles.bodySmallMedium.copyWith(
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
            ],
          ),
        ),
      ],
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
    final bool canSend = _comment.text.trim().isNotEmpty;

    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 16, right: 6),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.alternate_email_rounded, size: 20, color: c.textTertiary),
          const SizedBox(width: 10),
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
                isDense: true,
                border: InputBorder.none,
                hintText: s.captureWriteComment,
                hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ),
          ),
          Icon(Icons.attach_file_rounded, size: 20, color: c.textTertiary),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            enabled: canSend,
            label: s.captureAdd,
            child: GestureDetector(
              key: TaskActivityPage.sendKey,
              onTap: canSend ? _send : null,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: canSend ? c.bgPrimary : c.bgMuted,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 22,
                  color: canSend ? c.textOnPrimary : c.textTertiary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
