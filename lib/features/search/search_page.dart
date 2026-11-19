import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/search_api.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/search/search_data.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// K01 Search / K02 Search results：同一个页面的两种状态。
///
/// 挂载 [SearchApiScope] 时走服务端搜索（Meilisearch 优先，后端自动回退
/// 数据库）；单页测试或网络失败时退回 [InboxStore] 本地匹配，界面不空转。
/// 搜索历史存在 AppSettings，跨启动保留最近 5 条。
class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.store,
    this.recent,
    this.api,
    this.debounce = const Duration(milliseconds: 300),
  });

  final InboxStore store;

  /// 最近搜索可注入（测试里传空列表验证「没有最近搜索」的分支）。
  final List<SearchRecent>? recent;

  /// 显式注入优先于 [SearchApiScope]，便于组件测试替换网络。
  final SearchApi? api;

  final Duration debounce;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

enum _QuickFilter { dueWeek, priorityOne, assigned }

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  SearchApi? _api;
  late List<String> _recent;
  bool _recentLoaded = false;
  String _query = '';
  _QuickFilter? _filter;
  int _tabIndex = 0; // 0 = All, 1 = Tasks, 2 = Projects

  Timer? _debounce;
  int _requestSeq = 0;
  bool _loading = false;
  bool _hasRemote = false;
  SearchResponse _remote = SearchResponse.empty;

  @override
  void initState() {
    super.initState();
    _recent = <String>[
      for (final SearchRecent item in widget.recent ?? const <SearchRecent>[])
        item.text,
    ];
    _recentLoaded = widget.recent != null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _api = widget.api ?? SearchApiScope.maybeOf(context);
    if (!_recentLoaded) {
      _recentLoaded = true;
      _recent = AppSettingsScope.of(context).recentSearches;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _rawQuery => _query.trim();

  String get _trimmed {
    final String raw = _rawQuery;
    // `#Studio` 是项目检索的写法：匹配时去掉井号，否则搜不到项目。
    return raw.startsWith('#') ? raw.substring(1).trim() : raw;
  }

  bool get _searching => _trimmed.isNotEmpty || _filter != null;

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      _hasRemote = false;
      if (!_searching) {
        _remote = SearchResponse.empty;
        _loading = false;
      }
    });
    _debounce?.cancel();
    if (!_searching) {
      _requestSeq += 1;
      return;
    }
    _debounce = Timer(widget.debounce, _runSearch);
  }

  Future<void> _runSearch() async {
    final SearchApi? api = _api;
    if (api == null) return;
    final int seq = ++_requestSeq;
    setState(() => _loading = true);
    try {
      final SearchResponse response = await api.search(
        query: _trimmed,
        due: _filter == _QuickFilter.dueWeek ? 'week' : null,
        priority: _filter == _QuickFilter.priorityOne ? 1 : null,
        assigned: _filter == _QuickFilter.assigned,
      );
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _remote = response;
        _hasRemote = true;
        _loading = false;
      });
    } on ApiException catch (error) {
      debugPrint('search failed: ${error.statusCode} ${error.detail}');
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _hasRemote = false;
        _remote = SearchResponse.empty;
        _loading = false;
      });
    } catch (error) {
      debugPrint('search failed: $error');
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _hasRemote = false;
        _remote = SearchResponse.empty;
        _loading = false;
      });
    }
  }

  void _submit(String value) {
    final String text = value.trim();
    if (text.isEmpty) return;
    setState(() {
      _query = text;
      _recent = <String>[
        text,
        for (final String item in _recent)
          if (item.toLowerCase() != text.toLowerCase()) item,
      ].take(5).toList(growable: false);
    });
    AppSettingsScope.of(context).addRecentSearch(text);
    _debounce?.cancel();
    unawaited(_runSearch());
  }

  void _useRecent(String text) {
    _controller.text = text;
    _submit(text);
  }

  void _toggleFilter(_QuickFilter filter) {
    setState(() {
      _filter = _filter == filter ? null : filter;
      _tabIndex = 0;
    });
    _debounce?.cancel();
    if (_searching) {
      unawaited(_runSearch());
    } else {
      _requestSeq += 1;
      setState(() {
        _hasRemote = false;
        _remote = SearchResponse.empty;
        _loading = false;
      });
    }
  }

  void _clearRecent() {
    setState(() => _recent = <String>[]);
    AppSettingsScope.of(context).clearRecentSearches();
  }

  void _openProject(String id) {
    if (widget.store.projectById(id) == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProjectPage(store: widget.store, projectId: id),
      ),
    );
  }

  SearchResponse _localResults(AppStrings s) {
    final String q = _trimmed.toLowerCase();
    final DateTime today = DateTime.now();
    final DateTime start = DateTime(today.year, today.month, today.day);
    final DateTime weekEnd = start.add(const Duration(days: 7));
    bool matchesText(String text) =>
        q.isNotEmpty && text.toLowerCase().contains(q);

    bool matchesFilter(InboxTask task) => switch (_filter) {
      null => true,
      _QuickFilter.priorityOne => task.priority == InboxPriority.p1,
      _QuickFilter.assigned => task.assigneeId != null,
      _QuickFilter.dueWeek =>
        task.scheduledOn != null &&
            !task.scheduledOn!.isBefore(start) &&
            task.scheduledOn!.isBefore(weekEnd),
    };

    bool matchesTask(InboxTask task) {
      final String title = s.inboxTaskTitle(task.titleKey);
      return matchesFilter(task) &&
          (matchesText(title) || matchesText(task.titleKey));
    }

    final Map<String, InboxTask> merged = <String, InboxTask>{};
    for (final InboxTask task in <InboxTask>[
      ...widget.store.tasks,
      ...widget.store.projectItems,
    ]) {
      merged[task.id] = task;
    }

    final bool projectOnly = _rawQuery.startsWith('#');
    final List<SearchTaskHit> tasks = projectOnly
        ? const <SearchTaskHit>[]
        : <SearchTaskHit>[
            for (final InboxTask task in merged.values)
              if (matchesTask(task))
                SearchTaskHit(
                  id: task.id,
                  title: s.inboxTaskTitle(task.titleKey),
                  priority: task.priority.rank,
                  projectId: task.projectId,
                  projectName: task.projectId == null
                      ? null
                      : s.inboxProjectName(task.projectId!),
                  done: task.done,
                  scheduledOn: task.scheduledOn,
                  assigneeId: task.assigneeId,
                  assigneeName: task.assigneeName,
                ),
          ];
    final List<SearchProjectHit> projects = <SearchProjectHit>[
      for (final InboxProject project in widget.store.projects)
        if (matchesText(s.inboxProjectName(project.name)) ||
            matchesText(project.name))
          SearchProjectHit(
            id: project.id,
            name: s.inboxProjectName(project.name),
            icon: project.icon.name,
            color: project.color.name,
            taskCount: project.total,
            doneCount: project.done,
          ),
    ];
    return SearchResponse(tasks: tasks, projects: projects);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 6 : 62;
    final SearchResponse results = _hasRemote ? _remote : _localResults(s);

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
                            onChanged: _onQueryChanged,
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
                        if (_loading)
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: c.textTertiary,
                            ),
                          )
                        else if (_query.isNotEmpty)
                          GestureDetector(
                            key: const Key('search_clear_field'),
                            onTap: () {
                              _controller.clear();
                              _onQueryChanged('');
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
            if (!_searching)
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
    _quickFilters(s),
    const SizedBox(height: 18),
    if (_recent.isNotEmpty) ...<Widget>[
      AnchorSectionLabel(
        s.searchRecent,
        trailing: Semantics(
          button: true,
          label: s.searchClear,
          child: GestureDetector(
            key: const Key('search_clear_recent'),
            onTap: _clearRecent,
            behavior: HitTestBehavior.opaque,
            child: Text(
              s.searchClear,
              style: AppTextStyles.labelSmall.copyWith(color: c.textPrimary),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      for (final String recent in _recent)
        Semantics(
          button: true,
          label: recent,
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
                      recent,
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
    ],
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
                onTap: () => _openProject(project.id),
              ),
            ),
        ],
      ),
    ),
  ];

  List<Widget> _resultsState(
    AppStrings s,
    AppSemanticColors c,
    SearchResponse results,
  ) {
    final List<String> tabs = <String>[
      s.searchAll(results.total),
      s.searchTasks(results.tasks.length),
      s.searchProjects(results.projects.length),
    ];
    final bool showTasks = _tabIndex != 2;
    final bool showProjects = _tabIndex != 1;

    return <Widget>[
      _quickFilters(s),
      const SizedBox(height: 12),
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
      if (results.isEmpty && !_loading) ...<Widget>[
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
        for (final SearchProjectHit hit in results.projects)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ProjectResultRow(
              hit: hit,
              onTap: () => _openProject(hit.id),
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
                  hit: results.tasks[i],
                  query: _trimmed,
                  onTap: () =>
                      widget.store.toggleAnyTaskDone(results.tasks[i].id),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    ];
  }

  Widget _quickFilters(AppStrings s) {
    final double height = _searching ? 32 : 34;
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          AnchorChip(
            label: s.searchChipDueWeek,
            icon: Icons.calendar_today_outlined,
            selected: _filter == _QuickFilter.dueWeek,
            height: height,
            onTap: () => _toggleFilter(_QuickFilter.dueWeek),
          ),
          const SizedBox(width: 8),
          AnchorChip(
            label: s.searchChipPriorityOne,
            icon: Icons.flag_outlined,
            selected: _filter == _QuickFilter.priorityOne,
            height: height,
            onTap: () => _toggleFilter(_QuickFilter.priorityOne),
          ),
          const SizedBox(width: 8),
          AnchorChip(
            label: s.searchChipAssigned,
            icon: Icons.person_outline,
            selected: _filter == _QuickFilter.assigned,
            height: height,
            onTap: () => _toggleFilter(_QuickFilter.assigned),
          ),
        ],
      ),
    );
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
    required this.hit,
    required this.query,
    required this.onTap,
  });

  final SearchTaskHit hit;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String meta = <String>[
      if (hit.projectName != null && hit.projectName!.isNotEmpty)
        hit.projectName!,
      if (hit.assigneeName != null && hit.assigneeName!.isNotEmpty)
        hit.assigneeName!,
    ].join(' · ');

    return Semantics(
      button: true,
      label: hit.title,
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
                  color: hit.done ? c.textPrimary : Colors.transparent,
                  border: Border.all(
                    color: hit.done ? c.textPrimary : c.borderStrong,
                  ),
                ),
                child: hit.done
                    ? Icon(Icons.check, size: 12, color: c.bgSurface)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _Highlighted(
                      text: hit.title,
                      query: query,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: hit.done ? c.textSecondary : c.textPrimary,
                        decoration: hit.done
                            ? TextDecoration.lineThrough
                            : null,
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
  const _ProjectResultRow({required this.hit, required this.onTap});

  final SearchProjectHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InboxProjectColor color = InboxProjectColor.values.firstWhere(
      (InboxProjectColor value) => value.name == hit.color,
      orElse: () => InboxProjectColor.blue,
    );
    final InboxProjectIcon icon = InboxProjectIcon.values.firstWhere(
      (InboxProjectIcon value) => value.name == hit.icon,
      orElse: () => InboxProjectIcon.hash,
    );
    return Semantics(
      button: true,
      label: hit.name,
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
              Icon(icon.data, size: 18, color: color.colorOf(c)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hit.name,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              Text(
                '${hit.doneCount}/${hit.taskCount}',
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
