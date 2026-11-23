import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/plan_week_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/insights/weekly_insights_page.dart';
import 'package:anchor_app/features/profile/feedback_page.dart';
import 'package:anchor_app/features/profile/manage_plan_page.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/profile/pro_paywall_page.dart';
import 'package:anchor_app/features/profile/settings_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/sharing/shared_projects_page.dart';
import 'package:anchor_app/widgets/user_avatar.dart';

/// L01 Profile（node 2031:6551 / 2044:14274）。
///
/// 入口：B01 Today 左上角头像。设计稿没有 Tab Bar，是独立的全屏页；
/// 左上返回回 Today，右上齿轮进 L02 Settings。
///
/// 流程（8 张 L 稿里唯一自洽的一份，节点树没有 prototype reactions）：
///   B01 头像 → L01；L01 头像 → 个人信息
///   L01 齿轮 / Planning → L02 Settings → L03 / L04 / L05
///   L01 Pro 横幅「Try free」→ L06 Paywall（x 关闭回 L01）
///   L06 开始试用 → L07 Pro welcome → 回主页面（pop 到根）
///   试用中 L01 横幅改为「Manage」→ L08 Your plan；L08 Cancel trial → 回 L01
///
/// Planning 对应 L02 的 PLANNING 分组（副标题就是 Work hours, morning brief），
/// 所以跳 Settings 并在落地后滚到这一组。其余行在 L 分区没有对应画框，
/// 按业务挂到已有页面：Goals → E06 本周规划（本周前三）、Shared projects →
/// 只列多人项目的共享项目页（邀请加入即共享）、Help and feedback → 意见反馈。
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.onBack,
    this.inboxStore,
    this.calendarStore,
  });

  static const Key settingsGearKey = Key('profile_settings_gear');
  static const Key proBannerKey = Key('profile_pro_banner');
  static const Key planningRowKey = Key('profile_planning_row');
  static const Key avatarKey = Key('profile_avatar');

  final VoidCallback? onBack;

  /// 主页面持有的项目数据；共享项目入口复用同一份，项目页里的改动
  /// 回到 Inbox Tab 不会失真。不传时页面自己建一份。
  final InboxStore? inboxStore;

  /// 日历 Tab 的 store；Goals 打开的 E06 与日历共用同一周负载。
  final CalendarStore? calendarStore;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final InboxStore _inbox = widget.inboxStore ?? InboxStore();
  bool _statsRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_statsRequested) return;
    final FocusStore? focus = FocusStoreScope.maybeOf(context);
    if (focus == null) return;
    _statsRequested = true;
    // 每次打开个人页都刷新一次，避免刚完成任务后仍显示旧数字。
    scheduleMicrotask(focus.refresh);
    final MembershipStore? membership = MembershipStoreScope.maybeOf(context);
    if (membership != null) {
      scheduleMicrotask(membership.ensureLoaded);
    }
  }

  @override
  void dispose() {
    if (widget.inboxStore == null) _inbox.dispose();
    super.dispose();
  }

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => page));

  void _openSettings(BuildContext context, {bool focusPlanning = false}) =>
      _push(context, SettingsPage(focusPlanning: focusPlanning));

  void _openPro(BuildContext context) {
    final MembershipStore? membership = MembershipStoreScope.maybeOf(context);
    _push(
      context,
      (membership?.isPro ?? false)
          ? const ManagePlanPage()
          : const ProPaywallPage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final FocusStore? focus = FocusStoreScope.maybeOf(context);
    final String contact =
        auth.email ??
        (auth.phone == null ? s.accountNotBound : s.maskPhone(auth.phone!));

    return SettingsPageScaffold(
      onLeading: widget.onBack,
      trailing: Semantics(
        button: true,
        label: s.profileSettingsGear,
        child: GestureDetector(
          key: ProfilePage.settingsGearKey,
          onTap: () => _openSettings(context),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.bgSurface,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.settings_outlined,
              size: 20,
              color: c.textPrimary,
            ),
          ),
        ),
      ),
      children: <Widget>[
        _ProfileHeader(
          strings: s,
          colors: c,
          name: auth.displayName,
          contact: contact,
          avatarUrl: auth.user?.avatarUrl,
          avatarPending: auth.isPending('avatar'),
          namePending: auth.isPending('display_name'),
          onAvatar: () => _push(context, const PersonalInfoPage()),
        ),
        const SizedBox(height: 16),
        _ProfileStats(
          strings: s,
          colors: c,
          summary: focus?.summary,
          demo: focus == null,
        ),
        const SizedBox(height: 16),
        _ProBanner(
          strings: s,
          colors: c,
          subscribed: MembershipStoreScope.maybeOf(context)?.isPro ?? false,
          onTap: () => _openPro(context),
        ),
        const SizedBox(height: 16),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: ProfilePage.planningRowKey,
              icon: Icons.calendar_month_outlined,
              title: s.profilePlanning,
              subtitle: s.profilePlanningSub,
              height: 62,
              showChevron: true,
              onTap: () => _openSettings(context, focusPlanning: true),
            ),
            SettingsRow(
              icon: Icons.track_changes,
              title: s.profileGoals,
              subtitle: s.profileGoalsSub,
              height: 62,
              showChevron: true,
              onTap: () =>
                  _push(context, PlanWeekPage(store: widget.calendarStore)),
            ),
            SettingsRow(
              icon: Icons.bar_chart,
              title: s.profileInsights,
              showChevron: true,
              onTap: () {
                final bool isPro =
                    MembershipStoreScope.maybeOf(context)?.isPro ?? false;
                if (!isPro) {
                  _openPro(context);
                  return;
                }
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const WeeklyInsightsPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            // 数字与共享项目页同源（members > 1），删改项目后回来不会失真。
            AnimatedBuilder(
              animation: _inbox,
              builder: (BuildContext context, Widget? _) => SettingsRow(
                icon: Icons.group_outlined,
                title: s.profileSharedProjects,
                value: '${_inbox.sharedProjects.length}',
                showChevron: true,
                onTap: () => _push(context, SharedProjectsPage(store: _inbox)),
              ),
            ),
            SettingsRow(
              icon: Icons.help_outline,
              title: s.profileHelp,
              showChevron: true,
              onTap: () => _push(context, const FeedbackPage()),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.strings,
    required this.colors,
    required this.name,
    required this.contact,
    required this.avatarUrl,
    required this.avatarPending,
    required this.namePending,
    required this.onAvatar,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final String name;
  final String contact;
  final String? avatarUrl;
  final bool avatarPending;
  final bool namePending;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 156,
    child: Column(
      children: <Widget>[
        UserAvatar(
          key: ProfilePage.avatarKey,
          size: 88,
          avatarUrl: avatarUrl,
          semanticLabel: strings.personalInfo,
          pending: avatarPending,
          onTap: onAvatar,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingH3.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
            if (namePending || avatarPending) ...<Widget>[
              const SizedBox(width: 6),
              _ReviewChip(
                label: strings.moderationPending,
                color: colors.accentOrange,
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          contact,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmallRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

/// 名字旁的「审核中」小标签：提交后原值继续生效，靠它告诉用户别干等。
class _ReviewChip extends StatelessWidget {
  const _ReviewChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: AppTextStyles.captionRegular.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({
    required this.strings,
    required this.colors,
    required this.summary,
    required this.demo,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final FocusSummaryData? summary;
  final bool demo;

  String _tasksValue() {
    if (demo) return '1,204';
    if (summary == null) return '—';
    final String digits = '${summary!.tasksDone}';
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  String _focusValue() {
    if (demo) return '86h';
    if (summary == null) return '—';
    final int minutes = summary!.focusMinutesTotal;
    return minutes >= 60 ? '${minutes ~/ 60}h' : '${minutes}m';
  }

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      _StatCard(
        value: _tasksValue(),
        label: strings.profileTasksDone,
        colors: colors,
      ),
      const SizedBox(width: 7),
      _StatCard(
        value: demo ? '11' : (summary == null ? '—' : '${summary!.dayStreak}'),
        label: strings.profileDayStreak,
        colors: colors,
      ),
      const SizedBox(width: 7),
      _StatCard(
        value: _focusValue(),
        label: strings.profileFocus,
        colors: colors,
      ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.colors,
  });

  final String value;
  final String label;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Expanded(
    child: SettingsCard(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: AppTextStyles.numberMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.captionRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}

/// L01 的黑色 Pro 横幅：深色稿里 ink 大卡变 raised grey（surfaceInverse），
/// 黄色符号与白色文字两态都不变。
class _ProBanner extends StatelessWidget {
  const _ProBanner({
    required this.strings,
    required this.colors,
    required this.subscribed,
    required this.onTap,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final bool subscribed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color onCard = AppSemanticColors.light.textOnContrast;
    return Semantics(
      button: true,
      label:
          '${strings.proPlanName} ${subscribed ? strings.proManage : strings.proTryFree}',
      excludeSemantics: true,
      child: GestureDetector(
        key: ProfilePage.proBannerKey,
        onTap: onTap,
        child: Container(
          height: 70,
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
          decoration: BoxDecoration(
            color: AppSettingsColors.inkCardOf(context),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Row(
            children: <Widget>[
              const ProGlyph(size: 20, radius: 5),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      strings.proPlanName,
                      style: AppTextStyles.headingH5.copyWith(color: onCard),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.proBenefits,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: onCard,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppOverlay.white10,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                alignment: Alignment.center,
                child: Text(
                  subscribed ? strings.proManage : strings.proTryFree,
                  style: AppTextStyles.labelSmall.copyWith(color: onCard),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
