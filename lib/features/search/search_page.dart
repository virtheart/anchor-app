import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/search/search_data.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// K01 Search / K02 Search results：同一个页面的两种状态。
///
/// 设计稿把它们画成两页，但区别只是「输入框是否为空」：空 → 最近搜索 +
/// 跳转到；非空 → 分类结果 + 关键词高亮。做成一个页面后，输入即切换，
/// 不需要在两个路由之间来回 push。
///
/// 搜索不建索引：直接查 [InboxStore] 的任务与项目（中英文都能搜：key 与
/// 翻译后的文案都参与匹配），再加一条示例评论。这样在 Inbox 删掉的任务
/// 立刻搜不到，结果与真实数据永远一致。
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.store, this.recent});

  final InboxStore store;

  /// 最近搜索可注入（测试里传空列表验证「没有最近搜索」的分支）。
  final List<SearchRecent>? recent;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// 示例历史要在拿到 [AppStrings] 之后才能定文案，所以放到
  /// [didChangeDependencies] 里补一次（initState 里取不到 AppStrings）。
  late List<SearchRecent> _recent;
  bool _recentSeeded = false;
  String _query = '';
  int _tabIndex = 0; // 0 = All, 1 = Tasks, 2 = Projects

  @override
  void initState() {
    super.initState();
    final List<SearchRecent>? injected = widget.recent;
    if (injected != null) {
      _recent = injected;
      _recentSeeded = true;
    } else {
      _recent = const <SearchRecent>[];
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_recentSeeded) {
      _recentSeeded = true;
      _recent = searchRecentSample(AppStrings.of(context));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _trimmed {
    final String raw = _query.trim();
    // `#Studio` 是项目检索的写法：匹配时去掉井号，否则搜不到项目。
    return raw.startsWith('#') ? raw.substring(1).trim() : raw;
  }

  SearchResults _results(AppStrings s) {
    final String q = _trimmed.toLowerCase();
    if (q.isEmpty) {
      return const SearchResults(
        tasks: <String>[],
        projects: <String>[],
        comments: <SearchComment>[],
      );
    }

    final List<String> tasks = <String>[
      for (final InboxTask t
          in widget.store.allOpenTasks.toList()..addAll(<InboxTask>[
            for (final InboxTask t in widget.store.tasks)
              if (t.done) t,
            for (final InboxTask t in widget.store.projectItems)
              if (t.done) t,
          ]))
        if (_matchesTask(t, q, s)) t.id,
    ];
    final List<String> projects = <String>[
      for (final InboxProject p in widget.store.projects)
        if (s.inboxProjectName(p.name).toLowerCase().contains(q) ||
            p.name.toLowerCase().contains(q))
          p.id,
    ];
    final List<SearchComment> comments = <SearchComment>[
      if (s
              .inboxTaskTitle(searchCommentSample.bodyKey)
              .toLowerCase()
              .contains(q) ||
          s
              .inboxTaskTitle(searchCommentSample.taskTitleKey)
              .toLowerCase()
              .contains(q))
        searchCommentSample,
    ];

    return SearchResults(tasks: tasks, projects: projects, comments: comments);
  }

  /// key 与显示文案都参与匹配：中文界面下搜 `brief` 也能命中 key 含 brief 的任务。
  bool _matchesTask(InboxTask t, String q, AppStrings s) =>
      t.titleKey.toLowerCase().contains(q) ||
      s.inboxTaskTitle(t.titleKey).toLowerCase().contains(q);

  void _submit(String value) {
    final String text = value.trim();
    if (text.isEmpty) return;
    setState(() {
      _query = text;
      _recent = <SearchRecent>[
        SearchRecent(text),
        for (final SearchRecent r in _recent)
          if (r.text.toLowerCase() != text.toLowerCase()) r,
      ].take(5).toList();
    });
  }

  void _useRecent(SearchRecent recent) {
    _controller.text = recent.text;
    _submit(recent.text);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 6 : 62;
    final SearchResults results = _results(s);
    final bool searching = _trimmed.isNotEmpty;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, 16),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: _focus.hasFocus ? c.borderFocus : c.borderSubtle,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.search, size: 18, color: c.textTertiary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            key: const Key('search_field'),
                            controller: _controller,
                            focusNode: _focus,
                            autofocus: true,
                            textInputAction: TextInputAction.search,
                            cursorColor: c.textPrimary,
                            style: AppTextStyles.bodyLargeRegular.copyWith(
                              color: c.textPrimary,
                            ),
                            onChanged: (String v) => setState(() => _query = v),
                            onSubmitted: _submit,
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: s.searchHint,
                              hintStyle: AppTextStyles.bodyLargeRegular
                                  .copyWith(color: c.textTertiary),
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          GestureDetector(
                            key: const Key('search_clear_field'),
                            onTap: () {
                              _controller.clear();
                              setState(() => _query = '');
                            },
                            child: Icon(
                              Icons.cancel,
                              size: 18,
                              color: c.textTertiary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: s.cancelLabel,
                  child: GestureDetector(
                    key: const Key('search_cancel'),
                    onTap: () => Navigator.of(context).maybePop(),
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      s.cancelLabel,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (!searching)
              ..._browseState(s, c)
            else
              ..._resultsState(s, c, results),
          ],
        ),
      ),
    );
  }

  /// 输入框为空：快捷筛选 + 最近搜索 + 跳转到。
  List<Widget> _browseState(AppStrings s, AppSemanticColors c) => <Widget>[
    SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          AnchorChip(
            label: s.searchChipDueWeek,
            icon: Icons.calendar_today_outlined,
            onTap: () => _submit(s.searchChipDueWeek),
          ),
          const SizedBox(width: 8),
          AnchorChip(
            label: s.searchChipPriorityOne,
            icon: Icons.flag_outlined,
            onTap: () => _submit(s.searchChipPriorityOne),
          ),
          const SizedBox(width: 8),
          AnchorChip(
            label: s.searchChipAssigned,
            icon: Icons.person_outline,
            onTap: () => _submit(s.searchChipAssigned),
          ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    AnchorSectionLabel(
      s.searchRecent,
      trailing: _recent.isEmpty
          ? null
          : Semantics(
              button: true,
              label: s.searchClear,
              child: GestureDetector(
                key: const Key('search_clear_recent'),
                onTap: () => setState(() => _recent = <SearchRecent>[]),
                behavior: HitTestBehavior.opaque,
                child: Text(
                  s.searchClear,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
    ),
    const SizedBox(height: 8),
    for (final SearchRecent recent in _recent)
      Semantics(
        button: true,
        label: recent.text,
        child: GestureDetector(
          onTap: () => _useRecent(recent),
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 44,
            child: Row(
              children: <Widget>[
                Icon(Icons.history, size: 18, color: c.textTertiary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    recent.text,
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Icon(Icons.north_east, size: 18, color: c.textTertiary),
              ],
            ),
          ),
        ),
      ),
    const SizedBox(height: 18),
    Text(
      s.searchJumpTo,
      style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textPrimary),
    ),
    const SizedBox(height: 12),
    SizedBox(
      height: 86,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (final InboxProject project in widget.store.projects.take(4))
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _JumpCard(
                project: project,
                strings: s,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ProjectPage(store: widget.store, projectId: project.id),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  ];

  /// 有关键词：分类 chips + 任务结果 + 评论结果。
  List<Widget> _resultsState(
    AppStrings s,
    AppSemanticColors c,
    SearchResults results,
  ) {
    final List<String> tabs = <String>[
      s.searchAll(results.total),
      s.searchTasks(results.tasks.length),
      s.searchProjects(results.projects.length),
    ];
    final bool showTasks = _tabIndex != 2;
    final bool showProjects = _tabIndex != 1;

    return <Widget>[
      SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: <Widget>[
            for (int i = 0; i < tabs.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              AnchorChip(
                label: tabs[i],
                selected: _tabIndex == i,
                height: 32,
                onTap: () => setState(() => _tabIndex = i),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (results.isEmpty) ...<Widget>[
        const SizedBox(height: 40),
        Center(
          child: Text(
            s.searchEmpty,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
        ),
      ],
      if (showProjects && results.projects.isNotEmpty) ...<Widget>[
        AnchorSectionLabel(s.searchGroupProjects),
        const SizedBox(height: 8),
        for (final String id in results.projects)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ProjectResultRow(
              project: widget.store.projectById(id)!,
              strings: s,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ProjectPage(store: widget.store, projectId: id),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
      if (showTasks && results.tasks.isNotEmpty) ...<Widget>[
        AnchorSectionLabel(s.searchGroupTasks),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.borderSubtle),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < results.tasks.length; i++) ...<Widget>[
                if (i > 0) Divider(height: 1, color: c.borderSubtle),
                _TaskResultRow(
                  task: _taskById(results.tasks[i])!,
                  strings: s,
                  query: _trimmed,
                  onTap: () => widget.store.toggleAnyTaskDone(results.tasks[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
      if (showTasks && results.comments.isNotEmpty) ...<Widget>[
        AnchorSectionLabel(s.searchGroupComments),
        const SizedBox(height: 8),
        for (final SearchComment comment in results.comments)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: c.borderSubtle),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.accentPurple.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    s.memberName(comment.authorKey).characters.first,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: c.accentPurple,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s.searchCommentHeader(
                          s.memberName(comment.authorKey),
                          s.inboxTaskTitle(comment.taskTitleKey),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.inboxTaskTitle(comment.bodyKey),
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ];
  }

  InboxTask? _taskById(String id) {
    for (final InboxTask t in <InboxTask>[
      ...widget.store.tasks,
      ...widget.store.projectItems,
    ]) {
      if (t.id == id) return t;
    }
    return null;
  }
}

class _JumpCard extends StatelessWidget {
  const _JumpCard({
    required this.project,
    required this.strings,
    required this.onTap,
  });

  final InboxProject project;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: strings.inboxProjectName(project.name),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 114,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.borderDefault),
                ),
                alignment: Alignment.center,
                child: Icon(
                  project.icon.data,
                  size: 16,
                  color: project.color.colorOf(c),
                ),
              ),
              const Spacer(),
              Text(
                strings.inboxProjectName(project.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskResultRow extends StatelessWidget {
  const _TaskResultRow({
    required this.task,
    required this.strings,
    required this.query,
    required this.onTap,
  });

  final InboxTask task;
  final AppStrings strings;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String title = strings.inboxTaskTitle(task.titleKey);
    final String projectName = task.projectId == null
        ? ''
        : strings.inboxProjectName(switch (task.projectId) {
            'q4' => 'Q4 Launch',
            'studio' => 'Studio',
            'personal' => 'Personal',
            'home' => 'Home',
            'health' => 'Health',
            _ => task.projectId!,
          });
    final String meta = <String>[
      if (projectName.isNotEmpty) projectName,
      if (task.dueKey != null) strings.inboxDue(task.dueKey!),
    ].join(' · ');

    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 66,
          child: Row(
            children: <Widget>[
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.borderStrong),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _Highlighted(
                      text: title,
                      query: query,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: c.textPrimary,
                      ),
                      highlight: c.highlightMarkerSoft,
                      highlightText: c.textPrimary,
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.captionRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectResultRow extends StatelessWidget {
  const _ProjectResultRow({
    required this.project,
    required this.strings,
    required this.onTap,
  });

  final InboxProject project;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: strings.inboxProjectName(project.name),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.tag, size: 18, color: project.color.colorOf(c)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  strings.inboxProjectName(project.name),
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              Text(
                '${project.done}/${project.total}',
                style: AppTextStyles.numberXSmall.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 关键词高亮：命中片段加浅黄底（K02 的 `Highlight Mark`），其余保持原样式。
/// 中文界面下 query 可能是英文 key，此时 [text] 里找不到片段，整段不高亮 ——
/// 这是可接受的降级，不为了高亮而把文案换回英文。
class _Highlighted extends StatelessWidget {
  const _Highlighted({
    required this.text,
    required this.query,
    required this.style,
    required this.highlight,
    required this.highlightText,
  });

  final String text;
  final String query;
  final TextStyle style;
  final Color highlight;
  final Color highlightText;

  @override
  Widget build(BuildContext context) {
    final int index = query.isEmpty
        ? -1
        : text.toLowerCase().indexOf(query.toLowerCase());
    if (index < 0) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }

    final int end = index + query.length;
    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: style,
        children: <TextSpan>[
          TextSpan(text: text.substring(0, index)),
          TextSpan(
            text: text.substring(index, end),
            style: style.copyWith(
              backgroundColor: highlight,
              color: highlightText,
            ),
          ),
          TextSpan(text: text.substring(end)),
        ],
      ),
    );
  }
}
