import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/new_project_sheet.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/search/search_page.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// D03 Browse：项目总览 + 四个统计入口。
///
/// 设计稿是 Inbox Tab 内的子页（顶部大标题 Browse、底部 Inbox 高亮），
/// 所以从 D01 的「更多 → 浏览项目」进入，返回即回 Inbox。
///
/// 流程：统计卡 → 对应筛选（本版只做视觉，数据接上后再跳）；
///       项目行 → D04 项目页；加号 → D06 新建项目；Edit → 行尾出现删除。
class BrowsePage extends StatefulWidget {
  const BrowsePage({super.key, required this.store});

  final InboxStore store;

  @override
  State<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends State<BrowsePage> {
  bool _editing = false;

  void _openProject(InboxProject project) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ProjectPage(
        store: widget.store,
        projectId: project.id,
        initialView: project.defaultView,
      ),
    ),
  );

  Future<void> _newProject() async {
    final InboxProject? created = await NewProjectSheet.show(
      context,
      store: widget.store,
    );
    if (!mounted || created == null) return;
    _openProject(created);
  }

  Future<void> _deleteProject(InboxProject project) async {
    final AppStrings s = AppStrings.of(context);
    final bool ok = await AnchorDialog.show(
      context,
      title: s.deleteConfirmTitle,
      description: s.deleteConfirmDescription(s.inboxProjectName(project.name)),
      primaryLabel: s.deleteConfirmPrimary,
      secondaryLabel: s.cancelLabel,
      icon: Icons.delete_outline,
      badgeIcon: Icons.priority_high,
      destructive: true,
    );
    if (!mounted || !ok) return;
    widget.store.deleteProject(project.id);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final InboxBrowseStats stats = widget.store.browseStats;

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 70;
    final double bottom = MediaQuery.viewPaddingOf(context).bottom + 16;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: AnimatedBuilder(
        animation: widget.store,
        builder: (BuildContext context, Widget? _) => ListView(
          padding: EdgeInsets.fromLTRB(20, top, 20, bottom),
          children: <Widget>[
            SizedBox(
              height: 40,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.browseTitle,
                      style: AppTextStyles.headingH1.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  AnchorRoundIconButton(
                    key: const Key('browse_search'),
                    icon: Icons.search,
                    label: s.inboxMenuSearch,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => SearchPage(store: widget.store),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnchorRoundIconButton(
                    key: const Key('browse_new_project'),
                    icon: Icons.add,
                    label: s.newProjectTitle,
                    onTap: _newProject,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    icon: Icons.wb_sunny_outlined,
                    label: s.browseToday,
                    value: stats.today,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.calendar_today_outlined,
                    label: s.browseUpcoming,
                    value: stats.upcoming,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    icon: Icons.flag_outlined,
                    label: s.browsePriorityOne,
                    value: stats.priorityOne,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.person_outline,
                    label: s.browseAssigned,
                    value: stats.assigned,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 24,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.browseProjects,
                      style: AppTextStyles.headingH5.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.store.projects.isNotEmpty)
                    Semantics(
                      button: true,
                      label: s.browseEdit,
                      child: GestureDetector(
                        key: const Key('browse_edit'),
                        onTap: () => setState(() => _editing = !_editing),
                        behavior: HitTestBehavior.opaque,
                        child: Text(
                          _editing ? s.done : s.browseEdit,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: c.borderSubtle),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: widget.store.projects.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        s.browseNoProjects,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmallRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    )
                  : Column(
                      children: <Widget>[
                        for (int i = 0;
                            i < widget.store.projects.length;
                            i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: c.borderSubtle),
                          _ProjectRow(
                            project: widget.store.projects[i],
                            strings: s,
                            editing: _editing,
                            onTap: () =>
                                _openProject(widget.store.projects[i]),
                            onDelete: () =>
                                _deleteProject(widget.store.projects[i]),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 96,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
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
                child: Icon(icon, size: 18, color: c.textPrimary),
              ),
              const Spacer(),
              Text(
                '$value',
                style: AppTextStyles.numberMedium.copyWith(
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(color: c.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow({
    required this.project,
    required this.strings,
    required this.editing,
    required this.onTap,
    required this.onDelete,
  });

  final InboxProject project;
  final AppStrings strings;
  final bool editing;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: strings.inboxProjectName(project.name),
      child: GestureDetector(
        key: Key('project_row_${project.id}'),
        onTap: editing ? null : onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 56,
          child: Row(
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
                  Icons.tag,
                  size: 16,
                  color: project.color.colorOf(c),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      strings.inboxProjectName(project.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: 150,
                      child: AnchorProgressBar(
                        value: project.progress,
                        height: 4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${project.done}/${project.total}',
                style: AppTextStyles.numberXSmall.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              if (editing)
                GestureDetector(
                  key: Key('project_delete_${project.id}'),
                  onTap: onDelete,
                  child: Icon(
                    Icons.remove_circle_outline,
                    size: 20,
                    color: c.textDanger,
                  ),
                )
              else
                Icon(Icons.chevron_right, size: 18, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
