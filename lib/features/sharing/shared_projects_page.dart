import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L01「Shared projects」：只列通过邀请加入、有多名成员的项目。
///
/// 设计稿 L 分区没有这一页。按业务口径，个人项目（members = 1）不属于
/// 共享项目，所以这里直接用 [InboxStore.sharedProjects] 过滤，和 L01
/// 行尾的数字保持同一个来源；行内保留完成进度与成员数，点进 D04 继续
/// 看任务与成员。
class SharedProjectsPage extends StatelessWidget {
  const SharedProjectsPage({super.key, required this.store});

  final InboxStore store;

  static const Key listKey = Key('shared_projects_list');

  void _open(BuildContext context, InboxProject project) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ProjectPage(
            store: store,
            projectId: project.id,
            initialView: project.defaultView,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SettingsPageScaffold(
      title: s.profileSharedProjects,
      children: <Widget>[
        AnimatedBuilder(
          animation: store,
          builder: (BuildContext context, Widget? _) {
            final List<InboxProject> projects = store.sharedProjects;
            if (projects.isEmpty) {
              return _SharedProjectsEmpty(strings: s, colors: c);
            }
            return Column(
              key: listKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    s.sharedProjectsCount(projects.length),
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
                SettingsSection(
                  label: '',
                  showLabel: false,
                  rows: <Widget>[
                    for (final InboxProject project in projects)
                      SettingsRow(
                        key: Key('shared_project_${project.id}'),
                        tile: _ProjectTile(project: project),
                        icon: project.icon.data,
                        title: s.inboxProjectName(project.name),
                        subtitle: s.sharedProjectMeta(
                          project.done,
                          project.total,
                          project.members,
                        ),
                        showChevron: true,
                        height: 62,
                        onTap: () => _open(context, project),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({required this.project});

  final InboxProject project;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: c.borderDefault),
      ),
      alignment: Alignment.center,
      child: Icon(project.icon.data, size: 16, color: project.color.colorOf(c)),
    );
  }
}

class _SharedProjectsEmpty extends StatelessWidget {
  const _SharedProjectsEmpty({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
    child: Column(
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.bgSubtle,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.group_outlined,
            size: 22,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          strings.sharedProjectsEmptyTitle,
          style: AppTextStyles.headingH5.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          strings.sharedProjectsEmptyBody,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmallRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
