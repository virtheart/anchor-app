import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/insights_api.dart';
import 'package:anchor_app/core/insights_store.dart';
import 'package:anchor_app/features/insights/widgets/insights_kit.dart';

/// I03 Completed log（node 2028:6312）。
///
/// 记录来自 `tasks.completed_at`，按完成时刻倒序、按本地日期分组；
/// 项目筛选胶囊由真实记录里的项目动态生成，搜索同时匹配任务与项目名。
class CompletedLogPage extends StatefulWidget {
  const CompletedLogPage({super.key, this.store, this.today});

  final InsightsStore? store;

  /// 只影响分组标题里的「今天」；测试可注入固定日期。
  final DateTime? today;

  static const Key searchKey = Key('insights_log_search');
  static const Key searchFieldKey = Key('insights_log_search_field');
  static const Key searchClearKey = Key('insights_log_search_clear');
  static const Key emptyKey = Key('insights_log_empty');
  static const Key retryKey = Key('insights_log_retry');
  static const Key filterAllKey = Key('insights_log_filter_all');

  static Key filterKey(String? projectId) =>
      ValueKey<String>('insights_log_filter_${projectId ?? 'all'}');

  @override
  State<CompletedLogPage> createState() => _CompletedLogPageState();
}

class _CompletedLogPageState extends State<CompletedLogPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  InsightsStore? _store;
  String? _projectId;
  bool _searching = false;
  String _query = '';

  DateTime get _today => widget.today ?? DateTime.now();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final InsightsStore store = widget.store ?? InsightsScope.of(context);
    if (!identical(store, _store)) {
      _store = store;
      scheduleMicrotask(store.ensureCompletions);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _controller.clear();
      _query = '';
      _focus.unfocus();
    }
  }

  void _clearQuery() {
    _controller.clear();
    setState(() => _query = '');
    _focus.requestFocus();
  }

  List<_ProjectFilter> _filters() {
    final InsightsStore? store = _store;
    if (store == null) return const <_ProjectFilter>[];
    final Map<String, _ProjectFilter> unique = <String, _ProjectFilter>{};
    for (final InsightsCompletionData item in store.completions) {
      final String? id = item.projectId;
      if (id == null) continue;
      unique.putIfAbsent(
        id,
        () => _ProjectFilter(
          id: id,
          name: item.projectName ?? '',
          color: item.projectColor,
        ),
      );
    }
    final List<_ProjectFilter> filters = unique.values.toList()
      ..sort((_ProjectFilter a, _ProjectFilter b) => a.name.compareTo(b.name));
    return filters;
  }

  List<_DayLog> _filtered() {
    final InsightsStore? store = _store;
    if (store == null) return const <_DayLog>[];
    final String query = _query.trim().toLowerCase();
    bool matches(InsightsCompletionData entry) {
      if (_projectId != null && entry.projectId != _projectId) return false;
      if (query.isEmpty) return true;
      final String title = entry.title.toLowerCase();
      final String project = (entry.projectName ?? '').toLowerCase();
      return title.contains(query) || project.contains(query);
    }

    final Map<DateTime, List<InsightsCompletionData>> days =
        <DateTime, List<InsightsCompletionData>>{};
    for (final InsightsCompletionData entry in store.completions) {
      if (!matches(entry)) continue;
      final DateTime local = entry.completedAt.toLocal();
      final DateTime day = DateTime(local.year, local.month, local.day);
      days.putIfAbsent(day, () => <InsightsCompletionData>[]).add(entry);
    }
    final List<DateTime> keys = days.keys.toList()
      ..sort((DateTime a, DateTime b) => b.compareTo(a));
    return <_DayLog>[
      for (final DateTime day in keys) _DayLog(date: day, entries: days[day]!),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InsightsStore? store = _store;
    if (store == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, Widget? _) {
        final List<_DayLog> logs = _filtered();
        return InsightsPageScaffold(
          title: s.insightsCompletedTitle,
          trailing: <Widget>[
            InsightsCircleButton(
              key: CompletedLogPage.searchKey,
              icon: _searching ? Icons.close : Icons.search,
              label: s.insightsSearchLabel,
              onTap: _toggleSearch,
            ),
          ],
          children: <Widget>[
            if (_searching) ...<Widget>[
              _SearchBar(
                strings: s,
                colors: c,
                controller: _controller,
                focus: _focus,
                showClear: _query.isNotEmpty,
                onChanged: (String value) => setState(() => _query = value),
                onClear: _clearQuery,
              ),
              const SizedBox(height: 12),
            ],
            _Filters(
              filters: _filters(),
              selected: _projectId,
              strings: s,
              colors: c,
              onPicked: (String? id) => setState(() => _projectId = id),
            ),
            if (store.completionsFailed && store.completions.isEmpty)
              SizedBox(
                height: 240,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      s.insightsLoadFailed,
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      key: CompletedLogPage.retryKey,
                      onPressed: store.refreshCompletions,
                      child: Text(s.insightsRetry),
                    ),
                  ],
                ),
              )
            else if (store.completionsLoading && store.completions.isEmpty)
              const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (logs.isEmpty)
              _Empty(strings: s, colors: c)
            else
              for (final _DayLog day in logs) ...<Widget>[
                const SizedBox(height: 14),
                SizedBox(
                  height: 20,
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          s.insightsDayLabel(day.date, _today),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMediumMedium.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.insightsDoneCount(day.entries.length),
                        style: AppTextStyles.labelSmall.copyWith(
                          height: 18 / 12,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _LogCard(entries: day.entries, strings: s, colors: c),
              ],
          ],
        );
      },
    );
  }
}

class _ProjectFilter {
  const _ProjectFilter({
    required this.id,
    required this.name,
    required this.color,
  });

  final String id;
  final String name;
  final String? color;
}

class _DayLog {
  const _DayLog({required this.date, required this.entries});

  final DateTime date;
  final List<InsightsCompletionData> entries;
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.strings,
    required this.colors,
    required this.controller,
    required this.focus,
    required this.showClear,
    required this.onChanged,
    required this.onClear,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final TextEditingController controller;
  final FocusNode focus;
  final bool showClear;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: Row(
      children: <Widget>[
        Icon(Icons.search, size: 18, color: colors.textTertiary),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            key: CompletedLogPage.searchFieldKey,
            controller: controller,
            focusNode: focus,
            autofocus: true,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: colors.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: strings.insightsSearchHint,
              hintStyle: AppTextStyles.bodyMediumRegular.copyWith(
                color: colors.textTertiary,
              ),
            ),
          ),
        ),
        if (showClear)
          Semantics(
            button: true,
            label: strings.searchClear,
            child: GestureDetector(
              key: CompletedLogPage.searchClearKey,
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: Icon(Icons.close, size: 16, color: colors.textTertiary),
            ),
          ),
      ],
    ),
  );
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.filters,
    required this.selected,
    required this.strings,
    required this.colors,
    required this.onPicked,
  });

  final List<_ProjectFilter> filters;
  final String? selected;
  final AppStrings strings;
  final AppSemanticColors colors;
  final ValueChanged<String?> onPicked;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 34,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          _ProjectChip(
            projectId: null,
            label: strings.insightsAllProjects,
            selected: selected == null,
            colors: colors,
            onTap: () => onPicked(null),
          ),
          for (final _ProjectFilter filter in filters) ...<Widget>[
            const SizedBox(width: 8),
            _ProjectChip(
              projectId: filter.id,
              label: filter.name,
              selected: selected == filter.id,
              colors: colors,
              onTap: () => onPicked(filter.id),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ProjectChip extends StatelessWidget {
  const _ProjectChip({
    required this.projectId,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String? projectId;
  final String label;
  final bool selected;
  final AppSemanticColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: CompletedLogPage.filterKey(projectId),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: selected ? 32 : 34,
          padding: EdgeInsets.only(
            left: projectId == null || selected ? 14 : 10,
            right: 14,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.bgPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: selected ? null : Border.all(color: colors.borderDefault),
          ),
          child: Row(
            children: <Widget>[
              if (projectId != null && !selected) ...<Widget>[
                Icon(Icons.tag, size: 16, color: colors.textPrimary),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style:
                    (selected
                            ? AppTextStyles.labelSmallSemiBold
                            : AppTextStyles.labelSmall)
                        .copyWith(
                          height: 18 / 12,
                          color: selected
                              ? colors.textOnPrimary
                              : colors.textPrimary,
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({
    required this.entries,
    required this.strings,
    required this.colors,
  });

  final List<InsightsCompletionData> entries;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: colors.borderSubtle),
    ),
    child: Column(
      children: <Widget>[
        for (int i = 0; i < entries.length; i++) ...<Widget>[
          if (i > 0)
            Divider(height: 1, thickness: 1, color: colors.borderSubtle),
          _LogRow(entry: entries[i], strings: strings, colors: colors),
        ],
      ],
    ),
  );
}

class _LogRow extends StatelessWidget {
  const _LogRow({
    required this.entry,
    required this.strings,
    required this.colors,
  });

  final InsightsCompletionData entry;
  final AppStrings strings;
  final AppSemanticColors colors;

  Color _projectColor(BuildContext context) {
    final Color fallback = AppSemanticColors.of(context).textTertiary;
    return switch (entry.projectColor) {
      'red' => AppSemanticColors.of(context).accentRed,
      'orange' => AppSemanticColors.of(context).accentOrange,
      'green' => AppSemanticColors.of(context).accentGreen,
      'teal' => AppSemanticColors.of(context).accentSky,
      'blue' => AppSemanticColors.of(context).accentSky,
      'indigo' => AppSemanticColors.of(context).accentPurple,
      'purple' => AppSemanticColors.of(context).accentPurple,
      'pink' => AppSemanticColors.of(context).accentPink,
      _ => fallback,
    };
  }

  @override
  Widget build(BuildContext context) {
    final DateTime local = entry.completedAt.toLocal();
    final String project = entry.projectName ?? strings.projectName('inbox');
    final String time = strings.time(TimeOfDay.fromDateTime(local));

    return SizedBox(
      height: 60,
      child: Row(
        children: <Widget>[
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: colors.bgPrimary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.check, size: 11, color: colors.textOnPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    height: 18 / 12,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _projectColor(context),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        project,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            time,
            maxLines: 1,
            style: AppTextStyles.labelSmall.copyWith(
              color: colors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Padding(
    key: CompletedLogPage.emptyKey,
    padding: const EdgeInsets.only(top: 56),
    child: Column(
      children: <Widget>[
        Icon(Icons.task_alt, size: 28, color: colors.textTertiary),
        const SizedBox(height: 8),
        Text(
          strings.insightsNoResults,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMediumRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
