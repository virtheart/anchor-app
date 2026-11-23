import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/notification_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/capture/reminder_limit_guard.dart';
import 'package:anchor_app/features/capture/task_detail_bridge.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/habits/habit_detail_page.dart';
import 'package:anchor_app/features/habits/habit_scope.dart';
import 'package:anchor_app/features/habits/habits_data.dart';
import 'package:anchor_app/features/profile/notifications_page.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/search/notification_detail_page.dart';
import 'package:anchor_app/features/search/search_data.dart';
import 'package:anchor_app/features/today/today_scenario_launcher.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// K03 Notifications / K04 空状态。
///
/// 未读用「浅灰卡 + 右上红点」，已读无底色 —— 与设计稿一致。点一条即标记
/// 已读；筛到没有内容时落到 K04 的空状态。齿轮进 L04 通知设置（同一套设置
/// 页面，避免出现第二个「通知设置」入口）。
class NotificationsCenterPage extends StatefulWidget {
  const NotificationsCenterPage({super.key, this.store});

  final NotificationsStore? store;

  @override
  State<NotificationsCenterPage> createState() =>
      _NotificationsCenterPageState();
}

class _NotificationsCenterPageState extends State<NotificationsCenterPage> {
  NotificationsStore? _fallback;
  final TaskDetailStore _details = TaskDetailStore();
  bool _loadedRemote = false;

  NotificationsStore get _store =>
      widget.store ??
      NotificationsScope.maybeOf(context) ??
      (_fallback ??= NotificationsStore());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedRemote) return;
    _loadedRemote = true;
    if (_store.isRemote) {
      // didChangeDependencies 在 build 期间执行，load() 的 notifyListeners
      // 会让 InheritedNotifier 在构建中标脏；推迟到当前帧之后。
      final NotificationsStore store = _store;
      scheduleMicrotask(store.load);
    }
  }

  @override
  void dispose() {
    _fallback?.dispose();
    super.dispose();
  }

  /// 点一条通知：标记已读，能定位到任务 / 习惯就打开详情；项目类通知
  /// 只保留已读状态。
  Future<void> _open(AppNotification notification) async {
    _store.markRead(notification.id);
    if (!mounted) return;

    // 审核结果：没有任务可跳，直接落到能处理它的个人信息页。
    if (notification.serverKind == 'content_moderation' &&
        notification.kind == NotificationKind.moderation) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const PersonalInfoPage()),
      );
      return;
    }

    final String? taskId = notification.taskId;
    final TaskStore? tasks = TaskStoreScope.maybeOf(context);
    final TaskData? data = tasks?.taskById(taskId);
    if (tasks != null && data != null) {
      await TaskDetailPage.push(
        context,
        task: todayTaskFromData(data),
        store: _details,
        initialDetail: detailFromData(data),
        onChanged: (TaskDetail detail) => unawaited(
          _saveTask(
            tasks,
            data.id,
            detailPatch(
              detail,
              fallbackDate: DateTime.now(),
              strings: AppStrings.of(context),
            ),
          ),
        ),
        onSkip: data.seriesId == null ? null : () => _skipTask(tasks, data.id),
      );
      return;
    }

    final String? habitId = notification.habitId;
    final HabitsStore? habits = HabitStoreScope.maybeOf(context);
    if (habits != null && habits.byId(habitId ?? '') != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => HabitDetailPage(store: habits, habitId: habitId!),
        ),
      );
      return;
    }

    // 简报 / 晚间回顾没有任务可跳转，回到 Today 打开对应场景页；
    // 其他无目标的通知至少进入内容页，而不是只把红点消掉。
    if (notification.kind == NotificationKind.brief) {
      final Future<bool> Function()? opener =
          notification.serverKind == 'evening_review'
          ? TodayScenarioLauncher.openEveningReview
          : TodayScenarioLauncher.openMorningBrief;
      if (opener != null) {
        final NavigatorState navigator = Navigator.of(context);
        navigator.popUntil((Route<dynamic> route) => route.isFirst);
        if (await opener()) return;
        await navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => NotificationDetailPage(notification: notification),
          ),
        );
        return;
      }
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NotificationDetailPage(notification: notification),
      ),
    );
  }

  Future<void> _saveTask(
    TaskStore tasks,
    String id,
    Map<String, dynamic> patch,
  ) async {
    try {
      await tasks.updateTask(id, patch);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (await handleReminderLimitError(context, error)) {
        unawaited(tasks.load(force: true));
        return;
      }
      // 其他错误详情页本身不弹，下一次刷新会回到服务端状态。
    }
  }

  Future<void> _skipTask(TaskStore tasks, String id) async {
    try {
      await tasks.setSkipped(id);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop : 62;
    final double bottom = MediaQuery.viewPaddingOf(context).bottom + 16;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: AnimatedBuilder(
        animation: _store,
        builder: (BuildContext context, Widget? _) {
          final List<AppNotification> today = _store.inGroup('today');
          final List<AppNotification> earlier = _store.inGroup('earlier');
          final bool empty = today.isEmpty && earlier.isEmpty;

          return Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, top, 20, 0),
                child: AnchorPageTopBar(
                  title: s.notificationsTitle,
                  trailing: <Widget>[
                    AnchorRoundIconButton(
                      key: const Key('notifications_settings'),
                      icon: Icons.settings_outlined,
                      label: s.notificationsSettings,
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationsPage(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!empty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        AnchorChip(
                          label: s.notificationsAll,
                          selected: _store.filter == NotificationFilter.all,
                          height: 32,
                          onTap: () => _store.setFilter(NotificationFilter.all),
                        ),
                        const SizedBox(width: 8),
                        AnchorChip(
                          label: s.notificationsReminderCount(
                            _store.countOf(NotificationFilter.reminders),
                          ),
                          selected:
                              _store.filter == NotificationFilter.reminders,
                          height: 32,
                          onTap: () =>
                              _store.setFilter(NotificationFilter.reminders),
                        ),
                        const SizedBox(width: 8),
                        AnchorChip(
                          label: s.notificationsMentions(
                            _store.countOf(NotificationFilter.mentions),
                          ),
                          selected:
                              _store.filter == NotificationFilter.mentions,
                          height: 32,
                          onTap: () =>
                              _store.setFilter(NotificationFilter.mentions),
                        ),
                        const SizedBox(width: 8),
                        AnchorChip(
                          label: s.notificationsAssigned,
                          selected:
                              _store.filter == NotificationFilter.assigned,
                          height: 32,
                          onTap: () =>
                              _store.setFilter(NotificationFilter.assigned),
                        ),
                        const SizedBox(width: 8),
                        AnchorChip(
                          label: s.notificationsProjects(
                            _store.countOf(NotificationFilter.projects),
                          ),
                          selected:
                              _store.filter == NotificationFilter.projects,
                          height: 32,
                          onTap: () =>
                              _store.setFilter(NotificationFilter.projects),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: empty
                    ? _EmptyState(
                        strings: s,
                        onSettings: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => const NotificationsPage(),
                          ),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.fromLTRB(20, 16, 20, bottom),
                        children: <Widget>[
                          if (today.isNotEmpty) ...<Widget>[
                            AnchorSectionLabel(s.notificationsToday),
                            const SizedBox(height: 8),
                            for (final AppNotification n in today)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _NotificationTile(
                                  notification: n,
                                  strings: s,
                                  onTap: () => _open(n),
                                ),
                              ),
                            const SizedBox(height: 6),
                          ],
                          if (earlier.isNotEmpty) ...<Widget>[
                            AnchorSectionLabel(s.notificationsEarlier),
                            const SizedBox(height: 8),
                            for (final AppNotification n in earlier)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _NotificationTile(
                                  notification: n,
                                  strings: s,
                                  onTap: () => _open(n),
                                ),
                              ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.strings,
    required this.onTap,
  });

  final AppNotification notification;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool unread = notification.unread;

    return Semantics(
      button: true,
      label: <String>[
        notification.displayTitle(strings),
        notification.displayBody(strings),
        if (unread) strings.notificationsToday,
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('notification_${notification.id}'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: unread ? c.bgSubtle : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _Avatar(kind: notification.kind),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      notification.displayTitle(strings),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMediumMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.displayBody(strings),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.captionRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.displayTime(strings),
                      style: AppTextStyles.numberXSmall.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  decoration: BoxDecoration(
                    color: c.accentRed,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 图标：提到/分配用头像（首字母圆），早间简报是黑底黄眼，其余白底描边图标。
class _Avatar extends StatelessWidget {
  const _Avatar({required this.kind});

  final NotificationKind kind;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    switch (kind) {
      case NotificationKind.brief:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: c.bgPrimary, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Icon(
            Icons.visibility_outlined,
            size: 20,
            color: c.textOnPrimary,
          ),
        );
      case NotificationKind.mention:
        return _InitialAvatar(letter: 'J', color: c.accentPurple);
      case NotificationKind.assignment:
        return _InitialAvatar(letter: 'M', color: c.accentOrange);
      case NotificationKind.reminder:
        return _IconTile(icon: Icons.alarm);
      case NotificationKind.habit:
        return _IconTile(icon: Icons.repeat);
      case NotificationKind.project:
        return _IconTile(icon: Icons.groups_outlined);
      case NotificationKind.streak:
        return _IconTile(icon: Icons.bolt_outlined);
      case NotificationKind.membership:
        return _IconTile(icon: Icons.workspace_premium_outlined);
      case NotificationKind.announcement:
        return _IconTile(icon: Icons.campaign_outlined);
      case NotificationKind.moderation:
        return _IconTile(icon: Icons.verified_user_outlined);
    }
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.letter, required this.color});

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: AppTextStyles.bodyMediumMedium.copyWith(color: color),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.borderDefault),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 20, color: c.textPrimary),
    );
  }
}

/// K04：三层灰卡 + 白卡骨架 + 黑底铃铛，全部用容器拼（无位图资源）。
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.strings, required this.onSettings});

  final AppStrings strings;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
      children: <Widget>[
        Center(
          child: SizedBox(
            width: 215,
            height: 168,
            child: Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                Positioned(
                  top: 24,
                  child: Container(
                    width: 155,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.borderDefault,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                Positioned(
                  top: 48,
                  child: Container(
                    width: 187,
                    height: 50,
                    decoration: BoxDecoration(
                      color: c.bgSubtle,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                Positioned(
                  top: 76,
                  child: Container(
                    width: 215,
                    height: 58,
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Row(
                      children: <Widget>[
                        const SizedBox(width: 16),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c.bgSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 110,
                              height: 8,
                              decoration: BoxDecoration(
                                color: c.borderDefault,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: 74,
                              height: 8,
                              decoration: BoxDecoration(
                                color: c.bgSubtle,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 112,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: c.bgPrimary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.notifications_off_outlined,
                      size: 24,
                      color: c.textOnPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          strings.notificationsEmptyTitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          strings.notificationsEmptyBody,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMediumRegular.copyWith(
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Semantics(
            button: true,
            label: strings.notificationsSettings,
            child: GestureDetector(
              key: const Key('notifications_settings_empty'),
              onTap: onSettings,
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: c.borderDefault),
                ),
                child: Text(
                  strings.notificationsSettings,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
