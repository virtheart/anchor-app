import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/insights/insights_data.dart';
import 'package:anchor_app/features/insights/widgets/insights_kit.dart';

/// I03 Completed log（node 2028:6312）。
///
/// 结构：项目筛选胶囊 + 按天分组（日期 + N done）+ 白色记录卡（每行 60）。
///
/// 交互：筛选胶囊与右上搜索都能过滤记录；搜索在顶栏下方展开，
/// 组合条件是「项目 AND 关键词」，清空后回到全部。
class CompletedLogPage extends StatefulWidget {
  const CompletedLogPage({super.key, this.today});

  final DateTime? today;

  static const Key searchKey = Key('insights_log_search');
  static const Key searchFieldKey = Key('insights_log_search_field');
  static const Key searchClearKey = Key('insights_log_search_clear');
  static const Key emptyKey = Key('insights_log_empty');

  static const Key filterAllKey = Key('insights_log_filter_all');
  static const Key filterStudioKey = Key('insights_log_filter_studio');
  static const Key filterPersonalKey = Key('insights_log_filter_personal');

  static Key filterKey(String? projectKey) => switch (projectKey) {
    'studio' => filterStudioKey,
    'personal' => filterPersonalKey,
    _ => filterAllKey,
  };

  @override
  State<CompletedLogPage> createState() => _CompletedLogPageState();
}

class _CompletedLogPageState extends State<CompletedLogPage> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  String? _projectKey;
  bool _searching = false;
  String _query = '';

  DateTime get _today => widget.today ?? DateTime.now();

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

  List<InsightsDayLog> _filtered(AppStrings s) {
    final String query = _query.trim().toLowerCase();
    bool matches(InsightsCompletion entry) {
      if (_projectKey != null && entry.projectKey != _projectKey) return false;
      if (query.isEmpty) return true;
      final String title = s.insightsTaskTitle(entry.titleKey).toLowerCase();
      final String project = s.projectName(entry.projectKey).toLowerCase();
      return title.contains(query) || project.contains(query);
    }

    return <InsightsDayLog>[
      for (final InsightsDayLog day in insightsCompletionLog(_today))
        if (day.entries.any(matches))
          InsightsDayLog(
            date: day.date,
            entries: <InsightsCompletion>[
              for (final InsightsCompletion entry in day.entries)
                if (matches(entry)) entry,
            ],
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<InsightsDayLog> logs = _filtered(s);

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
          selected: _projectKey,
          strings: s,
          colors: c,
          onPicked: (String? key) => setState(() => _projectKey = key),
        ),
        if (logs.isEmpty)
          _Empty(strings: s, colors: c)
        else
          for (final InsightsDayLog day in logs) ...<Widget>[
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
  }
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
    required this.selected,
    required this.strings,
    required this.colors,
    required this.onPicked,
  });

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
          for (int i = 0; i < insightsLogFilters.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            _ProjectChip(
              projectKey: insightsLogFilters[i],
              selected: insightsLogFilters[i] == selected,
              strings: strings,
              colors: colors,
              onTap: () => onPicked(insightsLogFilters[i]),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ProjectChip extends StatelessWidget {
  const _ProjectChip({
    required this.projectKey,
    required this.selected,
    required this.strings,
    required this.colors,
    required this.onTap,
  });

  final String? projectKey;
  final bool selected;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = projectKey == null
        ? strings.insightsAllProjects
        : strings.projectName(projectKey!);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: CompletedLogPage.filterKey(projectKey),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: selected ? 32 : 34,
          padding: EdgeInsets.only(
            left: projectKey == null || selected ? 14 : 10,
            right: 14,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.bgPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: selected ? null : Border.all(color: colors.borderDefault),
          ),
          child: Row(
            children: <Widget>[
              if (projectKey != null && !selected) ...<Widget>[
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

  final List<InsightsCompletion> entries;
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

  final InsightsCompletion entry;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final String title = strings.insightsTaskTitle(entry.titleKey);
    final String project = strings.projectName(entry.projectKey);
    final String time = strings.time(TimeOfDay.fromDateTime(entry.at));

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
                  title,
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
                        color: insightsProjectColor(context, entry.projectKey),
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
