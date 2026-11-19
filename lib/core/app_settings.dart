import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// L02 时区列表的规范 key，顺序即抽屉里的顺序。
///
/// 值是「标准时间偏移 / 夏令时偏移」（小时）。设计稿只画了三条示例值，
/// 但设置项要能用：这里覆盖北美、欧洲、南亚、东亚、澳洲几个大区，
/// 首次打开时按设备当前偏移挑一条（见 [AppSettings.systemTimeZoneKey]）。
/// key 一律英文规范名，显示名由 AppStrings.optionLabel 翻译。
const Map<String, List<double>> appTimeZoneOffsets = <String, List<double>>{
  'Pacific Time': <double>[-8, -7],
  'Mountain Time': <double>[-7, -6],
  'Central Time': <double>[-6, -5],
  'Eastern Time': <double>[-5, -4],
  'GMT': <double>[0, 1],
  'Central European Time': <double>[1, 2],
  'India Standard Time': <double>[5.5],
  'China Standard Time': <double>[8],
  'Japan Standard Time': <double>[9],
  'Australian Eastern Time': <double>[10, 11],
};

/// 设置页展示用的时区 key → 后端档案里的 IANA 时区。
///
/// 引导提交的是 IANA 名字（`Asia/Shanghai`），L02 的抽屉用的是设计稿的
/// 展示名；两边通过这张表对齐，设置页改时区才会真正写回档案。
const Map<String, String> appTimeZoneIana = <String, String>{
  'Pacific Time': 'America/Los_Angeles',
  'Mountain Time': 'America/Denver',
  'Central Time': 'America/Chicago',
  'Eastern Time': 'America/New_York',
  'GMT': 'Europe/London',
  'Central European Time': 'Europe/Berlin',
  'India Standard Time': 'Asia/Kolkata',
  'China Standard Time': 'Asia/Shanghai',
  'Japan Standard Time': 'Asia/Tokyo',
  'Australian Eastern Time': 'Australia/Sydney',
};

/// IANA → 展示 key；档案里存了表外的时区时返回 null，调用方直接显示原名。
String? timeZoneKeyForIana(String iana) {
  for (final MapEntry<String, String> entry in appTimeZoneIana.entries) {
    if (entry.value == iana) return entry.key;
  }
  return null;
}

/// H01 的一条最近对话：用户问过的问题、是否走富回复、发起时间。
class AssistantRecentEntry {
  const AssistantRecentEntry({
    required this.question,
    required this.at,
    this.rich = false,
  });

  final String question;
  final bool rich;
  final DateTime at;

  Map<String, Object?> toJson() => <String, Object?>{
    'q': question,
    'rich': rich,
    'at': at.toIso8601String(),
  };

  static AssistantRecentEntry? fromJson(Object? raw) {
    if (raw is! String) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final Object? question = decoded['q'];
      final Object? at = decoded['at'];
      if (question is! String || question.trim().isEmpty || at is! String) {
        return null;
      }
      final DateTime? time = DateTime.tryParse(at);
      if (time == null) return null;
      return AssistantRecentEntry(
        question: question,
        at: time,
        rich: decoded['rich'] == true,
      );
    } on FormatException {
      return null;
    }
  }
}

/// L · Profile, Settings & Pro 的共享设置状态。
///
/// 设计稿 L02/L03/L04 里的每一颗开关、每一个「当前值」都要跨页面一致：
/// L03 切主题要让整个 MaterialApp 立刻换亮度；L03 关掉「显示已完成任务」
/// 要让 B01 Today 真的少显示几张卡；L01 的 Pro 横幅要随试用状态在
/// Try free / Manage plan 之间切换。
/// 这些状态因此统一放在 [AppSettings]，不散落在各页 State 里。
///
/// 没有引入新的状态管理框架：[AppSettings] 是 ChangeNotifier，通过
/// [AppSettingsScope]（InheritedNotifier）向下提供，MaterialApp 用
/// ListenableBuilder 监听 themeMode。测试可以不挂 Scope —— [fallback] 保证
/// 单页 widget test 仍能运行，需要隔离状态时自行注入一个新的 AppSettings。
class AppSettings extends ChangeNotifier {
  AppSettings({this.prefs}) {
    _load();
  }

  /// 单页测试 / 没有注入 Scope 时的兜底实例（不落盘）。
  static final AppSettings fallback = AppSettings();

  static const String _prefix = 'anchor.settings.';

  /// 本地持久化；不传（单页测试 / fallback）时只改内存，不落盘。
  final SharedPreferences? prefs;

  // ── 主题与显示 ────────────────────────────────────────────────────────────
  AppThemePreference _theme = AppThemePreference.system;
  bool _showCompletedTasks = true;
  int _appIconIndex = 1; // L03 中间那枚黄色 Anchor 图标为默认选中
  int _iconStyleIndex = 0; // Highlighter

  // ── L02 常规设置 ──────────────────────────────────────────────────────────
  //
  // 时区默认值不再是设计稿里的 Pacific Time，而是取设备当前时区：首次打开
  // 就应该是用户自己的时区，Pacific Time 只是稿上的示例数据。没有单独落盘
  // 过时区时每次启动都按系统重新算；用户手动选过一次之后才以存的值为准。
  String _startOfWeek = 'Monday';
  String _newTaskDestination = 'Inbox';
  String _timeZone = systemTimeZoneKey();
  TimeOfDay _morningBriefTime = const TimeOfDay(hour: 7, minute: 45);
  TimeOfDay _eveningReviewTime = const TimeOfDay(hour: 18, minute: 30);
  TimeOfDay _workStart = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _workEnd = const TimeOfDay(hour: 18, minute: 0);

  /// L02 的语言偏好：auto 跟随系统，其余强制指定。
  AppLanguage _language = AppLanguage.system;

  // ── L04 通知开关（稿上默认值） ─────────────────────────────────────────────
  bool _taskReminders = true;
  bool _morningBrief = true;
  bool _eveningReview = false;
  bool _mentions = true;
  bool _assignedToMe = true;
  bool _comments = false;
  bool _quietHours = false;

  /// 后台自启动提醒的明示同意：默认关闭。
  /// 用户开启后才允许 App 退出后由闹钟拉起通知/提醒页。
  bool _backgroundReminderConsent = false;

  // ── 隐私设置（本地保存） ──────────────────────────────────────────────────
  bool _personalizedContent = true;
  bool _usageAnalytics = true;
  bool _locationReminders = false;

  // ── 设备日历同步（本地保存） ──────────────────────────────────────────────
  bool _calendarSync = false;
  DateTime? _calendarLastSync;

  // ── 提醒音（本地保存） ────────────────────────────────────────────────────
  //
  // 空串 = 系统默认通知音，'silent' = 静音，其余是系统铃声选择器返回的 URI。
  String _reminderSoundUri = '';

  /// 自启动 / 省电策略这两项系统无法回读状态：用户从引导里打开过一次
  /// 系统页面就算处理过，不再在首页反复提示。
  bool _autostartGuideOpened = false;
  bool _miuiGuideOpened = false;

  /// OPPO / vivo 的「后台弹出界面」同样读不到状态，只记录用户是否打开过。
  bool _backgroundPopupGuideOpened = false;

  /// 首次启动是否已就隐私政策 / 用户协议取得用户同意。
  /// 应用商店上架要求首次进入时显著告知并提供查阅入口，未同意不进入主界面。
  bool _legalConsentAccepted = false;

  // ── 搜索历史（K01 Recent，最近 5 条，最新在前） ───────────────────────────
  List<String> _recentSearches = const <String>[];

  // ── 助手最近对话（H01 Recent，最近 6 条，最新在前） ───────────────────────
  List<AssistantRecentEntry> _assistantRecents = const <AssistantRecentEntry>[];

  // ── getters ───────────────────────────────────────────────────────────────
  AppThemePreference get theme => _theme;
  ThemeMode get themeMode => switch (_theme) {
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
    AppThemePreference.system => ThemeMode.system,
  };
  bool get showCompletedTasks => _showCompletedTasks;
  int get appIconIndex => _appIconIndex;
  int get iconStyleIndex => _iconStyleIndex;

  String get startOfWeek => _startOfWeek;
  String get newTaskDestination => _newTaskDestination;
  String get timeZone => _timeZone;
  AppLanguage get language => _language;

  /// null = 跟随系统（MaterialApp.locale 传 null）。
  Locale? get locale => _language.locale;
  TimeOfDay get morningBriefTime => _morningBriefTime;
  TimeOfDay get eveningReviewTime => _eveningReviewTime;
  TimeOfDay get workStart => _workStart;
  TimeOfDay get workEnd => _workEnd;

  bool get taskReminders => _taskReminders;
  bool get morningBrief => _morningBrief;
  bool get eveningReview => _eveningReview;
  bool get mentions => _mentions;
  bool get assignedToMe => _assignedToMe;
  bool get comments => _comments;
  bool get quietHours => _quietHours;
  bool get backgroundReminderConsent => _backgroundReminderConsent;

  bool get personalizedContent => _personalizedContent;
  bool get usageAnalytics => _usageAnalytics;
  bool get locationReminders => _locationReminders;
  bool get calendarSync => _calendarSync;
  DateTime? get calendarLastSync => _calendarLastSync;
  String get reminderSoundUri => _reminderSoundUri;
  bool get autostartGuideOpened => _autostartGuideOpened;
  bool get miuiGuideOpened => _miuiGuideOpened;
  bool get backgroundPopupGuideOpened => _backgroundPopupGuideOpened;
  bool get legalConsentAccepted => _legalConsentAccepted;

  List<String> get recentSearches => List<String>.unmodifiable(_recentSearches);
  List<AssistantRecentEntry> get assistantRecents =>
      List<AssistantRecentEntry>.unmodifiable(_assistantRecents);

  // ── setters ───────────────────────────────────────────────────────────────
  void _update(void Function() mutate) {
    mutate();
    notifyListeners();
    _persist();
  }

  void setTheme(AppThemePreference value) => _update(() => _theme = value);
  void setShowCompletedTasks(bool value) =>
      _update(() => _showCompletedTasks = value);
  void setAppIcon(int index) => _update(() => _appIconIndex = index);
  void setIconStyle(int index) => _update(() => _iconStyleIndex = index);

  void setStartOfWeek(String value) => _update(() => _startOfWeek = value);
  void setNewTaskDestination(String value) =>
      _update(() => _newTaskDestination = value);
  void setTimeZone(String value) => _update(() => _timeZone = value);
  void setLanguage(AppLanguage value) => _update(() => _language = value);
  void setMorningBriefTime(TimeOfDay value) =>
      _update(() => _morningBriefTime = value);
  void setEveningReviewTime(TimeOfDay value) =>
      _update(() => _eveningReviewTime = value);
  void setWorkHours(TimeOfDay start, TimeOfDay end) => _update(() {
    _workStart = start;
    _workEnd = end;
  });

  void setTaskReminders(bool value) => _update(() => _taskReminders = value);
  void setMorningBrief(bool value) => _update(() => _morningBrief = value);
  void setEveningReview(bool value) => _update(() => _eveningReview = value);
  void setMentions(bool value) => _update(() => _mentions = value);
  void setAssignedToMe(bool value) => _update(() => _assignedToMe = value);
  void setComments(bool value) => _update(() => _comments = value);
  void setQuietHours(bool value) => _update(() => _quietHours = value);
  void setBackgroundReminderConsent(bool value) =>
      _update(() => _backgroundReminderConsent = value);

  void setPersonalizedContent(bool value) =>
      _update(() => _personalizedContent = value);
  void setUsageAnalytics(bool value) => _update(() => _usageAnalytics = value);
  void setLocationReminders(bool value) =>
      _update(() => _locationReminders = value);

  void setCalendarSync(bool value) => _update(() => _calendarSync = value);
  void setCalendarLastSync(DateTime? value) =>
      _update(() => _calendarLastSync = value);
  void setReminderSound(String uri) => _update(() => _reminderSoundUri = uri);
  void markAutostartGuideOpened() =>
      _update(() => _autostartGuideOpened = true);

  void markMiuiGuideOpened() => _update(() => _miuiGuideOpened = true);

  void markBackgroundPopupGuideOpened() =>
      _update(() => _backgroundPopupGuideOpened = true);

  void acceptLegalConsent() => _update(() => _legalConsentAccepted = true);

  /// 登录页勾选框可随时取消；取消后下次登录会再次要求勾选。
  void setLegalConsent(bool value) =>
      _update(() => _legalConsentAccepted = value);

  /// 记录一次搜索；相同的旧词会被提到最前，只保留最近 5 条。
  void addRecentSearch(String text) {
    final String value = text.trim();
    if (value.isEmpty) return;
    final List<String> next = <String>[
      value,
      for (final String item in _recentSearches)
        if (item.toLowerCase() != value.toLowerCase()) item,
    ].take(5).toList(growable: false);
    _update(() => _recentSearches = next);
  }

  void clearRecentSearches() {
    if (_recentSearches.isEmpty) return;
    _update(() => _recentSearches = const <String>[]);
  }

  /// 记录一次助手对话；同一问题只保留最新一条，最多 6 条。
  void recordAssistantRecent(String question, {bool rich = false}) {
    final String value = question.trim();
    if (value.isEmpty) return;
    final List<AssistantRecentEntry> next = <AssistantRecentEntry>[
      AssistantRecentEntry(question: value, rich: rich, at: DateTime.now()),
      for (final AssistantRecentEntry entry in _assistantRecents)
        if (entry.question != value) entry,
    ].take(6).toList(growable: false);
    _update(() => _assistantRecents = next);
  }

  // ── 本地持久化 ────────────────────────────────────────────────────────────
  void _load() {
    final SharedPreferences? p = prefs;
    if (p == null) return;
    final String themeName =
        p.getString('${_prefix}theme') ?? AppThemePreference.system.name;
    _theme = AppThemePreference.values.firstWhere(
      (AppThemePreference value) => value.name == themeName,
      orElse: () => AppThemePreference.system,
    );
    _showCompletedTasks = p.getBool('${_prefix}show_completed') ?? true;
    _appIconIndex = p.getInt('${_prefix}app_icon') ?? 1;
    _iconStyleIndex = p.getInt('${_prefix}icon_style') ?? 0;

    _startOfWeek = p.getString('${_prefix}start_of_week') ?? 'Monday';
    _newTaskDestination =
        p.getString('${_prefix}new_task_destination') ?? 'Inbox';
    // 没存过就保持构造时的系统时区（首次打开自动跟随设备）。
    _timeZone = p.getString('${_prefix}time_zone') ?? systemTimeZoneKey();
    final String languageName =
        p.getString('${_prefix}language') ?? AppLanguage.system.name;
    _language = AppLanguage.values.firstWhere(
      (AppLanguage value) => value.name == languageName,
      orElse: () => AppLanguage.system,
    );
    _morningBriefTime = _minutesToTime(
      p.getInt('${_prefix}morning_brief_time') ?? 7 * 60 + 45,
    );
    _eveningReviewTime = _minutesToTime(
      p.getInt('${_prefix}evening_review_time') ?? 18 * 60 + 30,
    );
    _workStart = _minutesToTime(p.getInt('${_prefix}work_start') ?? 9 * 60);
    _workEnd = _minutesToTime(p.getInt('${_prefix}work_end') ?? 18 * 60);

    _taskReminders = p.getBool('${_prefix}task_reminders') ?? true;
    _morningBrief = p.getBool('${_prefix}morning_brief') ?? true;
    _eveningReview = p.getBool('${_prefix}evening_review') ?? false;
    _mentions = p.getBool('${_prefix}mentions') ?? true;
    _assignedToMe = p.getBool('${_prefix}assigned_to_me') ?? true;
    _comments = p.getBool('${_prefix}comments') ?? false;
    _quietHours = p.getBool('${_prefix}quiet_hours') ?? false;
    _backgroundReminderConsent =
        p.getBool('${_prefix}background_reminder_consent') ?? false;

    _personalizedContent = p.getBool('${_prefix}personalized_content') ?? true;
    _usageAnalytics = p.getBool('${_prefix}usage_analytics') ?? true;
    _locationReminders = p.getBool('${_prefix}location_reminders') ?? false;
    _calendarSync = p.getBool('${_prefix}calendar_sync') ?? false;
    final String? lastSync = p.getString('${_prefix}calendar_last_sync');
    _calendarLastSync = lastSync == null ? null : DateTime.tryParse(lastSync);
    _reminderSoundUri = p.getString('${_prefix}reminder_sound_uri') ?? '';
    _autostartGuideOpened =
        p.getBool('${_prefix}autostart_guide_opened') ?? false;
    _miuiGuideOpened = p.getBool('${_prefix}miui_guide_opened') ?? false;
    _backgroundPopupGuideOpened =
        p.getBool('${_prefix}background_popup_guide_opened') ?? false;
    _legalConsentAccepted =
        p.getBool('${_prefix}legal_consent_accepted') ?? false;

    _recentSearches =
        p.getStringList('${_prefix}recent_searches') ?? const <String>[];

    final List<AssistantRecentEntry> recents = <AssistantRecentEntry>[];
    for (final String raw
        in p.getStringList('${_prefix}assistant_recents') ?? const <String>[]) {
      final AssistantRecentEntry? entry = AssistantRecentEntry.fromJson(raw);
      if (entry != null) recents.add(entry);
    }
    _assistantRecents = List<AssistantRecentEntry>.unmodifiable(recents);
  }

  /// 写盘串行化：每次 `_update` 都会排一次写入，如果并发跑（拨开关、切主题
  /// 往往连着点），两个闭包会交错 await，后执行的反而用旧快照覆盖新值。
  /// 把新任务接在上一次之后，保证「最后一次改动」是最后落盘的。
  Future<void> _writeQueue = Future<void>.value();

  void _persist() {
    final SharedPreferences? p = prefs;
    if (p == null) return;
    _writeQueue = _writeQueue.then((_) => _writeAll(p));
  }

  Future<void> _writeAll(SharedPreferences p) async {
    await p.setString('${_prefix}theme', _theme.name);
    await p.setBool('${_prefix}show_completed', _showCompletedTasks);
    await p.setInt('${_prefix}app_icon', _appIconIndex);
    await p.setInt('${_prefix}icon_style', _iconStyleIndex);
    await p.setString('${_prefix}start_of_week', _startOfWeek);
    await p.setString('${_prefix}new_task_destination', _newTaskDestination);
    await p.setString('${_prefix}time_zone', _timeZone);
    await p.setString('${_prefix}language', _language.name);
    await p.setInt(
      '${_prefix}morning_brief_time',
      _timeToMinutes(_morningBriefTime),
    );
    await p.setInt(
      '${_prefix}evening_review_time',
      _timeToMinutes(_eveningReviewTime),
    );
    await p.setInt('${_prefix}work_start', _timeToMinutes(_workStart));
    await p.setInt('${_prefix}work_end', _timeToMinutes(_workEnd));
    await p.setBool('${_prefix}task_reminders', _taskReminders);
    await p.setBool('${_prefix}morning_brief', _morningBrief);
    await p.setBool('${_prefix}evening_review', _eveningReview);
    await p.setBool('${_prefix}mentions', _mentions);
    await p.setBool('${_prefix}assigned_to_me', _assignedToMe);
    await p.setBool('${_prefix}comments', _comments);
    await p.setBool('${_prefix}quiet_hours', _quietHours);
    await p.setBool(
      '${_prefix}background_reminder_consent',
      _backgroundReminderConsent,
    );
    await p.setBool('${_prefix}personalized_content', _personalizedContent);
    await p.setBool('${_prefix}usage_analytics', _usageAnalytics);
    await p.setBool('${_prefix}location_reminders', _locationReminders);
    await p.setBool('${_prefix}calendar_sync', _calendarSync);
    final DateTime? lastSync = _calendarLastSync;
    if (lastSync == null) {
      await p.remove('${_prefix}calendar_last_sync');
    } else {
      await p.setString(
        '${_prefix}calendar_last_sync',
        lastSync.toIso8601String(),
      );
    }
    await p.setString('${_prefix}reminder_sound_uri', _reminderSoundUri);
    await p.setBool('${_prefix}autostart_guide_opened', _autostartGuideOpened);
    await p.setBool('${_prefix}miui_guide_opened', _miuiGuideOpened);
    await p.setBool(
      '${_prefix}background_popup_guide_opened',
      _backgroundPopupGuideOpened,
    );
    await p.setBool('${_prefix}legal_consent_accepted', _legalConsentAccepted);
    await p.setStringList('${_prefix}recent_searches', _recentSearches);
    await p.setStringList('${_prefix}assistant_recents', <String>[
      for (final AssistantRecentEntry entry in _assistantRecents)
        jsonEncode(entry.toJson()),
    ]);
  }

  static TimeOfDay _minutesToTime(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  static int _timeToMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  /// 设备当前时区 → L02 时区列表里的规范 key。
  ///
  /// Dart 拿不到 IANA 名字，只有偏移量；直接用「现在的偏移」会被夏令时带偏
  /// （波特兰夏天 -7 会被认成山地时间）。所以先按 1 月 / 7 月的偏移取小值
  /// 反推标准时间偏移 —— 夏令时永远是 +1 小时，两季取小就是标准时间 ——
  /// 再用它命中表里的第一列。命中不了的（比如 +3 的东非）退到夏令时列，
  /// 仍没有就取偏移最近的一条，至少不会显示成太平洋时间。
  ///
  /// [offsetHours] 只给测试用（传标准时间偏移），正常调用走系统。
  static String systemTimeZoneKey({double? offsetHours}) {
    final double hours = offsetHours ?? _standardOffsetHours();
    for (final MapEntry<String, List<double>> entry
        in appTimeZoneOffsets.entries) {
      if (entry.value.first == hours) return entry.key;
    }
    for (final MapEntry<String, List<double>> entry
        in appTimeZoneOffsets.entries) {
      if (entry.value.contains(hours)) return entry.key;
    }
    String nearest = appTimeZoneOffsets.keys.first;
    double best = double.infinity;
    for (final MapEntry<String, List<double>> entry
        in appTimeZoneOffsets.entries) {
      for (final double offset in entry.value) {
        final double distance = (offset - hours).abs();
        if (distance < best) {
          best = distance;
          nearest = entry.key;
        }
      }
    }
    return nearest;
  }

  /// 当前设备的标准时间偏移（小时，不含夏令时）。
  static double _standardOffsetHours() {
    final int year = DateTime.now().year;
    final int january = DateTime(year, 1, 15, 12).timeZoneOffset.inMinutes;
    final int july = DateTime(year, 7, 15, 12).timeZoneOffset.inMinutes;
    final int standard = january < july ? january : july;
    return standard / Duration.minutesPerHour;
  }
}

/// L02 语言抽屉的三项。auto 跟随系统（默认），其余强制指定。
enum AppLanguage { system, en, zh }

extension AppLanguageX on AppLanguage {
  /// null 表示不指定 locale，交给 MaterialApp 按系统语言解析。
  Locale? get locale => switch (this) {
    AppLanguage.system => null,
    AppLanguage.en => const Locale('en'),
    AppLanguage.zh => const Locale('zh'),
  };

  /// 文案表的 key：「自动」跟界面语言翻译，具体语言用它自己的写法。
  String get labelKey => switch (this) {
    AppLanguage.system => 'Auto',
    AppLanguage.en => 'English',
    AppLanguage.zh => '简体中文',
  };
}

/// L03 的 Light / Dark / Auto 三档。Auto = 跟随系统，是设计稿默认选中态。
enum AppThemePreference { light, dark, system }

extension AppThemePreferenceX on AppThemePreference {
  /// 存进文案表的规范 key（L02 的 Appearance 当前值用）。
  String get labelKey => switch (this) {
    AppThemePreference.light => 'Light',
    AppThemePreference.dark => 'Dark',
    AppThemePreference.system => 'System',
  };
}

/// 让设置页与 MaterialApp 拿到同一份 [AppSettings]。
///
/// 挂在 MaterialApp 之外：Navigator 推出的路由都是它的后代，
/// 所以 L01→L08 任意一层都能 `AppSettingsScope.of(context)`。
class AppSettingsScope extends InheritedNotifier<AppSettings> {
  const AppSettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) =>
      maybeOf(context) ?? AppSettings.fallback;

  static AppSettings? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppSettingsScope>()?.notifier;
}
