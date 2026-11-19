import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_version.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/features/profile/about_page.dart';
import 'package:anchor_app/features/profile/appearance_page.dart';
import 'package:anchor_app/features/profile/calendar_sync_page.dart';
import 'package:anchor_app/features/profile/legal_page.dart';
import 'package:anchor_app/features/profile/notifications_page.dart';
import 'package:anchor_app/features/profile/privacy_settings_page.dart';
import 'package:anchor_app/features/profile/security_center_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/setup/widgets/time_picker_sheet.dart';
import 'package:anchor_app/features/splash/splash_page.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// L02 Settings（node 2031:6642 / 2044:14345）。
///
/// 三个分组：GENERAL / PLANNING / APP。GENERAL 是单选值（选项抽屉）、
/// PLANNING 是时间值（复用 A09 的 TimePickerSheet），APP 两行分别进
/// L03 Appearance / L04 Notifications。
/// 所有值都读写 [AppSettings]，返回 L01 后横幅 / 数量不会失真。
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.focusPlanning = false});

  /// L01 的 Planning 行进来时直接滚到 PLANNING 分组：
  /// 那一行的副标题就是 Work hours, morning brief，落在这里才不像「点错页面」。
  final bool focusPlanning;

  static const Key appearanceRowKey = Key('settings_appearance_row');
  static const Key notificationsRowKey = Key('settings_notifications_row');
  static const Key calendarSyncRowKey = Key('settings_calendar_sync_row');
  static const Key languageRowKey = Key('settings_language_row');
  static const Key signOutKey = Key('settings_sign_out');
  static const Key securityCenterRowKey = Key('settings_security_center_row');
  static const Key privacySettingsRowKey = Key('settings_privacy_row');
  static const Key aboutRowKey = Key('settings_about_row');
  static const Key privacyPolicyRowKey = Key('settings_privacy_policy_row');
  static const Key termsRowKey = Key('settings_terms_row');

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage>
    with AppVersionState<SettingsPage> {
  Future<void> _pick(
    BuildContext context, {
    required String title,
    required List<String> optionKeys,
    required String selectedKey,
    required ValueChanged<String> onPicked,
  }) async {
    final String? picked = await SettingsOptionSheet.show(
      context,
      title: title,
      optionKeys: optionKeys,
      selectedKey: selectedKey,
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickTime(
    BuildContext context, {
    required String title,
    required TimeOfDay value,
    required ValueChanged<TimeOfDay> onPicked,
  }) async {
    final AppStrings s = AppStrings.of(context);
    final TimeOfDay? picked = await TimePickerSheet.show(
      context,
      title: title,
      value: value,
      strings: s,
    );
    if (picked != null) onPicked(picked);
  }

  /// 早报 / 晚间回顾时间同样存在服务端，后面调度器按它生成通知。
  Future<void> _pushBriefTime(
    BuildContext context, {
    required bool morning,
    required TimeOfDay value,
  }) async {
    final AuthRepository? auth = AuthScope.maybeOf(context);
    if (auth == null || auth.user == null || auth.profile == null) return;
    final String hhmm =
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
    try {
      await auth.setNotificationPreferences(
        morningBriefTime: morning ? hhmm : null,
        eveningReviewTime: morning ? null : hhmm,
      );
    } on ApiException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).networkErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// 工作时间是「开始 → 结束」两次滚轮；中途取消则不改原值。
  ///
  /// 档案存在服务端：引导里填的 9:00–18:00 会显示在这里，改完也写回同一份，
  /// 不再只落在本机 AppSettings。没有档案（预览 / 单页测试）时仍写本地。
  Future<void> _pickWorkHours(
    BuildContext context,
    AppSettings settings, {
    required TimeOfDay start,
    required TimeOfDay end,
  }) async {
    final AppStrings s = AppStrings.of(context);
    final AuthRepository? auth = AuthScope.maybeOf(context);
    final TimeOfDay? pickedStart = await TimePickerSheet.show(
      context,
      title: s.workHoursStartTitle,
      value: start,
      strings: s,
    );
    if (pickedStart == null || !context.mounted) return;
    final TimeOfDay? pickedEnd = await TimePickerSheet.show(
      context,
      title: s.workHoursEndTitle,
      value: end,
      strings: s,
    );
    if (pickedEnd == null || !context.mounted) return;

    final String startClock = formatApiTime(pickedStart);
    final String endClock = formatApiTime(pickedEnd);
    if (endClock.compareTo(startClock) <= 0) {
      _notice(context, s.settingWorkHoursInvalid);
      return;
    }

    if (auth?.profile == null) {
      settings.setWorkHours(pickedStart, pickedEnd);
      return;
    }
    try {
      await auth!.updateProfilePreferences(
        ProfilePreferencesUpdate(workStart: startClock, workEnd: endClock),
      );
    } on ApiException catch (error) {
      if (!context.mounted) return;
      _notice(context, error.detail ?? s.networkErrorTitle);
    }
  }

  Future<void> _pickTimeZone(
    BuildContext context,
    AppSettings settings,
    String selectedKey,
  ) async {
    final AppStrings s = AppStrings.of(context);
    final AuthRepository? auth = AuthScope.maybeOf(context);
    final String? picked = await SettingsOptionSheet.show(
      context,
      title: s.settingTimeZone,
      optionKeys: s.timeZoneKeys,
      selectedKey: selectedKey,
    );
    if (picked == null || !context.mounted) return;

    if (auth?.profile == null) {
      settings.setTimeZone(picked);
      return;
    }
    final String? iana = appTimeZoneIana[picked];
    if (iana == null) return;
    try {
      await auth!.updateProfilePreferences(
        ProfilePreferencesUpdate(timezone: iana),
      );
    } on ApiException catch (error) {
      if (!context.mounted) return;
      _notice(context, error.detail ?? s.networkErrorTitle);
    }
  }

  void _notice(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _open(BuildContext context, Widget page) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => page));

  /// 退出登录是破坏性动作，先走 M02 规格的二次确认；确认后清掉 token，
  /// 回到 A01 Splash —— 它会读到未登录状态并落到 Welcome。
  Future<void> _signOut(BuildContext context) async {
    final AppStrings s = AppStrings.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final bool confirmed = await AnchorDialog.show(
      context,
      title: s.signOutConfirmTitle,
      description: s.signOutConfirmDescription,
      primaryLabel: s.signOutConfirmPrimary,
      secondaryLabel: s.cancelLabel,
      icon: Icons.logout,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await auth.signOut();
    if (!context.mounted) return;
    await Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => SplashPage(auth: auth)),
      (Route<void> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AuthRepository? auth = AuthScope.maybeOf(context);
    final AppProfile? profile = auth?.profile;

    // 引导里填过就以后端档案为准；没有档案时才用本地默认值。
    final TimeOfDay workStart = _clockOf(
      profile?.workStart,
      settings.workStart,
    );
    final TimeOfDay workEnd = _clockOf(profile?.workEnd, settings.workEnd);
    final String workHours =
        '${s.timeShort(workStart)} - ${s.timeShort(workEnd)}';
    final TimeOfDay morningBrief = _clockOf(
      profile?.morningBriefTime,
      settings.morningBriefTime,
    );
    final TimeOfDay eveningReview = _clockOf(
      profile?.eveningReviewTime,
      settings.eveningReviewTime,
    );
    final String timeZoneKey = profile == null
        ? settings.timeZone
        : timeZoneKeyForIana(profile.timezone) ?? profile.timezone;

    return SettingsPageScaffold(
      title: s.settingsTitle,
      children: <Widget>[
        SettingsSection(
          label: s.settingsGeneral,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.calendar_today_outlined,
              title: s.settingStartOfWeek,
              value: s.optionLabel(settings.startOfWeek),
              showChevron: true,
              onTap: () => _pick(
                context,
                title: s.settingStartOfWeek,
                optionKeys: s.weekDayKeys,
                selectedKey: settings.startOfWeek,
                onPicked: settings.setStartOfWeek,
              ),
            ),
            SettingsRow(
              icon: Icons.inbox_outlined,
              title: s.settingNewTasksGoTo,
              value: s.optionLabel(settings.newTaskDestination),
              showChevron: true,
              onTap: () => _pick(
                context,
                title: s.settingNewTasksGoTo,
                optionKeys: s.taskDestinationKeys,
                selectedKey: settings.newTaskDestination,
                onPicked: settings.setNewTaskDestination,
              ),
            ),
            SettingsRow(
              icon: Icons.public,
              title: s.settingTimeZone,
              value: s.optionLabel(timeZoneKey),
              showChevron: true,
              onTap: () => _pickTimeZone(context, settings, timeZoneKey),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _ScrollToSection(
          focus: widget.focusPlanning,
          child: SettingsSection(
            label: s.settingsPlanning,
            rows: <Widget>[
              SettingsRow(
                icon: Icons.wb_sunny_outlined,
                title: s.settingMorningBrief,
                value: s.time(morningBrief),
                showChevron: true,
                onTap: () => _pickTime(
                  context,
                  title: s.settingMorningBrief,
                  value: morningBrief,
                  onPicked: (TimeOfDay picked) {
                    settings.setMorningBriefTime(picked);
                    _pushBriefTime(context, morning: true, value: picked);
                  },
                ),
              ),
              SettingsRow(
                icon: Icons.bedtime_outlined,
                title: s.settingEveningReview,
                value: s.time(eveningReview),
                showChevron: true,
                onTap: () => _pickTime(
                  context,
                  title: s.settingEveningReview,
                  value: eveningReview,
                  onPicked: (TimeOfDay picked) {
                    settings.setEveningReviewTime(picked);
                    _pushBriefTime(context, morning: false, value: picked);
                  },
                ),
              ),
              SettingsRow(
                icon: Icons.work_outline,
                title: s.settingWorkHours,
                value: workHours,
                showChevron: true,
                onTap: () => _pickWorkHours(
                  context,
                  settings,
                  start: workStart,
                  end: workEnd,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.settingsApp,
          rows: <Widget>[
            // 语言放在 APP 分组最前：切换后整页文案会立刻变，和 iOS 把
            // 语言放在 App 自己的设置里一致。
            SettingsRow(
              key: SettingsPage.languageRowKey,
              icon: Icons.translate,
              title: s.settingLanguage,
              value: s.optionLabel(settings.language.labelKey),
              showChevron: true,
              onTap: () async {
                final String? picked = await SettingsLanguageSheet.show(
                  context,
                  selectedKey: settings.language.name,
                );
                if (picked == null || !context.mounted) return;
                settings.setLanguage(
                  AppLanguage.values.firstWhere(
                    (AppLanguage value) => value.name == picked,
                    orElse: () => AppLanguage.system,
                  ),
                );
              },
            ),
            SettingsRow(
              key: SettingsPage.appearanceRowKey,
              icon: Icons.palette_outlined,
              title: s.settingAppearance,
              value: s.themeValueLabel(settings.theme.labelKey),
              showChevron: true,
              onTap: () => _open(context, const AppearancePage()),
            ),
            SettingsRow(
              key: SettingsPage.notificationsRowKey,
              icon: Icons.notifications_none,
              title: s.settingNotifications,
              showChevron: true,
              onTap: () => _open(context, const NotificationsPage()),
            ),
            SettingsRow(
              key: SettingsPage.calendarSyncRowKey,
              icon: Icons.calendar_month_outlined,
              title: s.settingCalendarSync,
              subtitle: s.settingCalendarSyncSub,
              height: 62,
              showChevron: true,
              onTap: () => _open(context, const CalendarSyncPage()),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.settingsAccount,
          rows: <Widget>[
            SettingsRow(
              key: SettingsPage.securityCenterRowKey,
              icon: Icons.shield_outlined,
              title: s.securityCenter,
              subtitle: s.securityCenterSub,
              height: 62,
              showChevron: true,
              onTap: () => _open(context, const SecurityCenterPage()),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SettingsSection(
          label: s.settingsAbout,
          rows: <Widget>[
            SettingsRow(
              key: SettingsPage.privacySettingsRowKey,
              icon: Icons.privacy_tip_outlined,
              title: s.privacySettings,
              showChevron: true,
              onTap: () => _open(context, const PrivacySettingsPage()),
            ),
            SettingsRow(
              key: SettingsPage.aboutRowKey,
              icon: Icons.info_outline,
              title: s.aboutAnchor,
              value: appVersion,
              showChevron: true,
              onTap: () => _open(context, const AboutPage()),
            ),
            SettingsRow(
              key: SettingsPage.privacyPolicyRowKey,
              icon: Icons.description_outlined,
              title: s.privacyPolicyLabel,
              showChevron: true,
              onTap: () => _open(context, const LegalPage.privacy()),
            ),
            SettingsRow(
              key: SettingsPage.termsRowKey,
              icon: Icons.article_outlined,
              title: s.termsLabel,
              showChevron: true,
              onTap: () => _open(context, const LegalPage.terms()),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Semantics(
          button: true,
          label: s.signOutLabel,
          excludeSemantics: true,
          child: GestureDetector(
            key: SettingsPage.signOutKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => _signOut(context),
            child: SizedBox(
              height: 44,
              child: Center(
                child: Text(
                  s.signOutLabel,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: AppSemanticColors.of(context).textDanger,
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

/// 第一帧后把目标分组滚到视口顶部；只在从 L01 的 Planning 行进来时启用。
class _ScrollToSection extends StatefulWidget {
  const _ScrollToSection({required this.focus, required this.child});

  final bool focus;
  final Widget child;

  @override
  State<_ScrollToSection> createState() => _ScrollToSectionState();
}

class _ScrollToSectionState extends State<_ScrollToSection> {
  @override
  void initState() {
    super.initState();
    if (!widget.focus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 档案里的 `09:30` → TimeOfDay；没有或格式不对时用本地默认值。
TimeOfDay _clockOf(String? value, TimeOfDay fallback) =>
    parseClockTime(value) ?? fallback;
