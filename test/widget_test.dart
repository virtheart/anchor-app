import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/alipay_auth.dart';
import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_version.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/collaboration_api.dart';
import 'package:anchor_app/core/douyin_auth.dart';
import 'package:anchor_app/core/email_validator.dart';
import 'package:anchor_app/core/feedback_api.dart';
import 'package:anchor_app/core/insights_api.dart';
import 'package:anchor_app/core/insights_store.dart';
import 'package:anchor_app/core/login_identifier.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/core/membership_api.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/core/wechat_auth.dart';
import 'package:anchor_app/core/xiaomi_auth.dart';
import 'package:anchor_app/features/assistant/assistant_breakdown_page.dart';
import 'package:anchor_app/features/assistant/assistant_brain_dump_page.dart';
import 'package:anchor_app/features/assistant/assistant_chat_page.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/assistant_home_page.dart';
import 'package:anchor_app/features/assistant/assistant_plan_flow_page.dart';
import 'package:anchor_app/features/assistant/assistant_rebalance_page.dart';
import 'package:anchor_app/features/auth/bind_account_page.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/reset_password_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/auth/widgets/forgot_password_sheet.dart';
import 'package:anchor_app/features/auth/widgets/verify_step.dart';
import 'package:anchor_app/features/calendar/calendar_page.dart';
import 'package:anchor_app/features/calendar/plan_week_page.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/capture/priority_labels_sheet.dart';
import 'package:anchor_app/features/capture/repeat_sheet.dart';
import 'package:anchor_app/features/capture/schedule_sheet.dart';
import 'package:anchor_app/features/capture/task_activity_page.dart';
import 'package:anchor_app/features/capture/task_detail_bridge.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/capture/task_subtasks_page.dart';
import 'package:anchor_app/features/capture/time_reminder_sheet.dart';
import 'package:anchor_app/features/capture/voice/sherpa_voice_session.dart';
import 'package:anchor_app/features/capture/voice/voice_session.dart';
import 'package:anchor_app/features/capture/voice_capture_sheet.dart';
import 'package:anchor_app/features/capture/widgets/capture_card.dart';
import 'package:anchor_app/features/capture/widgets/capture_input.dart';
import 'package:anchor_app/features/capture/widgets/capture_sheet.dart';
import 'package:anchor_app/features/capture/widgets/task_subtasks_card.dart';
import 'package:anchor_app/features/capture/widgets/voice_waveform.dart';
import 'package:anchor_app/features/home/home_destinations.dart';
import 'package:anchor_app/features/habits/habits_page.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/inbox/inbox_page.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/insights/completed_log_page.dart';
import 'package:anchor_app/features/insights/trends_page.dart';
import 'package:anchor_app/features/insights/weekly_insights_page.dart';
import 'package:anchor_app/features/login/login_page.dart';
import 'package:anchor_app/features/profile/about_page.dart';
import 'package:anchor_app/features/profile/appearance_page.dart';
import 'package:anchor_app/features/profile/change_password_page.dart';
import 'package:anchor_app/features/profile/delete_account_page.dart';
import 'package:anchor_app/features/profile/feedback_page.dart';
import 'package:anchor_app/features/profile/legal_page.dart';
import 'package:anchor_app/features/profile/manage_plan_page.dart';
import 'package:anchor_app/features/profile/notifications_page.dart';
import 'package:anchor_app/features/profile/personal_info_page.dart';
import 'package:anchor_app/features/profile/privacy_settings_page.dart';
import 'package:anchor_app/features/profile/pro_paywall_page.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/profile/linked_accounts_page.dart';
import 'package:anchor_app/features/profile/security_center_page.dart';
import 'package:anchor_app/features/profile/security_contact_page.dart';
import 'package:anchor_app/features/profile/security_phone_page.dart';
import 'package:anchor_app/features/profile/security_sessions_page.dart';
import 'package:anchor_app/features/profile/settings_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/features/search/notifications_page.dart';
import 'package:anchor_app/features/setup/setup_page.dart';
import 'package:anchor_app/features/setup/widgets/setup_button.dart';
import 'package:anchor_app/features/setup/widgets/time_picker_sheet.dart';
import 'package:anchor_app/features/sharing/assign_task_sheet.dart';
import 'package:anchor_app/features/sharing/invite_page.dart';
import 'package:anchor_app/features/sharing/members_page.dart';
import 'package:anchor_app/features/sharing/shared_projects_page.dart';
import 'package:anchor_app/features/splash/splash_page.dart';
import 'package:anchor_app/features/splash/widgets/splash_logo.dart';
import 'package:anchor_app/features/today/all_done_page.dart';
import 'package:anchor_app/features/today/evening_review_page.dart';
import 'package:anchor_app/features/today/morning_brief_page.dart';
import 'package:anchor_app/features/today/overdue_reschedule_sheet.dart';
import 'package:anchor_app/features/today/today_data.dart';
import 'package:anchor_app/features/today/today_page.dart';
import 'package:anchor_app/features/today/today_scenarios.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon.dart';
import 'package:anchor_app/features/today/widgets/swipeable_task_card.dart';
import 'package:anchor_app/features/today/widgets/task_card.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/features/today/widgets/today_empty_state.dart';
import 'package:anchor_app/features/today/widgets/today_section_header.dart';
import 'package:anchor_app/features/today/widgets/today_title_row.dart';
import 'package:anchor_app/features/welcome/privacy_consent_sheet.dart';
import 'package:anchor_app/features/welcome/welcome_page.dart';
import 'package:anchor_app/features/welcome/widgets/login_button.dart';
import 'package:anchor_app/features/welcome/widgets/welcome_background.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/page_placeholder.dart';
import 'package:anchor_app/widgets/setup_ribbon.dart';

/// 与真实 MaterialApp 一致的语言配置，测试里用 locale 指定当前语言。
Widget _app(
  Locale locale,
  Widget home, {
  bool disableAnimations = false,
  // 默认不指定 theme，保留原有 51 项浅色用例的运行环境；只有深色用例
  // 才挂 AppTheme.dark，让 Theme.of(context).brightness 变成 dark。
  Brightness brightness = Brightness.light,
  // L 分区用例传入一份独立的 AppSettings：挂 AppSettingsScope + ListenableBuilder，
  // 这样 L03 切主题时 MaterialApp 会像真机一样重建。不传时环境完全不变。
  AppSettings? settings,
  // 需要退出登录 / 注销账号的用例传入 auth：和 app.dart 一样挂在 MaterialApp 之上，
  // 这样 push 出来的新路由也能读到 AuthScope。
  AuthRepository? auth,
  InsightsStore? insights,
  MembershipStore? membership,
}) {
  // MaterialApp 必须每次在 builder 里重建，themeMode 才会跟着 settings 刷新；
  // 捕获一个已经建好的实例是无效的（与 app.dart 的写法保持一致）。
  // locale 同理：settings.locale 不为空说明用户在 L02 里指定了语言，
  // 此时要盖过测试传入的 locale，和真机行为一致。
  Widget buildApp() => MaterialApp(
    locale: settings?.locale ?? locale,
    supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: disableAnimations
        ? (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          )
        : null,
    theme: settings != null
        ? (brightness == Brightness.dark ? AppTheme.dark : AppTheme.light)
        : (brightness == Brightness.dark ? AppTheme.dark : null),
    darkTheme: settings != null ? AppTheme.dark : null,
    themeMode: brightness == Brightness.dark
        ? ThemeMode.dark
        : (settings != null ? settings.themeMode : ThemeMode.light),
    home: home,
  );
  Widget withInsights(Widget child) =>
      insights == null ? child : InsightsScope(store: insights, child: child);
  Widget withMembership(Widget child) => membership == null
      ? child
      : MembershipStoreScope(store: membership, child: child);
  if (settings == null) {
    return withMembership(
      withInsights(
        auth == null ? buildApp() : AuthScope(auth: auth, child: buildApp()),
      ),
    );
  }
  final Widget scoped = AppSettingsScope(
    settings: settings,
    child: ListenableBuilder(
      listenable: settings,
      builder: (BuildContext context, Widget? child) => buildApp(),
    ),
  );
  return withMembership(
    withInsights(auth == null ? scoped : AuthScope(auth: auth, child: scoped)),
  );
}

/// 按设计稿 402 × 874 渲染：x / y 缩放是 1:1，可以直接比对设计稿坐标。
/// 传 [size] 可以模拟别的屏幕比例（真机是 384 × 853）。
Future<void> _pumpDesign(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('en'),
  Size size = const Size(402, 874),
  bool disableAnimations = false,
  Brightness brightness = Brightness.light,
  AppSettings? settings,
  AuthRepository? auth,
  InsightsStore? insights,
  MembershipStore? membership,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(
      locale,
      // 设计稿里的弹层在运行时由 BottomSheet 提供 Material；测试直接挂载
      // 弹层内容时补一层透明 Material，供 TextField 等组件查找祖先。
      Material(type: MaterialType.transparency, child: home),
      disableAnimations: disableAnimations,
      brightness: brightness,
      settings: settings,
      auth: auth,
      insights: insights,
      membership: membership,
    ),
  );
  await tester.pumpAndSettle();
}

/// 支付宝未关联时服务端下发的一次性票据（长度与真实 43 字符一致即可）。
const String _ticket = 'ticket-0123456789abcdefghijklmnopqrstuv';

/// 共享白药丸的当前位置，用来量动画中间态。
Rect _pillRect(WidgetTester tester) =>
    tester.getRect(find.byKey(AnchorTabBar.pillKey));

/// widget test 里第一次 pump 只是让 Ticker 记下起始时间（进度仍为 0），
/// 之后每帧才真正推进；要量中间态必须先起跳再走几帧。
Future<void> _advance(WidgetTester tester, int frames) async {
  await tester.pump();
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<AuthRepository> _auth({
  _FakeAuthApi? api,
  _FakeAccountApi? accountApi,
  Map<String, Object> initial = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initial);
  return AuthRepository(
    await SharedPreferences.getInstance(),
    api: api ?? _FakeAuthApi(),
    accountApi: accountApi ?? _FakeAccountApi(),
  );
}

/// 测试用认证后端：验证码固定 999999，密码接受任意非空值。
class _FakeAuthApi implements AuthApi {
  _FakeAuthApi({this.onboardingCompleted = true, this.hasPassword = true});

  bool onboardingCompleted;
  bool hasPassword;
  String expectedCode = '999999';
  int logoutCalls = 0;
  String? lastResetCode;
  ResetChannel? lastResetChannel;
  String? lastDisplayName;
  AppProfile? profile;
  final List<Map<String, Object?>> notificationUpdates =
      <Map<String, Object?>>[];

  AppUser user = AppUser(
    id: 'user-1',
    email: 'riley.carter@gmail.com',
    phone: '13800138000',
    displayName: 'Riley Carter',
    createdAt: DateTime.utc(2026, 3, 8),
  );

  MeData get meData => MeData(
    user: user,
    hasPassword: hasPassword,
    profile: profile,
    onboardingCompleted: onboardingCompleted,
  );

  AuthTokens get _tokens => AuthTokens(
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
    user: user,
  );

  @override
  Future<CodeDelivery> sendLoginCode({
    required String identifier,
    required LoginChannel channel,
  }) async => CodeDelivery(
    channel: channel.wire,
    target: channel.normalize(identifier),
    retryAfter: 60,
  );

  @override
  Future<AuthTokens> verifyLoginCode({
    required String identifier,
    required LoginChannel channel,
    required String code,
  }) async {
    if (code != expectedCode) {
      throw const ApiException(statusCode: 400, detail: 'Invalid code');
    }
    return _tokens;
  }

  @override
  Future<AuthTokens> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    if (password.isEmpty) {
      throw const ApiException(statusCode: 401, detail: 'Invalid credentials');
    }
    return _tokens;
  }

  @override
  Future<AuthTokens> refresh(String refreshToken) async => _tokens;

  @override
  Future<MeData> me(String accessToken) async => meData;

  @override
  Future<MeData> submitOnboarding(
    String accessToken,
    OnboardingPayload payload,
  ) async {
    onboardingCompleted = true;
    user = AppUser(
      id: user.id,
      email: user.email,
      phone: user.phone,
      displayName: payload.nickname,
      createdAt: user.createdAt,
    );
    return meData;
  }

  @override
  Future<MeData> updateNotificationSettings(
    String accessToken, {
    bool? taskRemindersEnabled,
    bool? habitRemindersEnabled,
    bool? projectActivityEnabled,
    bool? mentionsEnabled,
    bool? commentsEnabled,
    bool? assignedToMeEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool? morningBriefEnabled,
    String? morningBriefTime,
    bool? eveningReviewEnabled,
    String? eveningReviewTime,
  }) async {
    notificationUpdates.add(<String, Object?>{
      'task_reminders_enabled': ?taskRemindersEnabled,
      'habit_reminders_enabled': ?habitRemindersEnabled,
      'project_activity_enabled': ?projectActivityEnabled,
      'mentions_enabled': ?mentionsEnabled,
      'comments_enabled': ?commentsEnabled,
      'assigned_to_me_enabled': ?assignedToMeEnabled,
      'quiet_hours_enabled': ?quietHoursEnabled,
      'quiet_hours_start': ?quietHoursStart,
      'quiet_hours_end': ?quietHoursEnd,
      'morning_brief_enabled': ?morningBriefEnabled,
      'morning_brief_time': ?morningBriefTime,
      'evening_review_enabled': ?eveningReviewEnabled,
      'evening_review_time': ?eveningReviewTime,
    });
    profile = profile?.copyWith(
      taskRemindersEnabled: taskRemindersEnabled,
      habitRemindersEnabled: habitRemindersEnabled,
      projectActivityEnabled: projectActivityEnabled,
      mentionsEnabled: mentionsEnabled,
      commentsEnabled: commentsEnabled,
      assignedToMeEnabled: assignedToMeEnabled,
      quietHoursEnabled: quietHoursEnabled,
      quietHoursStart: quietHoursStart,
      quietHoursEnd: quietHoursEnd,
      morningBriefEnabled: morningBriefEnabled,
      morningBriefTime: morningBriefTime,
      eveningReviewEnabled: eveningReviewEnabled,
      eveningReviewTime: eveningReviewTime,
    );
    return meData;
  }

  @override
  Future<MeData> updateProfile(
    String accessToken,
    ProfilePreferencesUpdate update,
  ) async {
    final String? name = update.displayName;
    if (name != null && name.isNotEmpty) {
      lastDisplayName = name;
      user = AppUser(
        id: user.id,
        email: user.email,
        phone: user.phone,
        displayName: name,
        avatarUrl: user.avatarUrl,
        createdAt: user.createdAt,
      );
    }
    return meData;
  }

  @override
  Future<MeData> uploadAvatar(
    String accessToken,
    Uint8List bytes, {
    required String filename,
  }) async => meData;

  @override
  Future<CodeDelivery> sendResetCode({
    required String identifier,
    required ResetChannel channel,
  }) async {
    lastResetCode = identifier;
    lastResetChannel = channel;
    return CodeDelivery(
      channel: channel.wire,
      target: channel == ResetChannel.email ? user.email! : user.phone!,
      retryAfter: 60,
    );
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    required ResetChannel channel,
    required String code,
    required String newPassword,
  }) async {
    if (code != expectedCode) {
      throw const ApiException(statusCode: 400, detail: 'Invalid code');
    }
    hasPassword = true;
  }

  @override
  Future<void> updatePassword({
    required String accessToken,
    required String newPassword,
    String? currentPassword,
  }) async {
    if (hasPassword && (currentPassword == null || currentPassword.isEmpty)) {
      throw const ApiException(
        statusCode: 400,
        detail: 'Current password required',
      );
    }
    hasPassword = true;
  }

  @override
  Future<OAuthProviderAvailability> oauthProviders() async =>
      const OAuthProviderAvailability(
        xiaomi: false,
        alipay: true,
        douyin: true,
        wechat: false,
      );

  int xiaomiLoginCalls = 0;
  String? lastXiaomiAuthCode;
  ApiException? xiaomiError;

  @override
  Future<AuthTokens> loginWithXiaomi({required String authCode}) async {
    xiaomiLoginCalls++;
    lastXiaomiAuthCode = authCode;
    final ApiException? error = xiaomiError;
    if (error != null) throw error;
    return _tokens;
  }

  @override
  Future<String> alipayAuthInfo() async => 'apiname=com.alipay.account.auth';

  /// 非空时第三方登录返回未关联票据，等用户选择绑定 / 注册。
  String? alipayTicket;
  String? douyinTicket;
  int registerCalls = 0;
  int douyinRegisterCalls = 0;
  int bindCalls = 0;
  int douyinBindCalls = 0;
  String? lastTicket;
  String? lastBindTarget;

  @override
  Future<OAuthLoginResult> loginWithAlipay({required String authCode}) async {
    final String? ticket = alipayTicket;
    if (ticket != null) return OAuthLoginResult(ticket: ticket);
    return OAuthLoginResult(tokens: _tokens);
  }

  @override
  Future<AuthTokens> registerWithAlipay({required String ticket}) async {
    registerCalls++;
    lastTicket = ticket;
    return _tokens;
  }

  @override
  Future<AuthTokens> bindAlipay({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    bindCalls++;
    lastTicket = ticket;
    lastBindTarget = target;
    if (code != expectedCode) {
      throw const ApiException(statusCode: 400, detail: 'Invalid code');
    }
    return _tokens;
  }

  @override
  Future<String> douyinClientKey() async => 'test-douyin-client-key';

  @override
  Future<OAuthLoginResult> loginWithDouyin({required String authCode}) async {
    final String? ticket = douyinTicket;
    if (ticket != null) return OAuthLoginResult(ticket: ticket);
    return OAuthLoginResult(tokens: _tokens);
  }

  @override
  Future<AuthTokens> registerWithDouyin({required String ticket}) async {
    douyinRegisterCalls++;
    lastTicket = ticket;
    return _tokens;
  }

  @override
  Future<AuthTokens> bindDouyin({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    douyinBindCalls++;
    lastTicket = ticket;
    lastBindTarget = target;
    if (code != expectedCode) {
      throw const ApiException(statusCode: 400, detail: 'Invalid code');
    }
    return _tokens;
  }

  String? wechatTicket;
  int wechatRegisterCalls = 0;
  int wechatBindCalls = 0;

  @override
  Future<WechatClientConfig> wechatClientConfig() async =>
      const WechatClientConfig(
        appId: 'wx-test-app-id',
        universalLink: 'https://hostbox.virtheart.com/app/',
      );

  @override
  Future<OAuthLoginResult> loginWithWechat({required String authCode}) async {
    final String? ticket = wechatTicket;
    if (ticket != null) return OAuthLoginResult(ticket: ticket);
    return OAuthLoginResult(tokens: _tokens);
  }

  @override
  Future<AuthTokens> registerWithWechat({required String ticket}) async {
    wechatRegisterCalls++;
    lastTicket = ticket;
    return _tokens;
  }

  @override
  Future<AuthTokens> bindWithWechat({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    wechatBindCalls++;
    lastTicket = ticket;
    lastBindTarget = target;
    if (code != expectedCode) {
      throw const ApiException(statusCode: 400, detail: 'Invalid code');
    }
    return _tokens;
  }

  @override
  Future<void> logout(String accessToken) async => logoutCalls++;
}

class _FakeAlipay implements AlipayAuthorizer {
  @override
  Future<String> authorize(String authInfo) async {
    throw const AlipayAuthException(AlipayAuthFailure.notInstalled);
  }
}

class _FakeAlipayOk implements AlipayAuthorizer {
  @override
  Future<String> authorize(String authInfo) async => 'auth-code-123456';
}

class _FakeDouyinOk implements DouyinAuthorizer {
  @override
  Future<String> authorize(String clientKey) async => 'douyin-auth-code-123456';
}

class _FakeDouyinCancelled implements DouyinAuthorizer {
  @override
  Future<String> authorize(String clientKey) async {
    throw const DouyinAuthException(DouyinAuthFailure.cancelled);
  }
}

class _FakeWechatOk implements WechatAuthorizer {
  @override
  Future<String> authorize({
    required String appId,
    String? universalLink,
  }) async => 'wechat-auth-code-123456';
}

class _FakeWechatCancelled implements WechatAuthorizer {
  @override
  Future<String> authorize({
    required String appId,
    String? universalLink,
  }) async {
    throw const WechatAuthException(WechatAuthFailure.cancelled);
  }
}

class _FakeWechatNotInstalled implements WechatAuthorizer {
  @override
  Future<String> authorize({
    required String appId,
    String? universalLink,
  }) async {
    throw const WechatAuthException(WechatAuthFailure.notInstalled);
  }
}

class _FakeXiaomi implements XiaomiAuthorizer {
  _FakeXiaomi({this.failure});

  final XiaomiAuthFailure? failure;
  int calls = 0;

  @override
  Future<String> authorize() async {
    calls++;
    final XiaomiAuthFailure? error = failure;
    if (error != null) throw XiaomiAuthException(error, 'test detail');
    return 'xiaomi-auth-code-123456';
  }
}

/// 测试用账号 API：会话列表可控，换绑验证码固定 999999。
class _FakeAccountApi implements AccountApi {
  _FakeAccountApi({List<AccountSession>? sessions})
    : sessionsList =
          sessions ??
          <AccountSession>[
            AccountSession(
              id: 's-current',
              deviceName: 'iPhone 15',
              createdAt: DateTime.utc(2026, 11, 1),
              lastSeenAt: DateTime.utc(2026, 11, 17, 8, 30),
              current: true,
            ),
            AccountSession(
              id: 's-old',
              deviceName: 'Pixel 9',
              createdAt: DateTime.utc(2026, 10, 2),
              lastSeenAt: DateTime.utc(2026, 11, 15, 21),
              current: false,
            ),
          ];

  final List<AccountSession> sessionsList;
  String? contactTarget;
  String? contactCode;
  String? deletedWithPassword;
  String? deletedWithCode;
  ContactChannel? deletedWithChannel;
  bool deleted = false;

  /// 互联登录：抖音默认不可用，用来验证「暂未开放」的置灰态。
  final List<LinkedAccount> linked = <LinkedAccount>[];
  String? boundProvider;
  String? boundCode;
  String? unboundProvider;
  String? blockedProvider;

  static const List<LinkedProvider> linkedProviders = <LinkedProvider>[
    LinkedProvider(provider: 'wechat', label: 'WeChat', available: true),
    LinkedProvider(provider: 'alipay', label: 'Alipay', available: true),
    LinkedProvider(provider: 'douyin', label: 'Douyin', available: false),
  ];

  LinkedAccountState _linkedState() => LinkedAccountState(
    items: List<LinkedAccount>.of(linked),
    providers: linkedProviders,
  );

  @override
  Future<LinkedAccountState> linkedAccounts(String accessToken) async =>
      _linkedState();

  @override
  Future<LinkedAccountState> bindLinkedAccount(
    String accessToken, {
    required String provider,
    required String authCode,
  }) async {
    if (blockedProvider == provider) {
      throw const ApiException(statusCode: 409, detail: '该账号已绑定其他 HostBox 账号');
    }
    boundProvider = provider;
    boundCode = authCode;
    linked.add(
      LinkedAccount(
        provider: provider,
        label: linkedProviders
            .firstWhere((LinkedProvider item) => item.provider == provider)
            .label,
        nickname: 'Riley',
        boundAt: DateTime.utc(2026, 11, 19),
      ),
    );
    return _linkedState();
  }

  @override
  Future<LinkedAccountState> unbindLinkedAccount(
    String accessToken,
    String provider,
  ) async {
    unboundProvider = provider;
    linked.removeWhere((LinkedAccount item) => item.provider == provider);
    return _linkedState();
  }

  @override
  Future<List<AccountSession>> sessions(String accessToken) async =>
      List<AccountSession>.of(sessionsList);

  @override
  Future<void> revokeSession(String accessToken, String sessionId) async {
    sessionsList.removeWhere((AccountSession item) => item.id == sessionId);
  }

  @override
  Future<void> revokeOtherSessions(String accessToken) async {
    sessionsList.removeWhere((AccountSession item) => !item.current);
  }

  @override
  Future<CodeDelivery> sendContactCode(
    String accessToken, {
    required ContactChannel channel,
    required String target,
  }) async {
    contactTarget = target;
    return CodeDelivery(channel: channel.wire, target: target, retryAfter: 60);
  }

  @override
  Future<MeData> updateContact(
    String accessToken, {
    required ContactChannel channel,
    required String target,
    required String code,
  }) async {
    contactCode = code;
    if (code != '999999') {
      throw const ApiException(statusCode: 400, detail: 'Invalid code');
    }
    return MeData(
      user: AppUser(
        id: 'user-1',
        email: channel == ContactChannel.email ? target : null,
        phone: channel == ContactChannel.phone ? target : null,
        displayName: 'Riley Carter',
        createdAt: DateTime.utc(2026, 3, 8),
      ),
      hasPassword: false,
      profile: null,
      onboardingCompleted: true,
    );
  }

  @override
  Future<void> deleteAccount(
    String accessToken, {
    String? password,
    ContactChannel? channel,
    String? code,
  }) async {
    deletedWithPassword = password;
    deletedWithCode = code;
    deletedWithChannel = channel;
    deleted = true;
  }

  @override
  Future<AccountExport> exportData(String accessToken) async => AccountExport(
    filename: 'anchor-export.json',
    bytes: '{"tasks":[]}'.codeUnits,
  );
}

Future<void> _signIn(AuthRepository auth) => auth.loginWithPassword(
  identifier: 'riley.carter@gmail.com',
  password: 'secret1',
);

Future<AuthRepository> _signedInAuth() async {
  final AuthRepository auth = await _auth();
  await _signIn(auth);
  return auth;
}

/// 内测分组（cohort = beta）用户：AI 入口只对这类账号开放。
Future<AuthRepository> _betaAuth() async {
  final _FakeAuthApi api = _FakeAuthApi();
  api.user = AppUser(
    id: 'user-1',
    email: 'riley.carter@gmail.com',
    phone: '13800138000',
    displayName: 'Riley Carter',
    createdAt: DateTime.utc(2026, 3, 8),
    cohort: 'beta',
  );
  final AuthRepository auth = await _auth(api: api);
  await _signIn(auth);
  return auth;
}

class _FakeCollaborationApi implements CollaborationApi {
  _FakeCollaborationApi({
    List<TaskCommentData>? comments,
    List<TaskActivityData>? activity,
    List<TaskAttachmentData>? attachments,
  }) : comments = <TaskCommentData>[...?comments],
       activity = <TaskActivityData>[...?activity],
       attachments = <TaskAttachmentData>[...?attachments];

  final List<TaskCommentData> comments;
  final List<TaskActivityData> activity;
  final List<TaskAttachmentData> attachments;
  int _sequence = 0;

  @override
  Future<List<TaskCommentData>> listComments(String taskId) async =>
      List<TaskCommentData>.unmodifiable(comments);

  @override
  Future<TaskCommentData> addComment(String taskId, String body) async {
    final TaskCommentData comment = TaskCommentData(
      id: 'comment-${_sequence++}',
      taskId: taskId,
      body: body,
      author: const CommentAuthorData(
        id: 'user-1',
        displayName: 'Riley Carter',
      ),
      createdAt: DateTime(2026, 3, 2, 10, 30),
    );
    comments.add(comment);
    return comment;
  }

  @override
  Future<void> deleteComment(String taskId, String commentId) async {
    comments.removeWhere((TaskCommentData item) => item.id == commentId);
  }

  @override
  Future<List<TaskActivityData>> listActivity(String taskId) async =>
      List<TaskActivityData>.unmodifiable(activity);

  @override
  Future<List<TaskAttachmentData>> listAttachments(String taskId) async =>
      List<TaskAttachmentData>.unmodifiable(attachments);

  @override
  Future<TaskAttachmentData> uploadAttachment({
    required String taskId,
    required String name,
    required Uint8List bytes,
  }) async {
    final TaskAttachmentData item = TaskAttachmentData(
      id: 'attachment-${_sequence++}',
      taskId: taskId,
      name: name,
      contentType: 'application/octet-stream',
      sizeBytes: bytes.length,
      downloadPath: '/app/attachments/mock',
      createdAt: DateTime(2026, 3, 2, 10, 30),
    );
    attachments.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteAttachment(String attachmentId) async {
    attachments.removeWhere(
      (TaskAttachmentData item) => item.id == attachmentId,
    );
  }

  @override
  Future<Uint8List> downloadAttachment(TaskAttachmentData attachment) async =>
      Uint8List.fromList(<int>[1, 2, 3]);
}

class _FakeAssistantApi implements AssistantApi {
  _FakeAssistantApi({AssistantPlanData? plan}) : plan = plan ?? _samplePlan();

  static final DateTime planDay = DateTime(2026, 11, 18);

  static AssistantPlanData _samplePlan() => AssistantPlanData(
    date: planDay,
    summary:
        '今天有 2 个待办，按优先级排进 09:00-18:00。'
        '先专注高优先级任务，再用碎片时间处理其余事项。',
    source: 'heuristic',
    blocks: const <AssistantPlanBlockData>[
      AssistantPlanBlockData(
        start: '09:30',
        durationMinutes: 90,
        kind: 'focus',
        title: 'Deep work: Q4 launch brief',
        taskId: 'task-1',
      ),
      AssistantPlanBlockData(
        start: '12:00',
        durationMinutes: 60,
        kind: 'break',
        title: '午休',
      ),
      AssistantPlanBlockData(
        start: '13:30',
        durationMinutes: 45,
        kind: 'task',
        title: 'Review homepage copy',
        taskId: 'task-2',
      ),
    ],
  );

  final AssistantPlanData plan;
  int calls = 0;

  @override
  Future<AssistantQuotaData> fetchQuota() async => const AssistantQuotaData(
    plan: 'free',
    lifetime: false,
    freeDailyPoints: 5,
    freePointsUsed: 0,
    freePointsRemaining: 5,
    aiCredits: 0,
  );

  @override
  Future<AssistantPlanData> planFor(DateTime day) async {
    calls += 1;
    return plan;
  }

  @override
  Future<AssistantChatData> chat(List<AssistantChatMessage> messages) async =>
      const AssistantChatData(
        reply: '收到。',
        actions: <AssistantActionData>[],
        source: 'heuristic',
      );

  @override
  Future<AssistantBreakdownData> breakdown({
    String? taskId,
    String? title,
    String? description,
  }) async => const AssistantBreakdownData(
    summary: '拆成 2 步。',
    steps: <AssistantStepData>[
      AssistantStepData(title: '收集材料', minutes: 20),
      AssistantStepData(title: '完成初稿', minutes: 40),
    ],
    source: 'heuristic',
  );

  @override
  Future<AssistantBrainDumpData> brainDump(String text) async =>
      const AssistantBrainDumpData(
        tasks: <AssistantDumpTaskData>[
          AssistantDumpTaskData(title: '回复客户邮件', priority: 2),
        ],
        source: 'heuristic',
      );

  @override
  Future<AssistantRebalanceData> rebalance() async =>
      const AssistantRebalanceData(
        summary: '把任务挪出高峰日。',
        moves: <AssistantMoveData>[],
        source: 'heuristic',
      );
}

class _FakeFeedbackApi implements FeedbackApi {
  final List<FeedbackData> items = <FeedbackData>[];
  String? lastCategory;
  String? lastContent;
  String? lastContact;

  @override
  Future<FeedbackData> submit({
    required String category,
    required String content,
    String? contact,
    String? page,
    String? appVersion,
    String? platform,
  }) async {
    lastCategory = category;
    lastContent = content;
    lastContact = contact;
    final FeedbackData created = FeedbackData(
      id: 'fb-${items.length + 1}',
      category: category,
      content: content,
      status: 'open',
      createdAt: DateTime(2026, 11, 17, 14, 30),
    );
    items.insert(0, created);
    return created;
  }

  @override
  Future<List<FeedbackData>> listMine() async => List<FeedbackData>.of(items);
}

class _FakeMembershipApi implements MembershipApi {
  _FakeMembershipApi({DateTime? expiresAt})
    : data = MembershipData(
        plan: expiresAt == null ? 'free' : 'pro',
        planName: expiresAt == null ? 'HostBox Free' : 'HostBox Pro',
        active: expiresAt != null,
        expiresAt: expiresAt,
        assistantDailyLimit: expiresAt == null ? 60 : 200,
        assistantUsedToday: 3,
        freeDailyPoints: 5,
        freePointsUsed: 3,
        freePointsRemaining: 2,
        aiCredits: expiresAt == null ? 0 : 100,
      );

  MembershipData data;

  @override
  Future<MembershipData> fetch() async => data;

  @override
  Future<MembershipRedeemResult> redeem(String code) async {
    final String normalized = code.toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    if (normalized != 'ANCHOR2026') {
      throw const ApiException(statusCode: 404, detail: '兑换码不存在');
    }
    final DateTime now = DateTime.now();
    final DateTime expiry = (data.isPro ? data.expiresAt! : now).add(
      const Duration(days: 30),
    );
    data = MembershipData(
      plan: 'pro',
      planName: 'HostBox Pro',
      active: true,
      expiresAt: expiry,
      assistantDailyLimit: 200,
      assistantUsedToday: data.assistantUsedToday,
      redemptions: <MembershipRedemptionData>[
        MembershipRedemptionData(
          id: 'redemption-1',
          code: 'ANCHOR2026',
          plan: 'pro',
          durationDays: 30,
          expiresAt: expiry,
          source: 'redeem',
          createdAt: now,
        ),
        ...data.redemptions,
      ],
    );
    return MembershipRedeemResult(membership: data, message: '兑换成功，Pro 会员已到账');
  }
}

Future<MembershipStore> _membershipStore({DateTime? expiresAt}) async {
  final MembershipStore store = MembershipStore(
    api: _FakeMembershipApi(expiresAt: expiresAt),
  );
  store.bindUser('user-1');
  await store.refresh();
  return store;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 记录卡 / Ask 打开后会在后台预热模型，测试里关掉，别真去读 160MB 资源。
  setUp(() {
    SherpaAsrModel.warmupEnabled = false;
  });

  // 回归：写盘曾经是 fire-and-forget，连点开关时多个写闭包
  // 会交错 await，后执行的旧快照覆盖新值。
  test('快速连续改设置时，最后落盘的是最后一次改动', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettings settings = AppSettings(prefs: prefs);

    for (int i = 0; i < 12; i++) {
      settings.setShowCompletedTasks(i.isEven);
      settings.setTheme(
        i.isEven ? AppThemePreference.dark : AppThemePreference.light,
      );
    }
    settings.setShowCompletedTasks(false);
    settings.setTheme(AppThemePreference.system);

    // 排空写盘队列（每次 set 都追加一次串行写入）。
    for (int i = 0; i < 60; i++) {
      await Future<void>.delayed(Duration.zero);
    }

    expect(prefs.getBool('anchor.settings.show_completed'), isFalse);
    expect(prefs.getString('anchor.settings.theme'), 'system');
  });

  test('会员剩余天数按自然日向上取整，整 7 天不能显示成 8 天', () {
    MembershipData withExpiry(Duration left) => MembershipData(
      plan: 'pro',
      planName: 'HostBox Pro',
      active: true,
      expiresAt: DateTime.now().add(left),
      assistantDailyLimit: 200,
      assistantUsedToday: 0,
    );

    expect(withExpiry(const Duration(days: 7)).daysLeft, 7);
    expect(withExpiry(const Duration(days: 6, hours: 23)).daysLeft, 7);
    expect(withExpiry(const Duration(hours: 1)).daysLeft, 1);
  });

  test('语义色严格来自 Figma 设计稿', () {
    expect(AppSemanticColors.dark.bgCanvas, const Color(0xFF15161B));
    expect(AppSemanticColors.light.bgCanvas, const Color(0xFFF7F7F8));
    expect(AppSemanticColors.dark.textPrimary, const Color(0xFFFFFFFF));
    expect(AppSemanticColors.light.bgPrimary, const Color(0xFF15161B));
    expect(AppSemanticColors.dark.highlightMarker, const Color(0xFFEDCB4C));
    expect(AppSemanticColors.light.accentPurple, const Color(0xFF8366D6));
  });

  test('Welcome 背景渐变与专属色来自设计稿', () {
    expect(AppWelcomeGradient.top, const Color(0xFFFAFAFB));
    expect(AppWelcomeGradient.middle, const Color(0xFFEDEDF0));
    expect(AppWelcomeGradient.bottom, const Color(0xFFD2D3D8));
    expect(AppWelcomeGradient.stops, <double>[0.0, 0.5, 1.0]);
    expect(AppWelcomeGradient.bottomGlow, const Color(0x8CB9BAC1));
  });

  test('字体统一为 MiSans，排版 / 圆角 / 间距阶梯来自设计稿', () {
    expect(AppFonts.family, 'MiSans');
    expect(AppTextStyles.displayLarge.fontFamily, AppFonts.family);
    expect(AppTextStyles.numberHero.fontFamily, AppFonts.family);
    expect(AppTextStyles.displayLarge.fontSize, 48);
    expect(AppTextStyles.displayLarge.fontWeight, FontWeight.w600);
    expect(AppRadius.full, 999);
    expect(AppSpacing.screenMargin, 20);
    expect(AppSplashMetrics.symbolWidth, 104);
  });

  test('只支持中英文，其他语言兜底到英文', () {
    expect(AppStrings(const Locale('zh')).headlines.first, '随手记下一切。');
    expect(AppStrings(const Locale('zh', 'CN')).headlines.first, '随手记下一切。');
    expect(AppStrings(const Locale('en')).headlines.first, 'Capture anything.');
    expect(AppStrings(const Locale('ja')).headlines.first, 'Capture anything.');
    expect(AppStrings(const Locale('zh')).words.length, 5);
    expect(AppStrings(const Locale('en')).markWidths.first, 191);
  });

  test('5 组文案与 5 个词一一对应，前 3 组标题逐字来自设计稿', () {
    final AppStrings en = AppStrings(const Locale('en'));
    final AppStrings zh = AppStrings(const Locale('zh'));
    expect(en.words.length, 5);
    expect(en.headlines.length, 5);
    expect(en.subtitles.length, 5);
    expect(zh.headlines.length, 5);
    expect(zh.subtitles.length, 5);
    expect(en.headlines.sublist(0, 3), <String>[
      'Capture anything.',
      'Plan a day that fits.',
      'Focus, then finish.',
    ]);
  });

  test('Splash 入场柔光复用设计稿 Alpha overlays，时长 900ms', () {
    expect(AppSplashColors.logoGlow, AppOverlay.white40);
    expect(AppSplashColors.logoGlowTransparent, const Color(0x00FFFFFF));
    expect(SplashLogo.duration, const Duration(milliseconds: 900));
  });

  // 断言里的字面量是「禁止出现的旧品牌名」，属于检测目标，不是产品命名。
  test('产品名称统一为 HostBox，中英文案都不出现设计稿原始品牌名', () {
    for (final Locale locale in <Locale>[
      const Locale('en'),
      const Locale('zh'),
    ]) {
      final AppStrings s = AppStrings(locale);
      expect(s.subtitles.first, contains('HostBox'));
      expect(s.brandLabel, contains('HostBox'));
      for (final String text in <String>[
        ...s.headlines,
        ...s.subtitles,
        s.brandLabel,
      ]) {
        expect(text, isNot(contains('Docket')));
      }
    }
  });

  testWidgets('自动切换间隔为 5 秒：4 秒时状态不变', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );

    expect(find.text('01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('02'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('02'), findsOneWidget);
    expect(find.text('Plan a day that fits.'), findsOneWidget);
  });

  testWidgets('Welcome 单页：5 个状态每 5 秒上下整体同步切换', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );

    expect(find.byType(PageView), findsNothing);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('Capture anything.'), findsOneWidget);
    expect(find.text('Plan a day that fits.'), findsNothing);

    const List<String> steps = <String>['02', '03', '04', '05', '01'];
    const List<String> headlines = <String>[
      'Plan a day that fits.',
      'Focus, then finish.',
      'Review, then learn.',
      'Unwind, then reset.',
      'Capture anything.',
    ];
    for (int i = 0; i < steps.length; i++) {
      await tester.pump(const Duration(seconds: 5));
      expect(find.text(steps[i]), findsOneWidget);
      expect(find.text(headlines[i]), findsOneWidget);
    }
  });

  testWidgets('上半区域上下滑动：上滑前进、下滑后退，每次一格', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );
    await tester.pumpAndSettle(); // 跑完首次入场动画

    final Finder area = find.byKey(const Key('welcome_swipe_area'));
    expect(area, findsOneWidget);
    expect(find.text('01'), findsOneWidget);

    // 上滑一次 → 只前进一格，下半文案同步变化。
    await tester.fling(area, const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    expect(find.text('02'), findsOneWidget);
    expect(find.text('Plan a day that fits.'), findsOneWidget);
    expect(find.text('03'), findsNothing);
    expect(find.text('01'), findsNothing);

    // 下滑一次 → 只后退一格。
    await tester.fling(area, const Offset(0, 200), 1000);
    await tester.pumpAndSettle();
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsNothing);
  });

  testWidgets('手动滑动后重新计时 5 秒', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );

    // 上滑到 02 后，用「03 是否出现」判断自动切换，不受淡出残留影响。
    await tester.fling(
      find.byKey(const Key('welcome_swipe_area')),
      const Offset(0, -200),
      1000,
    );
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('03'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('03'), findsOneWidget);
  });

  testWidgets('中文环境：Welcome 全部文案与动画词为中文', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('zh'), WelcomePage(auth: AuthRepository(prefs))),
    );

    expect(find.text('随手记下一切。'), findsOneWidget);
    expect(find.text('打字或说出来，HostBox 会自动识别日期、时间和项目。'), findsOneWidget);
    expect(find.text('微信'), findsOneWidget);
    expect(find.text('支付宝'), findsOneWidget);
    expect(find.text('抖音'), findsOneWidget);
    expect(find.text('通过邮箱或手机号继续'), findsOneWidget);
    expect(find.text('记录'), findsOneWidget);
    expect(find.text('WeChat'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('安排刚刚好的一天。'), findsOneWidget);
  });

  // ── 第三方登录入口（按机型切换） ───────────────────────────────────────────

  test('登录入口按机型挑：苹果 / 小米 / 其他', () {
    // 四个入口同时展示：微信、支付宝、抖音固定，首个按机型换成 Apple / 小米。
    expect(LoginProviders.pick(isApple: true, vendor: ''), <LoginProvider>[
      LoginProvider.apple,
      LoginProvider.wechat,
      LoginProvider.alipay,
      LoginProvider.douyin,
    ]);
    // 小米系的 Redmi / POCO 在 manufacturer 里也报 Xiaomi，brand 才是 Redmi / POCO。
    for (final String vendor in <String>[
      'Xiaomi',
      'Redmi Note 12',
      'POCO F5',
    ]) {
      expect(
        LoginProviders.pick(isApple: false, vendor: vendor),
        <LoginProvider>[
          LoginProvider.xiaomi,
          LoginProvider.wechat,
          LoginProvider.alipay,
          LoginProvider.douyin,
        ],
        reason: '"$vendor" 应该走小米入口',
      );
    }
    expect(
      LoginProviders.pick(isApple: false, vendor: 'samsung SM-G998B'),
      LoginProviders.fallback,
    );
    expect(LoginProviders.pick(isApple: false, vendor: ''), <LoginProvider>[
      LoginProvider.wechat,
      LoginProvider.alipay,
      LoginProvider.douyin,
    ]);
  });

  test('小米一键登录入口要求 Android 11 及以上', () {
    expect(
      LoginProviders.pick(isApple: false, vendor: 'Xiaomi', androidSdkInt: 29),
      LoginProviders.fallback,
    );
    expect(
      LoginProviders.pick(isApple: false, vendor: 'Xiaomi', androidSdkInt: 30),
      contains(LoginProvider.xiaomi),
    );
  });

  test('小米授权码按服务端契约提交并解析会话', () async {
    final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'));
    RequestOptions? captured;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          captured = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <String, Object?>{
                'access_token': 'access-token',
                'refresh_token': 'refresh-token',
                'user': <String, Object?>{
                  'id': 'user-1',
                  'phone': '13800138000',
                  'display_name': 'Riley',
                },
              },
            ),
          );
        },
      ),
    );
    final DioAuthApi api = DioAuthApi(
      dio: dio,
      deviceLabel: () async => 'Xiaomi 15 Ultra',
    );

    final AuthTokens tokens = await api.loginWithXiaomi(authCode: 'auth-code');

    expect(captured?.method, 'POST');
    expect(captured?.path, '/auth/oauth/xiaomi/one-click');
    expect(captured?.data, <String, Object?>{
      'code': 'auth-code',
      'device_name': 'Xiaomi 15 Ultra',
    });
    expect(tokens.accessToken, 'access-token');
    expect(tokens.refreshToken, 'refresh-token');
    expect(tokens.user.id, 'user-1');
  });

  test('小米 SDK 包装生成合法 state/nonce 并校验回调', () async {
    const MethodChannel channel = MethodChannel(
      XiaomiSdkAuthorizer.channelName,
    );
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Map<Object?, Object?>? arguments;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      expect(call.method, 'login');
      arguments = call.arguments as Map<Object?, Object?>;
      final Object? state = arguments?['state'];
      final Object? nonce = arguments?['nonce'];
      return <String, Object?>{
        'auth_code': 'xiaomi-code',
        'state': state,
        'nonce': nonce,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final String code = await XiaomiSdkAuthorizer(channel: channel).authorize();
    expect(code, 'xiaomi-code');
    final String state = arguments?['state'] as String;
    final String nonce = arguments?['nonce'] as String;
    final RegExp token = RegExp(r'^[0-9a-zA-Z:/\.\-_]{1,255}$');
    expect(token.hasMatch(state), isTrue);
    expect(token.hasMatch(nonce), isTrue);
    expect(state, isNot(nonce));
  });

  test('小米 SDK 包装拒绝 state 不匹配的回调', () async {
    const MethodChannel channel = MethodChannel(
      XiaomiSdkAuthorizer.channelName,
    );
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      final Map<Object?, Object?> arguments =
          call.arguments as Map<Object?, Object?>;
      return <String, Object?>{
        'auth_code': 'xiaomi-code',
        'state': 'wrong-state',
        'nonce': arguments['nonce'],
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await expectLater(
      XiaomiSdkAuthorizer(channel: channel).authorize(),
      throwsA(
        isA<XiaomiAuthException>().having(
          (XiaomiAuthException error) => error.failure,
          'failure',
          XiaomiAuthFailure.failed,
        ),
      ),
    );
  });

  for (final MapEntry<String, XiaomiAuthFailure> entry
      in <String, XiaomiAuthFailure>{
        'cancelled': XiaomiAuthFailure.cancelled,
        'unsupported': XiaomiAuthFailure.unsupported,
        'sdk_error': XiaomiAuthFailure.failed,
      }.entries) {
    test('小米 SDK 包装映射 ${entry.key} 错误', () async {
      const MethodChannel channel = MethodChannel(
        XiaomiSdkAuthorizer.channelName,
      );
      final TestDefaultBinaryMessenger messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
        throw PlatformException(
          code: entry.key,
          message: 'test message',
          details: <String, Object?>{
            'sdk_code': -1002,
            'sub_error_code': 10004,
            'sdk_message': 'test detail',
          },
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await expectLater(
        XiaomiSdkAuthorizer(channel: channel).authorize(),
        throwsA(
          isA<XiaomiAuthException>()
              .having(
                (XiaomiAuthException error) => error.failure,
                'failure',
                entry.value,
              )
              .having(
                (XiaomiAuthException error) => error.detail,
                'detail',
                contains('test detail'),
              ),
        ),
      );
    });
  }

  test('后台启用小米时非小米机型仍不展示', () {
    const OAuthProviderAvailability allEnabled = OAuthProviderAvailability(
      xiaomi: true,
      alipay: true,
      douyin: true,
      wechat: true,
    );

    for (final String vendor in <String>[
      'samsung SM-G998B',
      'HUAWEI Mate 70',
      'OPPO Find X8',
      'vivo X200',
      'OnePlus 13',
      'Google Pixel 9',
      '',
    ]) {
      final List<LoginProvider> resolved = LoginProviders.enabled(
        LoginProviders.pick(isApple: false, vendor: vendor),
        allEnabled,
      );
      expect(resolved, <LoginProvider>[
        LoginProvider.wechat,
        LoginProvider.alipay,
        LoginProvider.douyin,
      ], reason: '"$vendor" 即使后台启用小米也不应显示小米登录');
    }

    for (final String vendor in <String>['Xiaomi', 'Redmi', 'POCO']) {
      expect(
        LoginProviders.enabled(
          LoginProviders.pick(isApple: false, vendor: vendor),
          allEnabled,
        ),
        <LoginProvider>[
          LoginProvider.xiaomi,
          LoginProvider.wechat,
          LoginProvider.alipay,
          LoginProvider.douyin,
        ],
      );
    }
  });

  test('后台未启用的登录渠道不展示', () {
    const List<LoginProvider> xiaomiDevice = <LoginProvider>[
      LoginProvider.xiaomi,
      LoginProvider.wechat,
      LoginProvider.alipay,
      LoginProvider.douyin,
    ];

    // 只启用微信和支付宝：小米、抖音隐藏，顺序保持机型顺序。
    expect(
      LoginProviders.enabled(
        xiaomiDevice,
        const OAuthProviderAvailability(
          xiaomi: false,
          alipay: true,
          douyin: false,
          wechat: true,
        ),
      ),
      <LoginProvider>[LoginProvider.wechat, LoginProvider.alipay],
    );

    // 全部关闭时只剩空列表，Welcome 只保留邮箱入口。
    expect(
      LoginProviders.enabled(
        xiaomiDevice,
        const OAuthProviderAvailability(
          xiaomi: false,
          alipay: false,
          douyin: false,
          wechat: false,
        ),
      ),
      isEmpty,
    );

    // Apple 由系统能力决定，不受后台开关影响。
    expect(
      LoginProviders.enabled(
        LoginProviders.pick(isApple: true, vendor: ''),
        const OAuthProviderAvailability(
          xiaomi: false,
          alipay: false,
          douyin: false,
          wechat: false,
        ),
      ),
      <LoginProvider>[LoginProvider.apple],
    );
  });

  testWidgets('Splash 按后台开关过滤登录入口', (WidgetTester tester) async {
    // 断言的是移动端的机型入口过滤，测试宿主是 macOS，需要显式关掉桌面分支。
    LoginProviders.debugForceDesktop = false;
    addTearDown(() => LoginProviders.debugForceDesktop = null);
    final AuthRepository auth = await _auth();

    await tester.pumpWidget(
      _app(
        const Locale('zh'),
        SplashPage(auth: auth, isAppInstalled: (_) async => true),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(WelcomePage), findsOneWidget);
    // 假后端只开了支付宝与抖音：一排两个，微信不展示。
    expect(find.byKey(LoginButton.keyOf(LoginProvider.alipay)), findsOneWidget);
    expect(find.byKey(LoginButton.keyOf(LoginProvider.douyin)), findsOneWidget);
    expect(find.byKey(LoginButton.keyOf(LoginProvider.wechat)), findsNothing);
    expect(find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)), findsNothing);
    expect(find.byType(LoginButton), findsNWidgets(2));
  });

  testWidgets('Splash 只展示本机已安装且后台启用的登录入口', (WidgetTester tester) async {
    LoginProviders.debugForceDesktop = false;
    addTearDown(() => LoginProviders.debugForceDesktop = null);
    final AuthRepository auth = await _auth();

    await tester.pumpWidget(
      _app(
        const Locale('zh'),
        SplashPage(
          auth: auth,
          isAppInstalled: (LoginProvider provider) async =>
              provider == LoginProvider.alipay,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(LoginButton.keyOf(LoginProvider.alipay)), findsOneWidget);
    expect(find.byKey(LoginButton.keyOf(LoginProvider.douyin)), findsNothing);
    expect(find.byKey(LoginButton.keyOf(LoginProvider.wechat)), findsNothing);
    expect(find.byType(LoginButton), findsOneWidget);
  });

  testWidgets('Splash 未安装微信、支付宝和抖音时隐藏第三方登录入口', (WidgetTester tester) async {
    LoginProviders.debugForceDesktop = false;
    addTearDown(() => LoginProviders.debugForceDesktop = null);
    final AuthRepository auth = await _auth();

    await tester.pumpWidget(
      _app(
        const Locale('zh'),
        SplashPage(auth: auth, isAppInstalled: (_) async => false),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(LoginButton), findsNothing);
    expect(find.text('通过邮箱或手机号继续'), findsOneWidget);
  });

  testWidgets('Welcome 登录入口按机型切换文案', (WidgetTester tester) async {
    final AuthRepository auth = await _auth();

    Future<void> show(List<LoginProvider> logins) => _pumpDesign(
      tester,
      WelcomePage(auth: auth, logins: logins),
      locale: const Locale('zh'),
    );

    await show(const <LoginProvider>[
      LoginProvider.apple,
      LoginProvider.wechat,
    ]);
    expect(find.text('Apple 登录'), findsOneWidget);
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('支付宝登录'), findsNothing);

    await show(const <LoginProvider>[
      LoginProvider.xiaomi,
      LoginProvider.wechat,
    ]);
    expect(find.text('小米登录'), findsOneWidget);
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('Apple 登录'), findsNothing);

    await show(const <LoginProvider>[
      LoginProvider.wechat,
      LoginProvider.alipay,
    ]);
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('支付宝登录'), findsOneWidget);
    expect(find.text('小米登录'), findsNothing);

    // 三个入口并排时用短品牌名，保证文案放得下。
    await show(const <LoginProvider>[
      LoginProvider.apple,
      LoginProvider.wechat,
      LoginProvider.alipay,
    ]);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('微信'), findsOneWidget);
    expect(find.text('支付宝'), findsOneWidget);

    // 四个入口并排时只留图标，含义由无障碍标签提供。
    await show(LoginProviders.pick(isApple: false, vendor: 'Xiaomi'));
    expect(find.text('小米'), findsNothing);
    expect(find.text('微信'), findsNothing);
    expect(find.text('支付宝'), findsNothing);
    expect(find.text('抖音'), findsNothing);
    for (final LoginProvider provider in LoginProviders.fallback) {
      expect(find.byKey(LoginButton.keyOf(provider)), findsOneWidget);
    }
    final SemanticsHandle semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('抖音登录'), findsOneWidget);
    semantics.dispose();

    // 后台未启用任何渠道：整行隐藏，只保留邮箱入口。
    await show(const <LoginProvider>[]);
    expect(find.byType(LoginButton), findsNothing);
    expect(find.text('通过邮箱或手机号继续'), findsOneWidget);
  });

  testWidgets('Welcome 四个登录入口等宽并排', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: LoginProviders.pick(isApple: false, vendor: 'Xiaomi'),
      ),
      locale: const Locale('zh'),
    );

    final Rect xiaomi = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)),
    );
    final Rect wechat = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.wechat)),
    );
    final Rect alipay = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.alipay)),
    );
    final Rect douyin = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.douyin)),
    );
    // 内容宽 362、三个 12 间距 → 每个 81.5，同一行 y=684 高 56。
    expect(xiaomi.left, closeTo(20, 0.5));
    expect(xiaomi.width, closeTo(81.5, 0.5));
    expect(wechat.left, closeTo(113.5, 0.5));
    expect(wechat.width, closeTo(81.5, 0.5));
    expect(alipay.left, closeTo(207, 0.5));
    expect(alipay.width, closeTo(81.5, 0.5));
    expect(douyin.left, closeTo(300.5, 0.5));
    expect(douyin.width, closeTo(81.5, 0.5));
    for (final Rect rect in <Rect>[xiaomi, wechat, alipay, douyin]) {
      expect(rect.top, closeTo(684, 0.5));
      expect(rect.height, closeTo(56, 0.5));
    }
  });

  testWidgets('支付宝未关联时弹出绑定 / 注册选择', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..alipayTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        alipay: _FakeAlipayOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.alipay)));
    await tester.pumpAndSettle();

    expect(find.text('该支付宝账号还未关联 HostBox'), findsOneWidget);
    expect(find.text('绑定现有账号'), findsOneWidget);
    expect(find.text('注册新账号'), findsOneWidget);
    expect(find.byType(WelcomePage), findsOneWidget);
  });

  testWidgets('选择注册新账号后走新账号流程', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..alipayTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        alipay: _FakeAlipayOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.alipay)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('alipay_choice_register')));
    await tester.pumpAndSettle();

    expect(api.registerCalls, 1);
    expect(api.lastTicket, _ticket);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('选择绑定现有账号后验证并进入主页面', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..alipayTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        alipay: _FakeAlipayOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.alipay)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('alipay_choice_bind')));
    await tester.pumpAndSettle();

    expect(find.byType(BindAccountPage), findsOneWidget);
    expect(find.text('绑定账号'), findsOneWidget);

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'e2e.anchor@virtheart.com',
    );
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyStep), findsOneWidget);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '999999');
    await tester.pumpAndSettle();

    expect(api.bindCalls, 1);
    expect(api.lastBindTarget, 'e2e.anchor@virtheart.com');
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('抖音未关联时弹出绑定 / 注册选择', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..douyinTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        douyin: _FakeDouyinOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.douyin)));
    await tester.pumpAndSettle();

    expect(find.text('该抖音账号还未关联 HostBox'), findsOneWidget);
    expect(find.text('绑定现有账号'), findsOneWidget);
    expect(find.text('注册新账号'), findsOneWidget);
    expect(find.byType(WelcomePage), findsOneWidget);
  });

  testWidgets('抖音选择注册新账号后走新账号流程', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..douyinTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        douyin: _FakeDouyinOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.douyin)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('douyin_choice_register')));
    await tester.pumpAndSettle();

    expect(api.douyinRegisterCalls, 1);
    expect(api.lastTicket, _ticket);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('抖音选择绑定现有账号后验证并进入主页面', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..douyinTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        douyin: _FakeDouyinOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.douyin)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('douyin_choice_bind')));
    await tester.pumpAndSettle();

    expect(find.byType(BindAccountPage), findsOneWidget);
    expect(find.text('验证后即可绑定该抖音账号。'), findsOneWidget);

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'e2e.anchor@virtheart.com',
    );
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyStep), findsOneWidget);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '999999');
    await tester.pumpAndSettle();

    expect(api.douyinBindCalls, 1);
    expect(api.bindCalls, 0);
    expect(api.lastBindTarget, 'e2e.anchor@virtheart.com');
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('抖音授权取消时停留在 Welcome 并提示', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: LoginProviders.fallback,
        douyin: _FakeDouyinCancelled(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.douyin)));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsNothing);
    expect(find.text('已取消抖音登录'), findsOneWidget);
  });

  testWidgets('微信未关联时弹出绑定 / 注册选择', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..wechatTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        wechat: _FakeWechatOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.wechat)));
    await tester.pumpAndSettle();

    expect(find.text('该微信账号还未关联 HostBox'), findsOneWidget);
    expect(find.text('绑定现有账号'), findsOneWidget);
    expect(find.text('注册新账号'), findsOneWidget);
    expect(find.byType(WelcomePage), findsOneWidget);
  });

  testWidgets('微信选择注册新账号后走新账号流程', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..wechatTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        wechat: _FakeWechatOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.wechat)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wechat_choice_register')));
    await tester.pumpAndSettle();

    expect(api.wechatRegisterCalls, 1);
    expect(api.lastTicket, _ticket);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('微信选择绑定现有账号后验证并进入主页面', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()..wechatTicket = _ticket;
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(api: api),
        logins: LoginProviders.fallback,
        wechat: _FakeWechatOk(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.wechat)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wechat_choice_bind')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'e2e.anchor@virtheart.com',
    );
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(VerifyStep.inputKey), '999999');
    await tester.pumpAndSettle();

    expect(api.wechatBindCalls, 1);
    expect(api.bindCalls, 0);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('微信授权取消时停留在 Welcome 并提示', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: LoginProviders.fallback,
        wechat: _FakeWechatCancelled(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.wechat)));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsNothing);
    expect(find.text('已取消微信登录'), findsOneWidget);
  });

  testWidgets('未安装微信时提示先安装', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: LoginProviders.fallback,
        wechat: _FakeWechatNotInstalled(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.wechat)));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsNothing);
    expect(find.text('请先安装微信 App 后再登录'), findsOneWidget);
  });

  testWidgets('小米授权码直接换会话并进入主页面', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi();
    final AuthRepository auth = await _auth(api: api);
    final AppSettings settings = AppSettings()..acceptLegalConsent();
    final _FakeXiaomi xiaomi = _FakeXiaomi();

    await _pumpDesign(
      tester,
      WelcomePage(
        auth: auth,
        logins: const <LoginProvider>[LoginProvider.xiaomi],
        xiaomi: xiaomi,
      ),
      settings: settings,
      locale: const Locale('zh'),
    );
    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)));
    await tester.pumpAndSettle();

    expect(xiaomi.calls, 1);
    expect(api.xiaomiLoginCalls, 1);
    expect(api.lastXiaomiAuthCode, 'xiaomi-auth-code-123456');
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('该小米账号还未关联 HostBox'), findsNothing);
  });

  testWidgets('小米授权取消时停留并提示', (WidgetTester tester) async {
    final AuthRepository auth = await _auth();
    final AppSettings settings = AppSettings()..acceptLegalConsent();

    await _pumpDesign(
      tester,
      WelcomePage(
        auth: auth,
        logins: const <LoginProvider>[LoginProvider.xiaomi],
        xiaomi: _FakeXiaomi(failure: XiaomiAuthFailure.cancelled),
      ),
      settings: settings,
      locale: const Locale('zh'),
    );
    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    expect(find.text('已取消小米登录'), findsOneWidget);
  });

  testWidgets('小米设备不支持时停留并提示', (WidgetTester tester) async {
    final AuthRepository auth = await _auth();
    final AppSettings settings = AppSettings()..acceptLegalConsent();

    await _pumpDesign(
      tester,
      WelcomePage(
        auth: auth,
        logins: const <LoginProvider>[LoginProvider.xiaomi],
        xiaomi: _FakeXiaomi(failure: XiaomiAuthFailure.unsupported),
      ),
      settings: settings,
      locale: const Locale('zh'),
    );
    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    expect(find.text('当前设备或小米账号版本不支持此登录方式'), findsOneWidget);
  });

  testWidgets('小米服务端错误详情直接展示', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi()
      ..xiaomiError = const ApiException(statusCode: 400, detail: '仅支持中国大陆手机号');
    final AuthRepository auth = await _auth(api: api);
    final AppSettings settings = AppSettings()..acceptLegalConsent();

    await _pumpDesign(
      tester,
      WelcomePage(
        auth: auth,
        logins: const <LoginProvider>[LoginProvider.xiaomi],
        xiaomi: _FakeXiaomi(),
      ),
      settings: settings,
      locale: const Locale('zh'),
    );
    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)));
    await tester.pumpAndSettle();

    expect(find.text('仅支持中国大陆手机号'), findsOneWidget);
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('小米 SDK 只在同意隐私协议后调用', (WidgetTester tester) async {
    final AuthRepository auth = await _auth();
    final AppSettings settings = AppSettings();
    final _FakeXiaomi xiaomi = _FakeXiaomi();

    await _pumpDesign(
      tester,
      WelcomePage(
        auth: auth,
        logins: const <LoginProvider>[LoginProvider.xiaomi],
        xiaomi: xiaomi,
      ),
      settings: settings,
      locale: const Locale('zh'),
    );
    expect(find.byType(PrivacyConsentSheet), findsOneWidget);
    expect(xiaomi.calls, 0);

    await tester.tap(find.text('同意并继续'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.xiaomi)));
    await tester.pumpAndSettle();

    expect(xiaomi.calls, 1);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('Welcome 两个登录按钮左右并排，第三方登录暂不进入主页面', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: const <LoginProvider>[
          LoginProvider.apple,
          LoginProvider.wechat,
        ],
      ),
      locale: const Locale('zh'),
    );

    final Rect left = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.apple)),
    );
    final Rect right = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.wechat)),
    );
    // 设计稿内容宽 362，左右各 175、中间 12 间距，同一行 y=684 高 56。
    expect(left.left, closeTo(20, 0.5));
    expect(left.top, closeTo(684, 0.5));
    expect(left.width, closeTo(175, 0.5));
    expect(left.height, closeTo(56, 0.5));
    expect(right.left, closeTo(207, 0.5));
    expect(right.top, closeTo(684, 0.5));
    expect(right.width, closeTo(175, 0.5));

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.apple)));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsNothing);
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.text('该登录方式即将开放，请先使用邮箱或手机号'), findsOneWidget);
  });

  testWidgets('支付宝未安装时给出提示并停留在 Welcome', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: const <LoginProvider>[
          LoginProvider.wechat,
          LoginProvider.alipay,
        ],
        alipay: _FakeAlipay(),
      ),
      locale: const Locale('zh'),
    );

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.alipay)));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.text('请先安装支付宝 App 后再登录'), findsOneWidget);
  });

  testWidgets('绑定页描述保持一行，不压到输入框', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      BindAccountPage(auth: await _auth(), ticket: _ticket),
      locale: const Locale('zh'),
    );

    // 内容区用 A05 的固定坐标（标题单行 → 说明 302 → 内容 350）；
    // 标题或说明一旦换行就会顶到下面的输入框 / 验证码区。
    final Rect title = tester.getRect(find.text('绑定账号'));
    final Rect description = tester.getRect(find.text('验证后即可绑定该支付宝账号。'));
    final Rect box = tester.getRect(find.byKey(EmailStep.boxKey));
    expect(title.height, lessThan(40));
    expect(description.height, lessThan(25));
    expect(description.bottom, lessThanOrEqualTo(box.top));

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'e2e.anchor@virtheart.com',
    );
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();

    final Rect verifyDescription = tester.getRect(
      find
          .descendant(
            of: find.byType(BindAccountPage),
            matching: find.textContaining('验证码已发送到'),
          )
          .first,
    );
    final Rect resend = tester.getRect(find.byKey(VerifyStep.resendKey));
    expect(verifyDescription.bottom, lessThanOrEqualTo(resend.top));
  });

  testWidgets('Welcome 品牌方块、标题、副标题三者左对齐', (WidgetTester tester) async {
    await _pumpDesign(tester, WelcomePage(auth: await _auth()));

    // AnimatedSwitcher 默认布局器是 Stack(alignment: center)：父级只给了宽度、
    // 没给高度，Text 拿到松约束会缩到自身文字宽度后被居中 ——
    // 标题就比副标题多缩进一截。三者左边缘必须都是设计稿的 20。
    final Rect glyph = tester.getRect(
      find.byKey(const Key('welcome_brand_glyph')),
    );
    final Rect headline = tester.getRect(find.text('Capture anything.'));
    final Rect subtitle = tester.getRect(
      find.text(
        'Type or say it. HostBox picks out the date, time and project for you.',
      ),
    );

    expect(glyph.left, closeTo(20, 0.5));
    expect(headline.left, closeTo(20, 0.5));
    expect(subtitle.left, closeTo(20, 0.5));
  });

  testWidgets('Splash Logo 入场：淡入 + 上移 + 回弹放大，柔光先亮后散去', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Locale('en'),
        const Scaffold(
          backgroundColor: Color(0xFF15161B),
          body: Center(child: SplashLogo()),
        ),
      ),
    );

    Finder underLogo(Type type) => find.descendant(
      of: find.byType(SplashLogo),
      matching: find.byType(type),
    );
    double fade() =>
        tester.widget<FadeTransition>(underLogo(FadeTransition)).opacity.value;
    double glow() =>
        tester.widget<Opacity>(find.byKey(SplashLogo.glowKey)).opacity;

    // 第 0 帧：Symbol 完全透明，柔光还没亮。
    expect(fade(), 0);
    expect(glow(), 0);

    // 动画中段：已经淡入，柔光处于亮起阶段。
    await tester.pump(const Duration(milliseconds: 300));
    expect(fade(), greaterThan(0));
    expect(glow(), greaterThan(0));

    // 结束：淡入完成、位移归零、缩放回到 1、柔光散尽——静止态与设计稿一致。
    await tester.pump(const Duration(milliseconds: 600));
    expect(fade(), 1);
    expect(glow(), 0);
    expect(
      tester.widget<ScaleTransition>(underLogo(ScaleTransition)).scale.value,
      1,
    );
    expect(
      tester.widget<SlideTransition>(underLogo(SlideTransition)).position.value,
      Offset.zero,
    );
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Splash 等入场动画播完再分流：未登录进 Welcome 而不是 Login', (
    WidgetTester tester,
  ) async {
    final AuthRepository auth = await _auth();

    await tester.pumpWidget(
      _app(
        const Locale('en'),
        SplashPage(auth: auth, isAppInstalled: (_) async => true),
      ),
    );

    expect(find.byType(SplashLogo), findsOneWidget);
    expect(find.byType(HomeIndicator), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);

    // 动画刚播完（900ms）时仍停留在 Splash，不会被提前切走。
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);

    // 1500ms 后分流；再推进一段让 pushReplacement 的路由进场。
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets('Splash 已登录时分流到主页面', (WidgetTester tester) async {
    final AuthRepository auth = await _auth(
      initial: <String, Object>{
        AuthRepository.accessTokenKey: 'access-token',
        AuthRepository.refreshTokenKey: 'refresh-token',
      },
    );

    await tester.pumpWidget(
      _app(
        const Locale('en'),
        SplashPage(auth: auth, isAppInstalled: (_) async => true),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
  });

  testWidgets('占位页文案跟随语言（Today 已是 B01 真实页面）', (WidgetTester tester) async {
    await tester.pumpWidget(_app(const Locale('zh'), const HomePage()));
    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.text('你的一天'), findsOneWidget);
    expect(find.text('今天页面占位'), findsNothing);
    expect(
      find.byType(PagePlaceholder, skipOffstage: false),
      findsNothing,
      reason: '四个 Tab 都已是真实页面（B / D / E / G 全部落地）',
    );

    await tester.pumpWidget(_app(const Locale('zh'), const LoginPage()));
    expect(find.text('登录页占位'), findsOneWidget);

    await tester.pumpWidget(_app(const Locale('en'), const HomePage()));
    expect(find.text('Today page placeholder'), findsNothing);
    expect(find.text('Your day'), findsOneWidget);
    expect(find.byType(PagePlaceholder, skipOffstage: false), findsNothing);

    await tester.pumpWidget(_app(const Locale('en'), const LoginPage()));
    expect(find.text('Login page placeholder'), findsOneWidget);
  });

  // ── 主页面底部导航（Anchor Tab Bar，node 2006:4320 / 2009:358） ────────────

  test('四个 Tab 标题与占位文案中英文一一对应', () {
    final AppStrings en = AppStrings(const Locale('en'));
    final AppStrings zh = AppStrings(const Locale('zh'));
    expect(en.navTitles, <String>['Today', 'Inbox', 'Calendar', 'Habits']);
    expect(zh.navTitles, <String>['今天', '收件箱', '日历', '习惯']);
    expect(en.placeholder(en.todayTitle), 'Today page placeholder');
    expect(zh.placeholder(zh.habitsTitle), '习惯页面占位');
  });

  test('导航配置是唯一来源：四个目标顺序固定，Tab 描述与页面绑定', () {
    final AppStrings s = AppStrings(const Locale('en'));
    final List<HomeDestination> d = homeDestinations(s);
    expect(d.length, 4);
    expect(d.map((HomeDestination e) => e.tab.label).toList(), s.navTitles);
    for (final HomeDestination e in d) {
      expect(e.tab.activeIcon, isNot(e.tab.icon));
    }
  });

  testWidgets('胶囊按设计稿 402×874：64 高、水平居中、底边 834，Capture 48×48', (
    WidgetTester tester,
  ) async {
    // 设计稿画布底部有 34 的 Home Indicator 安全区，先把它补上。
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    await _pumpDesign(tester, const HomePage());

    final Rect bar = tester.getRect(find.byType(AnchorTabBar));
    expect(bar.height, closeTo(AppTabBarMetrics.height, 0.5));
    // 874 画布：栏底 834 = 34 Home Indicator 区 + 6 留白。
    expect(bar.bottom, closeTo(834, 0.5));
    expect(bar.center.dx, closeTo(201, 0.5));
    expect(bar.width, lessThan(402));

    final Rect capture = tester.getRect(find.byKey(AnchorTabBar.captureKey));
    expect(capture.width, closeTo(48, 0.5));
    expect(capture.height, closeTo(48, 0.5));
  });

  testWidgets('没有底部安全区的设备上胶囊按 20 落位', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());

    final Rect bar = tester.getRect(find.byType(AnchorTabBar));
    expect(
      bar.bottom,
      closeTo(874 - AppTabBarMetrics.bottomInsetNoSafeArea, 0.5),
    );
  });

  testWidgets('四个 Tab 可切换：只有激活项展开文字与实心图标，页面状态常驻', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());

    expect(find.byType(AnchorTabBar), findsOneWidget);
    expect(find.byType(AnchorTabItem), findsNWidgets(4));
    expect(find.byType(IndexedStack), findsOneWidget);
    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.text('Your day'), findsOneWidget);
    expect(find.text('Calendar page placeholder'), findsNothing);

    const List<String> titles = <String>[
      'Today',
      'Inbox',
      'Calendar',
      'Habits',
    ];
    for (int i = 0; i < titles.length; i++) {
      await tester.tap(find.byKey(AnchorTabItem.keyFor(i)));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AnchorTabItem>(find.byKey(AnchorTabItem.keyFor(i)))
            .selected,
        isTrue,
      );
      // B01 的页面标题也叫 Today，必须限定在胶囊内再数 Tab 文案。
      expect(
        find.descendant(
          of: find.byType(AnchorTabBar),
          matching: find.text(titles[i]),
        ),
        findsOneWidget,
      );
      switch (i) {
        case 0:
          expect(find.byType(TodayPage), findsOneWidget);
        case 1:
          expect(find.byType(InboxPage), findsOneWidget);
        case 2:
          expect(find.byType(CalendarPage), findsOneWidget);
        case 3:
          expect(find.byType(HabitsPage), findsOneWidget);
      }
    }
    expect(find.text('Today page placeholder'), findsNothing);
  });

  testWidgets('Capture（+）打开 C01 记录卡；中文只显示激活 Tab 的文字', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage(), locale: const Locale('zh'));
    expect(
      find.descendant(of: find.byType(AnchorTabBar), matching: find.text('今天')),
      findsOneWidget,
    );
    expect(find.text('收件箱'), findsNothing);

    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();

    // C01：卡片 16 边距、浮在页面之上（背后仍能看到 Today），底边贴屏幕下方。
    final Rect card = tester.getRect(find.byKey(CaptureCard.cardKey));
    expect(card.left, closeTo(16, 0.5));
    expect(card.right, closeTo(402 - 16, 0.5));
    expect(find.byType(TodayPage), findsOneWidget);
    // 空输入：没有识别结果，发送键禁用。
    expect(find.text('还没有识别结果'), findsOneWidget);
    expect(find.text('自然输入：明天、!1、#项目'), findsOneWidget);
  });

  testWidgets('首页根路由防误触：第一次返回只提示，2 秒内再返回才退出', (WidgetTester tester) async {
    final List<String> platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pumpDesign(tester, const HomePage(), locale: const Locale('zh'));

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('再滑一次退出应用'), findsOneWidget);
    expect(platformCalls, isNot(contains('SystemNavigator.pop')));

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(platformCalls, contains('SystemNavigator.pop'));
  });

  testWidgets('记录卡识别日期 / 优先级 / 项目，发送后落到 Inbox 列表', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());

    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(CaptureInput.fieldKey),
      'Call Maya about the venue tmrw 4pm !1 #Studio',
    );
    await tester.pumpAndSettle();

    expect(find.text('3 details found'), findsOneWidget);
    expect(find.byKey(const Key('capture_chip_date')), findsOneWidget);
    expect(find.byKey(const Key('capture_chip_priority')), findsOneWidget);
    expect(find.byKey(const Key('capture_chip_project')), findsOneWidget);

    await tester.tap(find.byKey(const Key('capture_send')));
    await tester.pumpAndSettle();

    // 记录卡关闭，任务进 Inbox（标题是用户原文，日期进「本周」）。
    expect(find.byKey(CaptureCard.cardKey), findsNothing);
    // 等「已添加」提示条消失，否则它盖住底部导航，点击会打到提示条上。
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorTabItem.keyFor(1)));
    await tester.pumpAndSettle();
    expect(find.text('Call Maya about the venue'), findsOneWidget);
  });

  testWidgets('C02 语音抽屉：实时转写，确认后回填输入框', (WidgetTester tester) async {
    VoiceCaptureSheet.debugSessionFactory = () => _FakeVoiceSession(
      'Pick up dry cleaning Friday after work and remind me at 5',
    );
    addTearDown(() => VoiceCaptureSheet.debugSessionFactory = null);

    await _pumpDesign(tester, const HomePage());

    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('capture_voice')));
    // 声波是一直循环的动画，这里不能 pumpAndSettle（永远不静止）。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(VoiceCaptureSheet.sheetKey), findsOneWidget);
    expect(find.text('Listening'), findsOneWidget);
    expect(find.byKey(const Key('voice_timer')), findsOneWidget);
    expect(find.byType(VoiceWaveform), findsOneWidget);

    await tester.tap(find.byKey(VoiceCaptureSheet.confirmKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byKey(VoiceCaptureSheet.sheetKey), findsNothing);
    // 转写回填进 C01 的输入框，后续解析仍走同一套规则（Friday 被识别成日期）。
    expect(
      find.text('Pick up dry cleaning Friday after work and remind me at 5'),
      findsOneWidget,
    );
    expect(find.text('1 detail found'), findsOneWidget);
  });

  testWidgets('C02 语音抽屉：切后台自动暂停释放模型，回来可继续', (WidgetTester tester) async {
    VoiceCaptureSheet.debugSessionFactory = () =>
        _FakeVoiceSession('call the dentist');
    addTearDown(() => VoiceCaptureSheet.debugSessionFactory = null);

    await _pumpDesign(tester, const HomePage());
    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('capture_voice')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Listening'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.tap(find.byKey(VoiceCaptureSheet.stopKey));
    await tester.pump();
    expect(find.text('Listening'), findsOneWidget);

    await tester.tap(find.byKey(VoiceCaptureSheet.cancelKey));
    await tester.pumpAndSettle();
  });

  testWidgets('AnchorTabBar 与页面解耦：只传两个 Tab 也能独立复用', (
    WidgetTester tester,
  ) async {
    const List<AnchorTabSpec> specs = <AnchorTabSpec>[
      AnchorTabSpec(
        label: 'A',
        icon: 'assets/icons/nav/today.png',
        activeIcon: 'assets/icons/nav/today_fill.png',
      ),
      AnchorTabSpec(
        label: 'B',
        icon: 'assets/icons/nav/inbox.png',
        activeIcon: 'assets/icons/nav/inbox_fill.png',
      ),
    ];
    await tester.pumpWidget(
      _app(
        const Locale('en'),
        Scaffold(
          body: Center(
            child: AnchorTabBar(
              tabs: specs,
              index: 1,
              onSelect: (_) {},
              onCapture: () {},
              captureLabel: 'Capture',
            ),
          ),
        ),
      ),
    );

    expect(find.byType(AnchorTabItem), findsNWidgets(2));
    expect(find.text('B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
  });

  // ── 选中态弹簧动画（共享药丸平移 + 回弹） ──────────────────────────────────

  testWidgets('切 Tab 时白药丸是滑动而不是跳变，标题交叉淡入淡出', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());
    final double start = _pillRect(tester).left;

    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));
    await _advance(tester, 5);

    final double middle = _pillRect(tester).left;
    expect(middle, greaterThan(start + 5), reason: '药丸应已离开起点');
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Today'),
      ),
      findsOneWidget,
      reason: '旧标题正在淡出',
    );
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Calendar'),
      ),
      findsOneWidget,
      reason: '新标题正在淡入',
    );

    await tester.pumpAndSettle();
    final double end = _pillRect(tester).left;
    expect(middle, lessThan(end - 5), reason: '中间态还没到终点');
    expect(end, greaterThan(start + 50));
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Today'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Calendar'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('弹簧越过目标后回弹，最终精确停在激活项槽位', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());
    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));

    double maxLeft = _pillRect(tester).left;
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final double left = _pillRect(tester).left;
      if (left > maxLeft) maxLeft = left;
    }
    await tester.pumpAndSettle();
    final double end = _pillRect(tester).left;
    expect(maxLeft, greaterThan(end + 2), reason: '应出现 overshoot 回弹');

    final Rect slot = tester.getRect(find.byKey(AnchorTabItem.keyFor(2)));
    expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
    expect(_pillRect(tester).width, closeTo(slot.width, 0.01));
  });

  testWidgets('动画途中连点其它 Tab，从当前位置继续而不是跳回起点', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());
    final double start = _pillRect(tester).left;
    await tester.tap(find.byKey(AnchorTabItem.keyFor(3)));
    await _advance(tester, 5);
    final double before = _pillRect(tester).left;
    expect(before, greaterThan(start + 5), reason: '连点前动画确实在进行中');

    await tester.tap(find.byKey(AnchorTabItem.keyFor(1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      (_pillRect(tester).left - before).abs(),
      lessThan(12),
      reason: '重新起跳不应产生位置突变',
    );

    await _advance(tester, 8);
    expect(
      _pillRect(tester).left,
      isNot(closeTo(before, 2)),
      reason: '重新起跳后仍要继续向新目标移动',
    );

    await tester.pumpAndSettle();
    final Rect slot = tester.getRect(find.byKey(AnchorTabItem.keyFor(1)));
    expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
  });

  testWidgets('四个激活态稳定后，药丸与槽位重合且宽度排序符合设计稿', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage());
    final List<double> barWidths = <double>[];
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.byKey(AnchorTabItem.keyFor(i)));
      await tester.pumpAndSettle();
      final Rect slot = tester.getRect(find.byKey(AnchorTabItem.keyFor(i)));
      expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
      expect(_pillRect(tester).width, closeTo(slot.width, 0.01));
      barWidths.add(tester.getRect(find.byType(AnchorTabBar)).width);
    }
    // Calendar 文案最长 → 胶囊最宽；Inbox 与 Today 最短。
    expect(barWidths[2], greaterThan(barWidths[0]));
    expect(barWidths[2], greaterThan(barWidths[3]));
  });

  testWidgets('系统关闭动效时直接落位，没有中间态', (WidgetTester tester) async {
    await _pumpDesign(tester, const HomePage(), disableAnimations: true);
    final double start = _pillRect(tester).left;

    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));
    await tester.pump();

    final Rect slot = tester.getRect(find.byKey(AnchorTabItem.keyFor(2)));
    expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
    expect(_pillRect(tester).left, greaterThan(start + 80));
  });

  // ── Light / Dark 双主题（Colors 15:197 + 各分区的 - Dark 版本） ──────────────

  test('AppTheme 两套 ThemeData 分别使用 light / dark 语义色', () {
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(
      AppTheme.light.scaffoldBackgroundColor,
      AppSemanticColors.light.bgCanvas,
    );
    expect(
      AppTheme.dark.scaffoldBackgroundColor,
      AppSemanticColors.dark.bgCanvas,
    );
    expect(AppTheme.dark.colorScheme.primary, AppSemanticColors.dark.bgPrimary);

    // 黄色高亮块上的内容两态都是 ink，不随 text/primary 翻白。
    expect(AppSemanticColors.light.highlightOnMarker, const Color(0xFF15161B));
    expect(AppSemanticColors.dark.highlightOnMarker, const Color(0xFF15161B));

    // 导航是固定反色组件，这三个值在两种模式下都不变。
    expect(AppTabBarColors.pill, const Color(0xFFFFFFFF));
    expect(AppTabBarColors.content, const Color(0xFF15161B));
    expect(AppTabBarColors.onContainer, const Color(0xFFFFFFFF));
  });

  testWidgets('取色入口、固定色、导航容器与系统栏图标随亮度分流', (WidgetTester tester) async {
    /// 把 Builder 里读到的值带出来再断言 —— MaterialApp 用 AnimatedTheme
    /// 过渡主题，pumpWidget 当帧亮度可能还没切过去，不能在 builder 里直接 expect。
    Future<List<Object>> capture(Brightness brightness) async {
      late AppSemanticColors colors;
      late Color hi;
      late Color iw;
      late Color bar;
      late SystemUiOverlayStyle ui;
      await tester.pumpWidget(
        _app(
          const Locale('en'),
          Builder(
            builder: (BuildContext context) {
              colors = AppSemanticColors.of(context);
              hi = AppWelcomeColors.homeIndicatorOf(context);
              iw = AppWelcomeColors.inactiveWordOf(context);
              bar = AppTabBarColors.containerOf(context);
              ui = AppSystemUi.of(context);
              return const SizedBox.shrink();
            },
          ),
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();
      return <Object>[colors, hi, iw, bar, ui];
    }

    final List<Object> lightValues = await capture(Brightness.light);
    expect(lightValues[0], same(AppSemanticColors.light));
    expect(lightValues[1], const Color(0xFF000000));
    expect(lightValues[2], const Color(0x2E15161B));
    expect(lightValues[3], const Color(0xFF15161B));
    final SystemUiOverlayStyle lightUi = lightValues[4] as SystemUiOverlayStyle;
    expect(lightUi.statusBarIconBrightness, Brightness.dark);
    expect(lightUi.statusBarBrightness, Brightness.light);
    expect(lightUi.systemNavigationBarIconBrightness, Brightness.dark);

    final List<Object> darkValues = await capture(Brightness.dark);
    expect(darkValues[0], same(AppSemanticColors.dark));
    expect(darkValues[1], const Color(0xFFFFFFFF));
    expect(darkValues[2], const Color(0x2EFFFFFF));
    expect(darkValues[3], const Color(0xFF2D2E36));
    final SystemUiOverlayStyle darkUi = darkValues[4] as SystemUiOverlayStyle;
    expect(darkUi.statusBarIconBrightness, Brightness.light);
    expect(darkUi.statusBarBrightness, Brightness.dark);
    expect(darkUi.systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets('Dark 下导航只换容器色，白药丸与深色标题保持不变', (WidgetTester tester) async {
    for (final Brightness brightness in Brightness.values) {
      await _pumpDesign(tester, const HomePage(), brightness: brightness);

      final BoxDecoration bar =
          tester.widget<Container>(find.byKey(AnchorTabBar.barKey)).decoration!
              as BoxDecoration;
      final BoxDecoration pill =
          tester
                  .widget<DecoratedBox>(find.byKey(AnchorTabBar.pillKey))
                  .decoration
              as BoxDecoration;
      final Text label = tester.widget<Text>(
        find.descendant(
          of: find.byType(AnchorTabBar),
          matching: find.text('Today'),
        ),
      );

      expect(
        bar.color,
        brightness == Brightness.dark
            ? const Color(0xFF2D2E36)
            : const Color(0xFF15161B),
        reason: 'Dark 容器取 surface/inverse，Light 取 bg/contrast',
      );
      expect(pill.color, const Color(0xFFFFFFFF), reason: '药丸两态都是白色');
      expect(
        label.style?.color,
        const Color(0xFF15161B),
        reason: '药丸内文字两态都是深色',
      );
    }
  });

  testWidgets('占位页文字按亮度取 text/tertiary', (WidgetTester tester) async {
    await _pumpDesign(tester, const PagePlaceholder(text: 'placeholder'));
    expect(
      tester.widget<Text>(find.text('placeholder')).style?.color,
      AppSemanticColors.light.textTertiary,
    );

    await _pumpDesign(
      tester,
      const PagePlaceholder(text: 'placeholder'),
      brightness: Brightness.dark,
    );
    expect(
      tester.widget<Text>(find.text('placeholder')).style?.color,
      AppSemanticColors.dark.textTertiary,
    );
  });

  testWidgets('Welcome 背景：Light 三层渐变，Dark 只有一层纯色', (WidgetTester tester) async {
    final Finder layers = find.descendant(
      of: find.byType(WelcomeBackground),
      matching: find.byType(DecoratedBox),
    );
    final Finder flat = find.descendant(
      of: find.byType(WelcomeBackground),
      matching: find.byType(ColoredBox),
    );

    await _pumpDesign(tester, const WelcomeBackground());
    expect(layers, findsNWidgets(3));
    expect(flat, findsNothing);

    await _pumpDesign(
      tester,
      const WelcomeBackground(),
      brightness: Brightness.dark,
    );
    expect(layers, findsNothing);
    expect(
      tester.widget<ColoredBox>(flat).color,
      AppSemanticColors.dark.bgCanvas,
    );
  });

  // ── A05 / A07 邮箱认证（同一个页面的两个状态） ─────────────────────────────

  testWidgets('A05 布局按设计稿：ribbon / 标题 / 输入框 / 提交按钮', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    expect(
      tester.getRect(find.byType(SetupRibbon)),
      const Rect.fromLTWH(20, 126, 362, 44),
    );
    expect(tester.getRect(find.text('Your account')).top, closeTo(256, 1));
    expect(find.text('Step 1 of 2'), findsOneWidget);

    // 输入框 362×56，右端提交箭头 40×40。
    expect(
      tester.getRect(find.byKey(EmailStep.boxKey)),
      const Rect.fromLTWH(20, 374, 362, 56),
    );
    expect(
      tester.getRect(find.byKey(EmailStep.submitKey)),
      const Rect.fromLTWH(334, 382, 40, 40),
    );
  });

  testWidgets('A05 校验账号后在同一页切到 A07，不跳新路由', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    await tester.enterText(find.byKey(EmailStep.inputKey), 'nope');
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.byKey(EmailStep.errorKey), findsOneWidget);
    expect(find.text('Enter a valid email or phone number'), findsOneWidget);
    expect(find.text('Verify code'), findsNothing);

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'riley.carter@gmail.com',
    );
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();

    expect(find.byType(EmailAuthPage), findsOneWidget);
    expect(find.text('Verify code'), findsOneWidget);
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.byKey(EmailStep.inputKey), findsNothing);
  });

  // ── 邮箱格式校验 ───────────────────────────────────────────────────────────

  test('邮箱校验：合法地址放行', () {
    const List<String> valid = <String>[
      'riley.carter@gmail.com',
      'a@b.co',
      'first+tag@sub.domain.co.uk',
      'user_name-1%x@example.io',
      '  padded@example.com  ', // 前后空格由 trim 处理
    ];
    for (final String value in valid) {
      expect(
        EmailValidator.check(value),
        EmailProblem.none,
        reason: '"$value" 应该通过',
      );
    }
  });

  test('邮箱校验：空值与乱输入都被拦住', () {
    expect(EmailValidator.check(''), EmailProblem.empty);
    expect(EmailValidator.check('   '), EmailProblem.empty);

    const List<String> invalid = <String>[
      'nope', // 没有 @
      '@example.com', // 本地段为空
      'a@', // 域名为空
      'a@b', // 没有顶级域
      'a@b.c', // 顶级域不足 2 位
      'a b@example.com', // 空格
      'a@@b.com', // 多个 @
      'a@b..com', // 连续点号
      '.a@b.com', // 本地段以点开头
      'a.@b.com', // 本地段以点结尾
      'a@-b.com', // 域名标签以 - 开头
      'a@b-.com', // 域名标签以 - 结尾
      'a@b.com.', // 结尾多一个点
      'a@b.c0m', // 顶级域含数字
      '中文@例子.com', // 非 ASCII
    ];
    for (final String value in invalid) {
      expect(
        EmailValidator.check(value),
        EmailProblem.invalid,
        reason: '"$value" 应该被拦下',
      );
    }
  });

  test('邮箱校验：超长地址按 SMTP 上限拒绝', () {
    final String longLocal = '${'a' * 65}@example.com';
    expect(EmailValidator.check(longLocal), EmailProblem.invalid);

    final String longTotal = 'a@${'b' * 250}.com';
    expect(EmailValidator.check(longTotal), EmailProblem.invalid);
  });

  testWidgets('A05 空输入提示「请输入邮箱或手机号」，重新输入后提示消失', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    // 什么都不填直接提交。
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email or phone'), findsOneWidget);
    expect(find.text('Verify code'), findsNothing);

    // 一开始输入就收起提示，不打扰打字。
    await tester.enterText(find.byKey(EmailStep.inputKey), 'r');
    await tester.pumpAndSettle();
    expect(find.byKey(EmailStep.errorKey), findsNothing);

    // 再提交仍然拦下。
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email or phone number'), findsOneWidget);
    expect(find.text('Verify code'), findsNothing);
  });

  testWidgets('A05 输入框会过滤空白字符', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    await tester.enterText(find.byKey(EmailStep.inputKey), 'a b c@example.com');
    await tester.pumpAndSettle();
    final TextField field = tester.widget<TextField>(
      find.byKey(EmailStep.inputKey),
    );
    expect(field.controller?.text, 'abc@example.com');
  });

  testWidgets('A07 六个验证码格子按设计稿 52×60 / 间距 10 排布', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));
    await _toVerify(tester);

    for (int i = 0; i < 6; i++) {
      final Rect box = tester.getRect(find.byKey(Key('auth_code_box_$i')));
      expect(box.left, closeTo(20 + i * 62, 0.5));
      expect(box.top, closeTo(394, 0.5));
      expect(box.width, closeTo(52, 0.5));
      expect(box.height, closeTo(60, 0.5));
    }
  });

  testWidgets('A07 固定验证码 999999 通过；错误码给出提示', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      EmailAuthPage(
        auth: await _auth(api: _FakeAuthApi(onboardingCompleted: false)),
      ),
    );
    await _toVerify(tester);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '123456');
    await tester.pumpAndSettle();
    expect(find.byKey(VerifyStep.errorKey), findsOneWidget);
    expect(find.byType(SetupPage), findsNothing);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '999999');
    await tester.pumpAndSettle();
    expect(find.byType(SetupPage), findsOneWidget);
    expect(find.text('About you'), findsOneWidget);
  });

  testWidgets('验证码登录后已完成引导的用户直接进主页面', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));
    await _toVerify(tester);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '999999');
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(SetupPage), findsNothing);
  });

  // ── A06 密码登录（邮箱 / 手机号 + 密码） ───────────────────────────────────

  test('登录标识校验：邮箱与手机号都接受', () {
    const List<String> valid = <String>[
      'riley.carter@gmail.com',
      '13800138000',
      '+86 138 0013 8000',
      '(415) 555-0132',
      '  riley@example.com  ',
    ];
    for (final String value in valid) {
      expect(
        LoginIdentifier.check(value),
        IdentifierProblem.none,
        reason: '"$value" 应该通过',
      );
    }

    expect(LoginIdentifier.check(''), IdentifierProblem.empty);
    expect(LoginIdentifier.check('   '), IdentifierProblem.empty);

    const List<String> invalid = <String>[
      'riley', // 既没有 @ 也不是手机号
      '123', // 位数不够
      '1234567890123456', // 超过 E.164 的 15 位
      'a@b', // 含 @ 就走邮箱规则，缺顶级域
      '+', // 只有国家码
    ];
    for (final String value in invalid) {
      expect(
        LoginIdentifier.check(value),
        IdentifierProblem.invalid,
        reason: '"$value" 应该被拦下',
      );
    }
  });

  testWidgets('A06 布局按设计稿：输入框 / 眼睛 / 提交 / 忘记密码', (WidgetTester tester) async {
    await _pumpDesign(tester, PasswordLoginPage(auth: await _auth()));

    expect(find.text('Welcome\nback'), findsOneWidget);
    expect(tester.getRect(find.text('Log in')).top, closeTo(192, 1));

    // 两个 362×56 胶囊输入框，间距 16；忘记密码紧接其后。
    expect(
      tester.getRect(find.byKey(PasswordLoginPage.identifierBoxKey)),
      const Rect.fromLTWH(20, 286, 362, 56),
    );
    expect(
      tester.getRect(find.byKey(PasswordLoginPage.passwordBoxKey)),
      const Rect.fromLTWH(20, 358, 362, 56),
    );
    expect(
      tester.getRect(find.byKey(PasswordLoginPage.submitKey)),
      const Rect.fromLTWH(330, 366, 40, 40),
    );
    expect(
      tester.getRect(find.byKey(PasswordLoginPage.passwordToggleKey)).center.dx,
      closeTo(306, 0.5),
    );
    expect(
      tester.getRect(find.byKey(PasswordLoginPage.forgotKey)).top,
      closeTo(430, 0.5),
    );
    expect(
      tester.getRect(find.byKey(PasswordLoginPage.backToCodeKey)),
      const Rect.fromLTWH(20, 772, 362, 56),
    );
  });

  // 之前邮箱/手机号框只有 Padding 包着 TextField，isDense 会把文字顶到
  // 56 高盒子的上边缘（真机上看就是输入框内容往上跑）；密码框有 Row 居中
  // 所以正常。两个框的文字中心都要和盒子中心对齐。
  testWidgets('A06 输入框文字垂直居中', (WidgetTester tester) async {
    await _pumpDesign(tester, PasswordLoginPage(auth: await _auth()));

    for (final (Key box, String hint) in <(Key, String)>[
      (PasswordLoginPage.identifierBoxKey, 'Email or phone'),
      (PasswordLoginPage.passwordBoxKey, 'Password'),
    ]) {
      final Rect boxRect = tester.getRect(find.byKey(box));
      final Rect textRect = tester.getRect(find.text(hint));
      expect(
        textRect.center.dy,
        closeTo(boxRect.center.dy, 1),
        reason: '$hint 没有在输入框里垂直居中',
      );
    }
  });

  testWidgets('A05 的密码入口带着邮箱进 A06，也能返回验证码流程', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    expect(find.text('Use password instead'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(EmailStep.usePasswordKey)).left,
      closeTo(20, 0.5),
    );

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'riley.carter@gmail.com',
    );
    await tester.tap(find.byKey(EmailStep.usePasswordKey));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordLoginPage), findsOneWidget);
    final TextField identifier = tester.widget<TextField>(
      find.byKey(PasswordLoginPage.identifierInputKey),
    );
    expect(identifier.controller?.text, 'riley.carter@gmail.com');

    await tester.tap(find.byKey(PasswordLoginPage.backToCodeKey));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordLoginPage), findsNothing);
    expect(find.byType(EmailAuthPage), findsOneWidget);
  });

  testWidgets('A05 提供忘记密码入口，未登录也能进重置流程', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    await tester.enterText(
      find.byKey(EmailStep.inputKey),
      'riley.carter@gmail.com',
    );
    await tester.tap(find.byKey(EmailStep.forgotKey));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordSheet), findsOneWidget);
    // 邮箱 / 短信二选一，两条路都在。
    expect(find.byKey(ForgotPasswordSheet.emailChannelKey), findsOneWidget);
    expect(find.byKey(ForgotPasswordSheet.smsChannelKey), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(ForgotPasswordSheet.inputKey))
          .controller
          ?.text,
      'riley.carter@gmail.com',
    );
  });

  testWidgets('A06 空值 / 格式错误分别提示，手机号 + 密码可以登录', (WidgetTester tester) async {
    final AuthRepository auth = await _auth();
    await _pumpDesign(tester, PasswordLoginPage(auth: auth));

    await tester.tap(find.byKey(PasswordLoginPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email or phone'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);

    await tester.enterText(
      find.byKey(PasswordLoginPage.identifierInputKey),
      'nope',
    );
    await tester.enterText(
      find.byKey(PasswordLoginPage.passwordInputKey),
      '123',
    );
    await tester.tap(find.byKey(PasswordLoginPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email or phone number'), findsOneWidget);
    expect(find.text('Enter your password'), findsNothing);

    await tester.enterText(
      find.byKey(PasswordLoginPage.identifierInputKey),
      '138 0013 8000',
    );
    await tester.enterText(
      find.byKey(PasswordLoginPage.passwordInputKey),
      'secret1',
    );
    await tester.tap(find.byKey(PasswordLoginPage.submitKey));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(auth.isSignedIn, isTrue);
  });

  testWidgets('A06 密码可切换明文；忘记密码弹层校验后发送', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      PasswordLoginPage(
        auth: await _auth(),
        initialIdentifier: 'riley.carter@gmail.com',
      ),
    );

    TextField passwordField() => tester.widget<TextField>(
      find.byKey(PasswordLoginPage.passwordInputKey),
    );
    expect(passwordField().obscureText, isTrue);
    await tester.tap(find.byKey(PasswordLoginPage.passwordToggleKey));
    await tester.pumpAndSettle();
    expect(passwordField().obscureText, isFalse);

    await tester.tap(find.byKey(PasswordLoginPage.forgotKey));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordSheet), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(ForgotPasswordSheet.inputKey))
          .controller
          ?.text,
      'riley.carter@gmail.com',
    );

    await tester.enterText(find.byKey(ForgotPasswordSheet.inputKey), 'nope');
    await tester.tap(find.byKey(ForgotPasswordSheet.sendKey));
    await tester.pumpAndSettle();
    expect(find.byKey(ForgotPasswordSheet.errorKey), findsOneWidget);

    await tester.enterText(
      find.byKey(ForgotPasswordSheet.inputKey),
      'riley.carter@gmail.com',
    );
    await tester.tap(find.byKey(ForgotPasswordSheet.sendKey));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordSheet), findsNothing);
    expect(find.byType(ResetPasswordPage), findsOneWidget);
    expect(find.text('Code sent to riley.carter@gmail.com'), findsOneWidget);
  });

  // ── 引导：身份 + A08–A11 四个 Tab（同一个页面） ─────────────────────────────

  testWidgets('引导页五个 Tab，ribbon 切换并更新进度', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));

    expect(find.text('About you'), findsOneWidget);
    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(
      tester.getRect(find.byType(SetupRibbon)),
      const Rect.fromLTWH(20, 126, 362, 44),
    );
    expect(
      tester.getRect(find.byType(SetupButton)),
      const Rect.fromLTWH(20, 772, 362, 56),
    );

    await tester.tap(find.text('Focus'));
    await tester.pumpAndSettle();
    expect(find.text('Focus areas'), findsOneWidget);
    expect(find.text('Step 2 of 5'), findsOneWidget);

    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();
    expect(find.text('Work hours'), findsOneWidget);
    expect(find.text('Step 3 of 5'), findsOneWidget);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Step 4 of 5'), findsOneWidget);
    expect(find.text('Phone calendar'), findsOneWidget);

    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(find.byType(SetupButton), findsNWidgets(2));
  });

  testWidgets('A08 宫格按设计稿：卡片 175×64、行列间距 12', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Focus'));
    await tester.pumpAndSettle();

    final Rect first = tester.getRect(find.byKey(const Key('setup_focus_0')));
    expect(first.left, closeTo(20, 0.5));
    expect(first.top, closeTo(350, 0.5));
    expect(first.width, closeTo(175, 0.5));
    expect(first.height, closeTo(64, 0.5));

    // 同一行右侧卡片：左 = 20 + 175 + 12 间距。
    final Rect right = tester.getRect(find.byKey(const Key('setup_focus_1')));
    expect(right.left, closeTo(207, 0.5));

    // 第二行：上 = 350 + 64 + 12，间距不再被拉伸。
    final Rect second = tester.getRect(find.byKey(const Key('setup_focus_2')));
    expect(second.top, closeTo(426, 0.5));

    // 最后一行底部 578 + 64 = 642，仍在内容区（350–720）内。
    final Rect last = tester.getRect(find.byKey(const Key('setup_focus_7')));
    expect(last.top, closeTo(578, 0.5));
  });

  testWidgets('A09 时间抽屉是 iOS 风格双滚轮：小时 / 分钟，滚完点完成回写', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();

    expect(find.text('9:00 AM'), findsOneWidget);
    expect(find.text('6:00 PM'), findsOneWidget);

    await tester.tap(find.byKey(const Key('setup_time_start')));
    await tester.pumpAndSettle();

    expect(find.byKey(TimePickerSheet.sheetKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.hourKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.minuteKey), findsOneWidget);
    // 英文是 12 小时制，多一列 AM / PM。
    expect(find.byKey(TimePickerSheet.periodKey), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('PM'), findsOneWidget);

    // 小时滚一格：09 → 10，右侧胶囊实时更新，卡片还没变。
    await tester.drag(
      find.byKey(TimePickerSheet.hourKey),
      const Offset(0, -TimePickerSheet.itemExtent),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(TimePickerSheet.valueKey)).data,
      '10:00 AM',
    );
    expect(find.text('9:00 AM'), findsOneWidget);

    // 分钟滚两格：00 → 02。
    await tester.drag(
      find.byKey(TimePickerSheet.minuteKey),
      const Offset(0, -TimePickerSheet.itemExtent * 2),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(TimePickerSheet.valueKey)).data,
      '10:02 AM',
    );

    await tester.tap(find.byKey(TimePickerSheet.confirmKey));
    await tester.pumpAndSettle();
    expect(find.byKey(TimePickerSheet.sheetKey), findsNothing);
    expect(find.text('10:02 AM'), findsOneWidget);
  });

  testWidgets('A09 中文环境滚轮是 24 小时制，没有上午 / 下午列', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      SetupPage(auth: await _auth()),
      locale: const Locale('zh'),
    );
    await tester.tap(find.text('时段'));
    await tester.pumpAndSettle();

    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('setup_time_end')));
    await tester.pumpAndSettle();
    expect(find.byKey(TimePickerSheet.hourKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.minuteKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.periodKey), findsNothing);

    // 18 点往上滚两格 → 20 点。
    await tester.drag(
      find.byKey(TimePickerSheet.hourKey),
      const Offset(0, -TimePickerSheet.itemExtent * 2),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(TimePickerSheet.valueKey)).data,
      '20:00',
    );

    await tester.tap(find.byKey(TimePickerSheet.confirmKey));
    await tester.pumpAndSettle();
    expect(find.text('20:00'), findsOneWidget);
  });

  testWidgets('A09 点遮罩取消不会改值', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('setup_time_start')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(TimePickerSheet.hourKey),
      const Offset(0, -TimePickerSheet.itemExtent * 3),
    );
    await tester.pumpAndSettle();

    // 点抽屉上方的遮罩关闭。
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(find.byKey(TimePickerSheet.sheetKey), findsNothing);
    expect(find.text('9:00 AM'), findsOneWidget);
  });

  testWidgets('A09 三行时段在非设计比例屏幕上也不会被内容区裁掉', (WidgetTester tester) async {
    // 真机 384 × 853：y 缩放 0.976，内容区按 y() 缩小、Tab 内容按固定像素排版，
    // 之前固定 370 高的内容区会把第三行（晚上）的底边裁掉。
    await _pumpDesign(
      tester,
      SetupPage(auth: await _auth()),
      size: const Size(384, 853),
    );
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();

    final Rect area = tester.getRect(find.byKey(const Key('setup_content')));
    final Rect button = tester.getRect(find.byType(SetupButton));
    // 内容区一直延伸到按钮上方，不再写死 370。
    expect(area.bottom, lessThanOrEqualTo(button.top));

    for (int i = 0; i < 3; i++) {
      final Rect row = tester.getRect(find.byKey(Key('setup_period_$i')));
      expect(
        row.bottom,
        lessThanOrEqualTo(area.bottom),
        reason: '第 ${i + 1} 行时段被内容区裁掉了',
      );
    }
  });

  testWidgets('A11 两个底部动作分别在 726 / 788', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();

    final Finder buttons = find.byType(SetupButton);
    expect(
      tester.getRect(buttons.at(0)),
      const Rect.fromLTWH(20, 726, 362, 56),
    );
    expect(
      tester.getRect(buttons.at(1)),
      const Rect.fromLTWH(20, 788, 362, 44),
    );
  });

  testWidgets('A11 开启通知会调用系统通知权限，然后进入主页面', (WidgetTester tester) async {
    const MethodChannel channel = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          if (call.method == 'requestPermissions') {
            // notification → granted
            return <int, int>{Permission.notification.value: 1};
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final AuthRepository auth = await _auth(
      api: _FakeAuthApi(onboardingCompleted: false),
    );
    await _signIn(auth);
    await _pumpDesign(tester, SetupPage(auth: auth));
    await _fillIdentity(tester);
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    final MethodCall request = calls.firstWhere(
      (MethodCall call) => call.method == 'requestPermissions',
    );
    expect(
      (request.arguments as List<Object?>).contains(
        Permission.notification.value,
      ),
      isTrue,
    );
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('引导页 Skip 进主页面但不标记完成', (WidgetTester tester) async {
    final _FakeAuthApi api = _FakeAuthApi(onboardingCompleted: false);
    final AuthRepository auth = await _auth(api: api);
    await _signIn(auth);
    expect(auth.needsOnboarding, isTrue);

    await _pumpDesign(tester, SetupPage(auth: auth));
    await tester.tap(find.byKey(const Key('setup_skip')));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(auth.onboardingCompleted, isFalse);
    expect(api.onboardingCompleted, isFalse);
  });

  // ── 串联与中英文 ───────────────────────────────────────────────────────────

  testWidgets('Welcome 的邮箱按钮进入 A05 账号认证页，不再直接进主页面', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, WelcomePage(auth: await _auth()));
    await tester.tap(find.text('Continue with email or phone'));
    await tester.pumpAndSettle();

    expect(find.byType(EmailAuthPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('中文环境：账号认证与五 Tab 引导文案全为中文', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      EmailAuthPage(auth: await _auth()),
      locale: const Locale('zh'),
    );
    expect(find.text('你的账号'), findsOneWidget);
    expect(find.text('第 1 步，共 2 步'), findsOneWidget);
    expect(find.text('账号'), findsOneWidget);
    expect(find.text('验证'), findsOneWidget);

    await _pumpDesign(
      tester,
      SetupPage(auth: await _auth()),
      locale: const Locale('zh'),
    );
    expect(find.text('关于你'), findsOneWidget);
    expect(find.text('第 1 步，共 5 步'), findsOneWidget);
    expect(find.text('你'), findsOneWidget);
    expect(find.text('专注'), findsOneWidget);
    expect(find.text('时段'), findsOneWidget);
    expect(find.text('日历'), findsOneWidget);
    expect(find.text('提醒'), findsOneWidget);
    expect(find.text('继续'), findsOneWidget);
  });

  // ── B · Today：B01 单视图 / B04 手势 / B06 空态 ────────────────────────────

  testWidgets('B01 单视图：区块、文案、示例任务齐全，没有 B02 的控件', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage());

    expect(find.byType(TodayTitleRow), findsOneWidget);
    expect(find.byType(DayRibbon), findsOneWidget);
    expect(find.byType(TaskCard), findsWidgets);
    expect(find.byType(SwipeableTaskCard), findsWidgets);

    expect(_laterCount('4 tasks'), findsOneWidget);

    for (final String text in const <String>[
      'Today',
      '3/9',
      'done',
      'Your day',
      'free',
      'Daily focus',
      'that move the day',
      'Edit',
      'Later today',
      'Draft Q4 launch brief',
      'Review homepage copy',
      'Book dentist checkup',
      'Send invoice to Northwind',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '缺少 B01 文案：$text');
    }

    // 删掉 B02 后不该出现的东西：双视图切换、时段分组、次要按钮。
    for (final String text in const <String>[
      'Plan',
      'List',
      'Morning',
      'Afternoon',
      'Just show my list',
    ]) {
      expect(find.text(text), findsNothing, reason: 'B02 控件不该出现：$text');
    }
  });

  test('B03 单按钮文案改为 Start my day（去掉 Just show my list 后）', () {
    expect(AppStrings(const Locale('en')).morningBriefPrimary, 'Start my day');
    expect(AppStrings(const Locale('zh')).morningBriefPrimary, '开始我的一天');
  });

  testWidgets('B01 中英文案一一切换', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage(), locale: const Locale('zh'));
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('你的一天'), findsOneWidget);
    expect(find.text('今天稍后'), findsOneWidget);
    expect(find.text('4 项'), findsOneWidget);
    expect(find.text('起草 Q4 发布简报'), findsOneWidget);
    expect(find.text('3/9'), findsOneWidget);
    // 每张滑动卡的 Done 动作中文也叫「完成」，进度胶囊要限定在标题行内数。
    expect(
      find.descendant(
        of: find.byType(TodayTitleRow),
        matching: find.text('完成'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Ask 作为产品术语，中文界面也保持英文', (WidgetTester tester) async {
    expect(const AppStrings(Locale('en')).askLabel, 'Ask');
    expect(const AppStrings(Locale('zh')).askLabel, 'Ask');

    // AI 入口只对内测分组开放，普通账号看不到 Ask。
    await _pumpDesign(tester, const TodayPage(), locale: const Locale('zh'));
    expect(find.text('Ask'), findsNothing);

    await _pumpDesign(
      tester,
      const TodayPage(),
      locale: const Locale('zh'),
      auth: await _betaAuth(),
    );
    expect(find.text('Ask'), findsOneWidget);
    expect(find.text('问一问'), findsNothing);
  });

  testWidgets('勾选任务后进度与 Later 计数联动，标题加删除线', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage());
    expect(find.text('3/9'), findsOneWidget);
    expect(_laterCount('4 tasks'), findsOneWidget);

    await tester.tap(find.byKey(const Key('today_check_draft_q4')));
    await tester.pumpAndSettle();
    expect(find.text('4/9'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Draft Q4 launch brief')).style?.decoration,
      TextDecoration.lineThrough,
    );

    await tester.tap(find.byKey(const Key('today_check_send_invoice')));
    await tester.pumpAndSettle();
    expect(find.text('5/9'), findsOneWidget);
    // Day Ribbon 图例里也有「3 tasks」，所以只数 Later 区块头里的计数。
    expect(_laterCount('3 tasks'), findsOneWidget);
  });

  testWidgets('B04 右滑完成、左滑展开改期/删除动作', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage());
    const Key card = ValueKey<String>('draft_q4');
    expect(_swipeOffset(tester, card), 0);

    await tester.drag(find.byKey(card), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(_swipeOffset(tester, card), 0, reason: '完成动作后回弹归位');
    expect(find.text('4/9'), findsOneWidget);

    // 再右滑一次取消完成，回到 3/9；然后左滑展开 152 宽动作区。
    await tester.drag(find.byKey(card), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(find.text('3/9'), findsOneWidget);

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(_swipeOffset(tester, card), closeTo(-152, 0.5));
    // 每张卡都有这两个动作，只检查当前展开的这一张。
    expect(
      find.descendant(of: find.byKey(card), matching: find.text('Tomorrow')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(card), matching: find.text('Delete')),
      findsOneWidget,
    );
  });

  testWidgets('左滑动作会改期或删除任务，任务从 Today 消失', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage());
    const Key card = ValueKey<String>('draft_q4');

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byKey(card), matching: find.text('Delete')),
    );
    await tester.pumpAndSettle();
    // 删除现在要先过 M02 规格的二次确认。
    expect(find.text('Delete this task?'), findsOneWidget);
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();

    expect(find.text('Draft Q4 launch brief'), findsNothing);
    expect(find.text('3/8'), findsOneWidget, reason: '删掉一条未完成任务');
    expect(_laterCount('4 tasks'), findsOneWidget);
  });

  testWidgets('B06 空态：无任务时显示，与星期无关，没有进度胶囊', (WidgetTester tester) async {
    final int hour = DateTime.now().hour;
    final String greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    await _pumpDesign(tester, const TodayPage(initialTasks: <TodayTask>[]));

    expect(find.byType(TodayEmptyState), findsOneWidget);
    expect(find.text(greeting), findsOneWidget);
    expect(
      find.textContaining('${DateTime.now().year}'),
      findsWidgets,
      reason: '空态使用真实日期，不再显示占位的 11 月 10 日',
    );
    expect(find.text('Welcome, Riley'), findsNothing);
    expect(find.text('A clear page to start'), findsOneWidget);
    expect(find.text('Your first task'), findsOneWidget);
    expect(find.text('Plan the week'), findsOneWidget);
    expect(find.text('3/9'), findsNothing);
    expect(find.text('done'), findsNothing);
    // 设计稿原写 Docket，产品名统一为 Anchor。
    expect(find.textContaining('Docket'), findsNothing);
  });

  testWidgets('B06 空态的通知铃铛也能打开通知中心', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage(initialTasks: <TodayTask>[]));

    await tester.tap(find.byKey(TodayHeader.notificationsKey));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsCenterPage), findsOneWidget);
  });

  testWidgets('B06 点加号添加第一条任务，回到 B01 视图', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage(initialTasks: <TodayTask>[]));

    await tester.tap(find.byKey(const Key('today_empty_add')));
    await tester.pumpAndSettle();
    expect(find.byType(TodayEmptyState), findsNothing);
    expect(find.text('0/1'), findsOneWidget);
    expect(_laterCount('1 task'), findsOneWidget);
    expect(find.text('Your first task'), findsOneWidget);
  });

  testWidgets('B06 点建议 chip 直接把建议变成任务', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage(initialTasks: <TodayTask>[]));

    await tester.tap(find.text('Call mom'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayEmptyState), findsNothing);
    expect(find.text('0/1'), findsOneWidget);
    expect(_laterCount('1 task'), findsOneWidget);
    expect(find.text('Call mom'), findsOneWidget, reason: 'chip 文案成为任务标题');
  });

  testWidgets('Today 页面 Light / Dark 都取语义色，黄底文字不反色', (
    WidgetTester tester,
  ) async {
    for (final Brightness brightness in Brightness.values) {
      await _pumpDesign(tester, const TodayPage(), brightness: brightness);
      final AppSemanticColors expected = brightness == Brightness.dark
          ? AppSemanticColors.dark
          : AppSemanticColors.light;

      final Container card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(TaskCard).first,
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (card.decoration! as BoxDecoration).color,
        expected.bgSurface,
        reason: '任务卡底随主题取 bg/surface',
      );
      expect(
        tester.widget<Text>(find.text('Draft Q4 launch brief')).style?.color,
        expected.highlightOnMarker,
        reason: '黄底文字两态都是 ink，不随主题反色',
      );
    }
  });

  // ── 删除二次确认（沿用 M02 Sync error 的对话框规格） ────────────────────

  testWidgets('B04 点 Delete 先弹确认框，取消后任务仍在且卡片回弹', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage());
    const Key card = ValueKey<String>('draft_q4');

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byKey(card), matching: find.text('Delete')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AnchorDialog), findsOneWidget);
    expect(find.text('Delete this task?'), findsOneWidget);
    expect(find.textContaining('will be removed from today'), findsOneWidget);
    expect(find.text('Delete task'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // 主按钮沿用 B04 Delete 的 bg/danger，不是默认 ink。
    final GestureDetector primary = tester.widget<GestureDetector>(
      find.byKey(AnchorDialog.primaryKey),
    );
    expect(
      ((primary.child! as Container).decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgDanger,
    );

    await tester.tap(find.byKey(AnchorDialog.secondaryKey));
    await tester.pumpAndSettle();
    expect(find.byType(AnchorDialog), findsNothing);
    expect(find.text('Draft Q4 launch brief'), findsOneWidget);
    expect(find.text('3/9'), findsOneWidget, reason: '取消不删除');
    expect(_swipeOffset(tester, card), 0, reason: '取消后卡片回弹归位');
  });

  testWidgets('删除确认框中文文案随语言切换', (WidgetTester tester) async {
    await _pumpDesign(tester, const TodayPage(), locale: const Locale('zh'));
    const Key card = ValueKey<String>('draft_q4');

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byKey(card), matching: find.text('删除')),
    );
    await tester.pumpAndSettle();

    expect(find.text('删除这个任务？'), findsOneWidget);
    expect(find.textContaining('会从今天移除'), findsOneWidget);
    expect(find.text('删除任务'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
  });

  // ── B03 早间简报 ────────────────────────────────────────────────────────

  MorningBriefData briefData() => const MorningBriefData(
    dateTimeLabel: 'Wednesday, Nov 12 · 7:45 AM',
    headline: '9 tasks today, 2 of them overdue.',
    startTask: TodayTask(
      id: 'brief-start',
      titleKey: 'draft_q4',
      group: TodayGroup.top3,
      project: TodayProject.q4Launch,
      priority: TodayPriority.p1,
      time: TimeOfDay(hour: 9, minute: 30),
    ),
    overdueCount: 2,
    remainingCount: 7,
    focusStreak: 12,
  );

  AllDoneData allDoneData() => const AllDoneData(
    completedTitles: <String>[
      'Draft Q4 launch brief',
      'Review homepage copy',
      'Book dentist checkup',
    ],
    total: 9,
    focusMinutes: 130,
    topThreeDone: 3,
    topThreeTotal: 3,
    streak: 12,
    tomorrowCount: 6,
    tomorrowFirst: 'Team retro',
  );

  EveningReviewData eveningData() => const EveningReviewData(
    timeLabel: '6:40 PM',
    wins: <String>[
      'Draft Q4 launch brief',
      'Review homepage copy',
      'Book dentist checkup',
    ],
    doneCount: 7,
    carry: <CarryTaskItem>[
      CarryTaskItem(
        id: 'send_invoice',
        title: 'Send invoice to Northwind',
        detail: 'Studio · P2',
      ),
      CarryTaskItem(
        id: 'pay_electricity',
        title: 'Pay electricity bill',
        detail: 'Home · Due Nov 15',
      ),
    ],
    leftCount: 2,
    tomorrow: <TomorrowPickItem>[
      TomorrowPickItem(
        id: 'retro',
        title: 'Team retro',
        detail: 'Studio · 10:00 AM',
      ),
      TomorrowPickItem(
        id: 'send_invoice',
        title: 'Send invoice to Northwind',
        detail: 'Studio · P2',
      ),
      TomorrowPickItem(
        id: 'pay_electricity',
        title: 'Pay electricity bill',
        detail: 'Home · Due Nov 15',
      ),
      TomorrowPickItem(
        id: 'extra',
        title: 'Stretch for 10 minutes',
        detail: 'Health',
      ),
    ],
    focusMinutes: 130,
    topThreeDone: 3,
    topThreeTotal: 3,
    streak: 12,
  );

  testWidgets('B03 早间简报结构齐全，只剩一颗 Start my day 主按钮', (
    WidgetTester tester,
  ) async {
    bool started = false;
    await _pumpDesign(
      tester,
      MorningBriefPage(data: briefData(), onStart: () => started = true),
    );

    expect(find.text('Morning brief'), findsOneWidget);
    expect(find.text('Wednesday, Nov 12 · 7:45 AM'), findsOneWidget);
    expect(find.text('9 tasks today, 2 of them overdue.'), findsOneWidget);
    expect(find.text('Start with'), findsOneWidget);
    expect(find.textContaining('top priority'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Focus streak'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Start my day'), findsOneWidget);
    expect(find.text('Just show my list'), findsNothing);
    expect(find.text('Plan my day'), findsNothing);

    await tester.tap(find.byKey(MorningBriefPage.primaryKey));
    await tester.pumpAndSettle();
    expect(started, isTrue);
  });

  testWidgets('B03 中文与深色：文案切换，主按钮随主题反色', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      MorningBriefPage(data: briefData()),
      locale: const Locale('zh'),
      brightness: Brightness.dark,
    );
    expect(find.text('早间简报'), findsOneWidget);
    expect(find.text('开始我的一天'), findsOneWidget);

    final Container button = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(MorningBriefPage.primaryKey),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (button.decoration! as BoxDecoration).color,
      AppSemanticColors.dark.bgPrimary,
      reason: 'B03 Dark 版主按钮是白底黑字',
    );
  });

  // ── B05 逾期重排 sheet ──────────────────────────────────────────────────

  testWidgets('B05 逾期重排：两条逾期任务、四个目标 chip、两颗动作按钮', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      const AnchorSheet(
        height: 520,
        child: OverdueRescheduleSheet(
          strings: AppStrings(Locale('en')),
          tasks: <OverdueTaskItem>[
            OverdueTaskItem(
              id: 'renew_parking',
              title: 'Renew parking permit',
              daysLate: 1,
              projectName: 'Home',
              minutes: 10,
            ),
            OverdueTaskItem(
              id: 'reply_jonah',
              title: 'Reply to Jonah about Friday',
              daysLate: 3,
              projectName: 'Personal',
              minutes: 5,
            ),
          ],
        ),
      ),
    );

    expect(find.byType(OverdueRescheduleSheet), findsOneWidget);
    expect(find.text('2 tasks are overdue'), findsOneWidget);
    expect(
      find.text('Fit them into an upcoming day before the list grows.'),
      findsOneWidget,
    );
    expect(find.text('Renew parking permit'), findsOneWidget);
    expect(find.text('Reply to Jonah about Friday'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('3 days ago'), findsOneWidget);
    expect(find.text('Move to'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('This weekend'), findsOneWidget);
    expect(find.text('Pick a date'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.text('Move 2 to Today'), findsOneWidget);

    expect(
      tester
          .widget<AnchorChoiceChip>(
            find.ancestor(
              of: find.text('Today'),
              matching: find.byType(AnchorChoiceChip),
            ),
          )
          .selected,
      isTrue,
      reason: '默认选中 Today',
    );

    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AnchorChoiceChip>(
            find.ancestor(
              of: find.text('Tomorrow'),
              matching: find.byType(AnchorChoiceChip),
            ),
          )
          .selected,
      isTrue,
    );
    expect(find.text('Move 2 to Tomorrow'), findsOneWidget);
  });

  // ── B07 全部完成 ────────────────────────────────────────────────────────

  testWidgets('B07 全完成：9/9 徽标、统计卡、明天预览、两个动作', (WidgetTester tester) async {
    await _pumpDesign(tester, AllDonePage(data: allDoneData()));

    expect(find.text('9/9'), findsOneWidget);
    expect(find.text('All 9 done.'), findsOneWidget);
    expect(find.textContaining('Your list is clear'), findsOneWidget);
    expect(find.text('130 min'), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Daily focus'), findsOneWidget);
    expect(find.text('Streak · days'), findsOneWidget);
    expect(find.text('Tomorrow has 6 tasks'), findsOneWidget);
    expect(find.text('First up: Team retro'), findsOneWidget);
    expect(find.text('Start evening review'), findsOneWidget);
    expect(find.text('Plan tomorrow'), findsOneWidget);
  });

  testWidgets('B07 主按钮与次按钮分别回调', (WidgetTester tester) async {
    bool review = false;
    bool tomorrow = false;
    await _pumpDesign(
      tester,
      AllDonePage(
        data: allDoneData(),
        onStartReview: () => review = true,
        onPlanTomorrow: () => tomorrow = true,
      ),
    );

    await tester.tap(find.byKey(AllDonePage.primaryKey));
    await tester.pumpAndSettle();
    expect(review, isTrue);
    expect(tomorrow, isFalse);

    await tester.tap(find.byKey(AllDonePage.secondaryKey));
    await tester.pumpAndSettle();
    expect(tomorrow, isTrue);
  });

  // ── B08 晚间回顾 3 步 ───────────────────────────────────────────────────

  testWidgets('B08 第 1 步严格照稿：进度条 / 情绪四选 / Wins / Carry 开关', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EveningReviewPage(data: eveningData()));

    expect(find.byType(FlowStepBar), findsOneWidget);
    expect(find.text('Evening review'), findsOneWidget);
    expect(find.text('6:40 PM'), findsOneWidget);
    expect(find.text('How did today feel?'), findsOneWidget);
    for (final String mood in const <String>[
      'Rough',
      'Okay',
      'Good',
      'Great',
    ]) {
      expect(find.text(mood), findsOneWidget);
    }

    final Container goodTile = tester.widget<Container>(
      find
          .ancestor(of: find.text('Good'), matching: find.byType(Container))
          .first,
    );
    expect(
      (goodTile.decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgPrimary,
    );

    expect(find.text('Wins'), findsOneWidget);
    expect(find.text('7 done'), findsOneWidget);
    expect(find.text('Carry to tomorrow'), findsOneWidget);
    expect(find.text('2 left'), findsOneWidget);
    expect(find.text('Send invoice to Northwind'), findsOneWidget);
    expect(find.text('Pay electricity bill'), findsOneWidget);
    expect(find.text('Studio · P2'), findsOneWidget);
    expect(find.text('Home · Due Nov 15'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Next: tomorrow'), findsOneWidget);

    await tester.tap(find.text('Great'));
    await tester.pumpAndSettle();
    final Container greatTile = tester.widget<Container>(
      find
          .ancestor(of: find.text('Great'), matching: find.byType(Container))
          .first,
    );
    expect(
      (greatTile.decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgPrimary,
    );
  });

  testWidgets('B08 三步流程：Next 前进、Back 后退，Step 2/3 是同一套设计延展', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EveningReviewPage(data: eveningData()));
    expect(find.byKey(const Key('evening_step_0')), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.nextKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_1')), findsOneWidget);
    expect(find.text('What comes first tomorrow?'), findsOneWidget);
    expect(find.text('Team retro'), findsOneWidget);
    expect(find.text('Tomorrow has 4 tasks'), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.nextKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_2')), findsOneWidget);
    expect(find.text("That's a wrap for today."), findsOneWidget);
    expect(find.text('130 min'), findsOneWidget);
    expect(find.text('Close the day'), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.backKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_1')), findsOneWidget);
  });

  testWidgets('B08 中文与深色：文案切换、步骤条取当前主题色', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      EveningReviewPage(data: eveningData()),
      locale: const Locale('zh'),
      brightness: Brightness.dark,
    );
    expect(find.text('晚间回顾'), findsOneWidget);
    expect(find.text('今天感觉怎么样？'), findsOneWidget);
    expect(find.text('成果'), findsOneWidget);
    expect(find.text('顺延到明天'), findsOneWidget);
    expect(find.text('下一步：明天'), findsOneWidget);
    expect(find.text('返回'), findsOneWidget);
  });

  // ── Today 场景入口 ──────────────────────────────────────────────────────

  testWidgets('B01 全部完成时出现场景入口，点击进入 B07', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      const TodayPage(
        initialTasks: <TodayTask>[
          TodayTask(
            id: 'done-a',
            titleKey: 'draft_q4',
            group: TodayGroup.top3,
            project: TodayProject.q4Launch,
            done: true,
          ),
          TodayTask(
            id: 'done-b',
            titleKey: 'review_homepage',
            group: TodayGroup.later,
            project: TodayProject.studio,
            done: true,
          ),
        ],
      ),
    );

    expect(find.byKey(const Key('today_all_done_entry')), findsOneWidget);
    expect(find.text('All done for today'), findsOneWidget);

    await tester.tap(find.byKey(const Key('today_all_done_entry')));
    await tester.pumpAndSettle();
    expect(find.byType(AllDonePage), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
  });

  // ── L · Profile, Settings & Pro（node 2008:13 / 2044:14273） ───────────────

  testWidgets('B01 点头像进入 L01 Profile，返回回到 Today', (tester) async {
    await _pumpDesign(
      tester,
      const TodayPage(),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );

    expect(find.byType(ProfilePage), findsNothing);
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Riley Carter'), findsOneWidget);

    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('L01 Profile：统计卡、HostBox Pro 横幅与两组入口齐全，无 Docket', (tester) async {
    await _pumpDesign(
      tester,
      const ProfilePage(),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );

    for (final String text in const <String>[
      'Riley Carter',
      'riley.carter@gmail.com',
      '1,204',
      'Tasks done',
      '11',
      'Day streak',
      '86h',
      'Focus',
      'HostBox Pro',
      'One-time purchase, every non-AI feature forever',
      'Redeem',
      'Planning',
      'Work hours, morning brief',
      'Goals',
      'Focus, weekly goals',
      'Insights',
      'Shared projects',
      'Help and feedback',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '缺少 L01 文案：$text');
    }
    expect(find.textContaining('Docket'), findsNothing);
    // L 分区都是无 Tab Bar 的全屏页。
    expect(find.byType(AnchorTabBar), findsNothing);
  });

  testWidgets('L01 → L02 → L03 / L04 / L05 跳转与返回链正确', (tester) async {
    await _pumpDesign(
      tester,
      const ProfilePage(),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );

    await tester.tap(find.byKey(ProfilePage.settingsGearKey));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    final Map<Key, Type> rows = <Key, Type>{
      SettingsPage.appearanceRowKey: AppearancePage,
      SettingsPage.notificationsRowKey: NotificationsPage,
    };
    for (final MapEntry<Key, Type> entry in rows.entries) {
      await tester.tap(find.byKey(entry.key));
      await tester.pumpAndSettle();
      expect(
        find.byType(entry.value),
        findsOneWidget,
        reason: '${entry.key} 没打开 ${entry.value}',
      );
      await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
    }

    // L02 返回 L01，L01 再返回出发页。
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
  });

  // L01 的五个入口都要能进：头像 → 个人信息、Planning → Settings 的 PLANNING
  // 分组、Goals → E06、Shared projects → D03、Help and feedback → 意见反馈。
  testWidgets('L01 头像 / 规划 / 目标 / 共享项目 / 帮助与反馈都能进入对应页面', (tester) async {
    await _pumpDesign(
      tester,
      const ProfilePage(),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );

    await tester.tap(find.byKey(ProfilePage.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalInfoPage), findsOneWidget);
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);

    // 规划不是「进 Settings 顶部」，落地后直接滚到 Work hours / Morning brief。
    await tester.tap(find.byKey(ProfilePage.planningRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final ScrollableState settingsScroll = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(SettingsPage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(
      settingsScroll.position.pixels,
      greaterThan(0),
      reason: 'Planning 应滚到 PLANNING 分组',
    );
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Goals'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.byType(PlanWeekPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(PlanWeekPage))).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Shared projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shared projects'));
    await tester.pumpAndSettle();
    expect(find.byType(SharedProjectsPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(SharedProjectsPage))).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Help and feedback'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help and feedback'));
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackPage), findsOneWidget);
    await tester.tap(find.byKey(FeedbackPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.byKey(FeedbackPage.errorKey), findsOneWidget);
  });

  testWidgets('意见反馈接真实接口并回显最近反馈', (tester) async {
    final _FakeFeedbackApi api = _FakeFeedbackApi();
    await _pumpDesign(tester, FeedbackPage(api: api));

    await tester.tap(find.byKey(FeedbackPage.categoryIdeaKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(FeedbackPage.messageKey), '希望支持桌面小组件');
    await tester.enterText(find.byKey(FeedbackPage.contactKey), 'wx-anchor');
    await tester.tap(find.byKey(FeedbackPage.submitKey));
    await tester.pumpAndSettle();

    expect(api.lastCategory, 'idea');
    expect(api.lastContent, '希望支持桌面小组件');
    expect(api.lastContact, 'wx-anchor');
    expect(find.byKey(FeedbackPage.recentKey), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('希望支持桌面小组件'), findsOneWidget);
  });

  testWidgets('最近反馈展示后台处理状态与回复', (tester) async {
    final _FakeFeedbackApi api = _FakeFeedbackApi();
    api.items.add(
      FeedbackData(
        id: 'fb-9',
        category: 'bug',
        content: '导出失败',
        status: 'resolved',
        createdAt: DateTime(2026, 11, 16),
        adminNote: '已修复，更新到最新版本即可',
      ),
    );
    await _pumpDesign(tester, FeedbackPage(api: api));

    expect(find.text('Resolved'), findsOneWidget);
    expect(find.text('Reply from HostBox'), findsOneWidget);
    expect(find.text('已修复，更新到最新版本即可'), findsOneWidget);
  });

  // 个人信息页点头像应弹出更换来源，而不是只能看占位图。
  testWidgets('个人信息页点击头像可选择相册或拍照', (tester) async {
    await _pumpDesign(
      tester,
      const ProfilePage(),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );

    await tester.tap(find.byKey(ProfilePage.avatarKey));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalInfoPage), findsOneWidget);

    await tester.tap(find.byKey(PersonalInfoPage.avatarKey));
    await tester.pumpAndSettle();
    expect(find.text('Change photo'), findsOneWidget);
    expect(find.byKey(PersonalInfoPage.galleryKey), findsOneWidget);
    expect(find.byKey(PersonalInfoPage.cameraKey), findsOneWidget);
  });

  // 昵称原来只读，现在点一下就能改，改完回写账号并立刻显示新名字。
  testWidgets('个人信息页可修改昵称', (tester) async {
    final _FakeAuthApi api = _FakeAuthApi();
    final AuthRepository auth = await _auth(api: api);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      const PersonalInfoPage(),
      settings: AppSettings(),
      auth: auth,
    );

    expect(find.text('Riley Carter'), findsWidgets);

    await tester.tap(find.byKey(PersonalInfoPage.nameKey));
    await tester.pumpAndSettle();
    expect(find.text('Edit name'), findsOneWidget);

    await tester.enterText(
      find.byKey(PersonalInfoPage.nameFieldKey),
      '  新名字  ',
    );
    await tester.tap(find.byKey(PersonalInfoPage.nameSaveKey));
    await tester.pumpAndSettle();

    expect(api.lastDisplayName, '新名字');
    expect(auth.displayName, '新名字');
    expect(find.text('新名字'), findsWidgets);
  });

  // 共享项目页只列 members > 1 的项目；个人项目（members = 1）不出现，
  // 行尾数字与列表同源，保证「2」不是写死的。
  testWidgets('L01 Shared projects 只列多人项目，数字与列表同源', (tester) async {
    final InboxStore store = InboxStore();
    store.createProject(
      name: 'Side Hustle',
      color: InboxProjectColor.green,
      icon: InboxProjectIcon.hash,
      view: InboxProjectView.list,
      shareWith: 'team',
    );
    store.createProject(
      name: 'Solo',
      color: InboxProjectColor.green,
      icon: InboxProjectIcon.hash,
      view: InboxProjectView.list,
    );
    await _pumpDesign(
      tester,
      ProfilePage(inboxStore: store),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );

    await tester.ensureVisible(find.text('Shared projects'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget, reason: 'L01 数字应随 store 变化');
    await tester.tap(find.text('Shared projects'));
    await tester.pumpAndSettle();

    expect(find.byType(SharedProjectsPage), findsOneWidget);
    expect(find.text('3 shared projects'), findsOneWidget);
    for (final String name in const <String>[
      'Q4 Launch',
      'Studio',
      'Side Hustle',
    ]) {
      expect(find.text(name), findsOneWidget, reason: '缺少共享项目 $name');
    }
    for (final String name in const <String>[
      'Personal',
      'Home',
      'Health',
      'Solo',
    ]) {
      expect(find.text(name), findsNothing, reason: '个人项目 $name 不该出现');
    }

    await tester.tap(find.text('Q4 Launch'));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectPage), findsOneWidget);
  });

  testWidgets('L02 当前值来自 AppSettings，选项抽屉能改值', (tester) async {
    final AppSettings settings = AppSettings();
    await _pumpDesign(tester, const SettingsPage(), settings: settings);

    // 时区默认取设备当前时区（不再固定 Pacific Time），按当前时区算期望值。
    final String zoneLabel = const AppStrings(Locale('en'))
        .optionLabel(AppSettings.systemTimeZoneKey());

    for (final String text in const <String>[
      'GENERAL',
      'Monday',
      'Inbox',
      'PLANNING',
      '7:45 AM',
      '6:30 PM',
      '9 AM - 6 PM',
      'APP',
      'System',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '缺少 L02 文案：$text');
    }
    expect(find.text(zoneLabel), findsOneWidget, reason: '时区默认值应为系统时区');

    await tester.tap(find.text('Start of week'));
    await tester.pumpAndSettle();
    expect(find.text('Sunday'), findsOneWidget);
    await tester.tap(find.text('Sunday'));
    await tester.pumpAndSettle();
    expect(settings.startOfWeek, 'Sunday');
    expect(find.text('Sunday'), findsOneWidget);
    expect(find.text('Monday'), findsNothing);
  });

  // 设计稿 L02：值右缘 = 行右缘 − 32（箭头 20 + 12 间距），箭头贴卡片右缘。
  // 之前值是 Flexible（flex 1），和标题平分剩余空间，值停在行中间、箭头跟在
  // 值后面，看起来整行没靠右。
  testWidgets('L02 行内当前值右对齐到设计稿坐标', (tester) async {
    await _pumpDesign(tester, const SettingsPage(), settings: AppSettings());
    final double rowRight =
        402 - AppSpacing.screenMargin - 16; // 362 卡片 + 16 内边距
    final Rect chevron = tester.getRect(find.byIcon(Icons.chevron_right).first);
    expect(chevron.right, rowRight, reason: '箭头没贴右缘');

    for (final String value in const <String>['Monday', 'Inbox', 'Apple Pay']) {
      final Finder finder = find.text(value);
      if (finder.evaluate().isEmpty) continue;
      final Rect rect = tester.getRect(finder);
      expect(rect.right, chevron.left - 12, reason: '「$value」没右对齐到箭头左侧 12');
    }
  });

  // iOS 那种语言列表：第一项是自动跟随系统，列表可滚动，选中立刻换整页语言。
  testWidgets('L02 语言抽屉：自动在首位，选中文后整页立刻变中文', (tester) async {
    final AppSettings settings = AppSettings();
    await _pumpDesign(tester, const SettingsPage(), settings: settings);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.byKey(SettingsPage.languageRowKey));
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsLanguageSheet.listKey), findsOneWidget);
    final Finder autoRow = find.byKey(
      const ValueKey<String>('language_system'),
    );
    final Finder enRow = find.byKey(const ValueKey<String>('language_en'));
    final Finder zhRow = find.byKey(const ValueKey<String>('language_zh'));
    expect(tester.getRect(autoRow).top, lessThan(tester.getRect(enRow).top));
    expect(tester.getRect(enRow).top, lessThan(tester.getRect(zhRow).top));

    await tester.tap(zhRow);
    await tester.pumpAndSettle();
    expect(settings.language, AppLanguage.zh);
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('语言'), findsOneWidget);
    expect(find.text('简体中文'), findsOneWidget);

    // 切回自动：跟随系统（测试环境是 en），并写进存储 key。
    await tester.tap(find.byKey(SettingsPage.languageRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('language_system')));
    await tester.pumpAndSettle();
    expect(settings.language, AppLanguage.system);
    expect(find.text('Settings'), findsOneWidget);
  });

  // 退出登录是破坏性操作：取消不动 token；确认后清 token 并回到 A01，
  // Splash 读到未登录状态后落到 Welcome。
  testWidgets('L02 退出登录二次确认，确认后回到 Welcome', (tester) async {
    final AuthRepository auth = await _auth();
    await _signIn(auth);
    await _pumpDesign(
      tester,
      const SettingsPage(),
      settings: AppSettings(),
      auth: auth,
    );

    await tester.ensureVisible(find.byKey(SettingsPage.signOutKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsPage.signOutKey));
    await tester.pumpAndSettle();
    expect(find.byKey(AnchorDialog.dialogKey), findsOneWidget);

    await tester.tap(find.byKey(AnchorDialog.secondaryKey));
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isTrue);
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.tap(find.byKey(SettingsPage.signOutKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isFalse);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(WelcomePage), findsOneWidget);
  });

  // 安全中心：资料来自真实会话，密保手机只读，密码可以设置 / 修改。
  testWidgets('安全中心展示账号资料并可修改密码', (tester) async {
    final _FakeAuthApi api = _FakeAuthApi();
    final AuthRepository auth = await _auth(api: api);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      const SettingsPage(),
      settings: AppSettings(),
      auth: auth,
    );

    await tester.ensureVisible(find.byKey(SettingsPage.securityCenterRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsPage.securityCenterRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(SecurityCenterPage), findsOneWidget);
    expect(find.text('Personal info'), findsOneWidget);
    expect(find.text('Recovery phone'), findsOneWidget);
    expect(find.text('138****8000'), findsOneWidget);
    expect(find.byKey(SecurityCenterPage.passwordRowKey), findsOneWidget);
    expect(find.text('Set'), findsOneWidget);

    await tester.tap(find.byKey(SecurityCenterPage.personalInfoRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalInfoPage), findsOneWidget);
    expect(find.text('riley.carter@gmail.com'), findsOneWidget);
    expect(find.text('Riley Carter'), findsNWidgets(2));
    expect(find.text('March 2026'), findsOneWidget);
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();
    expect(find.byType(SecurityCenterPage), findsOneWidget);

    await tester.tap(find.byKey(SecurityCenterPage.passwordRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    await tester.enterText(
      find.byKey(ChangePasswordPage.currentInputKey),
      'old-secret',
    );
    await tester.enterText(
      find.byKey(ChangePasswordPage.newInputKey),
      'new-secret-1',
    );
    await tester.enterText(
      find.byKey(ChangePasswordPage.confirmInputKey),
      'new-secret-1',
    );
    await tester.tap(find.byKey(ChangePasswordPage.submitKey));
    await tester.pumpAndSettle();

    expect(find.byType(SecurityCenterPage), findsOneWidget);
    expect(api.hasPassword, isTrue);
  });

  // 验证码注册的账号还没有密码，安全中心直接给「设置密码」。
  testWidgets('未设置密码的账号可以设置密码', (tester) async {
    final _FakeAuthApi api = _FakeAuthApi(hasPassword: false);
    final AuthRepository auth = await _auth(api: api);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      const SecurityCenterPage(),
      settings: AppSettings(),
      auth: auth,
    );

    expect(find.text('Not set'), findsOneWidget);
    await tester.tap(find.byKey(SecurityCenterPage.passwordRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(find.byKey(ChangePasswordPage.currentInputKey), findsNothing);

    await tester.enterText(
      find.byKey(ChangePasswordPage.newInputKey),
      'new-secret-1',
    );
    await tester.enterText(
      find.byKey(ChangePasswordPage.confirmInputKey),
      'new-secret-1',
    );
    await tester.tap(find.byKey(ChangePasswordPage.submitKey));
    await tester.pumpAndSettle();

    expect(find.byType(SecurityCenterPage), findsOneWidget);
    expect(api.hasPassword, isTrue);
    expect(find.text('Set'), findsOneWidget);
  });

  // 密保手机来自账号绑定，支持验证码换绑。
  testWidgets('密保手机展示当前绑定并可换绑', (tester) async {
    final AuthRepository auth = await _auth();
    await _signIn(auth);
    await _pumpDesign(tester, const SecurityPhonePage(), auth: auth);

    expect(find.text('138****8000'), findsOneWidget);
    expect(find.byKey(SecurityPhonePage.currentRowKey), findsOneWidget);
    expect(find.text('New phone number'), findsOneWidget);
    expect(find.byKey(SecurityContactPage.sendCodeKey), findsOneWidget);
    expect(
      find.text(
        'The old number stops working right away and other devices are signed out.',
      ),
      findsOneWidget,
    );
  });

  // 登录设备：当前设备打标，其他设备可逐个退出，也可以一次全退。
  testWidgets('登录设备列出会话并支持退出', (tester) async {
    final _FakeAccountApi account = _FakeAccountApi(
      sessions: <AccountSession>[
        AccountSession(
          id: 's-current',
          deviceName: 'iPhone 15',
          createdAt: DateTime.utc(2026, 11, 1),
          lastSeenAt: DateTime.utc(2026, 11, 17, 8, 30),
          current: true,
        ),
        AccountSession(
          id: 's-old',
          deviceName: 'Pixel 9',
          createdAt: DateTime.utc(2026, 10, 2),
          lastSeenAt: DateTime.utc(2026, 11, 15, 21),
          current: false,
        ),
        AccountSession(
          id: 's-tablet',
          deviceName: 'iPad Air',
          createdAt: DateTime.utc(2026, 9, 12),
          lastSeenAt: DateTime.utc(2026, 11, 16, 7),
          current: false,
        ),
      ],
    );
    final AuthRepository auth = await _auth(accountApi: account);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      Scaffold(body: const SecurityCenterPage()),
      settings: AppSettings(),
      auth: auth,
    );

    await tester.tap(find.byKey(SecurityCenterPage.devicesRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(SecuritySessionsPage), findsOneWidget);
    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('Pixel 9'), findsOneWidget);
    expect(find.text('iPad Air'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    final DateTime seen = DateTime.utc(2026, 11, 17, 8, 30).toLocal();
    expect(
      find.text(
        'Last active ${seen.month}/${seen.day} '
        '${seen.hour.toString().padLeft(2, '0')}:'
        '${seen.minute.toString().padLeft(2, '0')}',
      ),
      findsOneWidget,
    );
    expect(find.byKey(SecuritySessionsPage.revokeOthersKey), findsOneWidget);

    await tester.tap(find.byKey(SecuritySessionsPage.revokeKey('s-old')));
    await tester.pumpAndSettle();
    expect(find.text('Pixel 9'), findsNothing);
    expect(account.sessionsList.length, 2);

    await tester.tap(find.byKey(SecuritySessionsPage.revokeOthersKey));
    await tester.pumpAndSettle();
    expect(find.byKey(AnchorDialog.dialogKey), findsOneWidget);
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();

    expect(find.text('iPad Air'), findsNothing);
    expect(find.text('iPhone 15'), findsOneWidget);
    expect(account.sessionsList.length, 1);
    expect(find.byKey(SecuritySessionsPage.revokeOthersKey), findsNothing);
  });

  // 互联登录：一个渠道一个账号，可绑定也可解绑，未开放的渠道置灰。
  testWidgets('互联登录可以绑定与解绑第三方账号', (tester) async {
    final _FakeAccountApi account = _FakeAccountApi();
    final AuthRepository auth = await _auth(accountApi: account);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      Scaffold(
        body: LinkedAccountsPage(
          wechat: _FakeWechatOk(),
          alipay: _FakeAlipayOk(),
          douyin: _FakeDouyinOk(),
        ),
      ),
      settings: AppSettings(),
      auth: auth,
    );

    expect(find.text('WeChat'), findsOneWidget);
    expect(find.text('Alipay'), findsOneWidget);
    // 抖音渠道后端未启用：动作位显示「暂未开放」，点不动。
    expect(find.text('Unavailable'), findsOneWidget);

    await tester.tap(find.byKey(LinkedAccountsPage.actionKey('wechat')));
    await tester.pumpAndSettle();

    expect(account.boundProvider, 'wechat');
    expect(account.boundCode, 'wechat-auth-code-123456');
    expect(find.text('Riley · Linked 2026/11/19'), findsOneWidget);
    expect(find.text('WeChat linked'), findsOneWidget);

    await tester.tap(find.byKey(LinkedAccountsPage.actionKey('wechat')));
    await tester.pumpAndSettle();
    expect(find.byKey(AnchorDialog.dialogKey), findsOneWidget);
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();

    expect(account.unboundProvider, 'wechat');
    expect(find.text('Not linked. Tap to link WeChat'), findsOneWidget);
  });

  // 换绑邮箱：先给新地址发验证码，再提交换绑，账号资料随之刷新。
  testWidgets('换绑邮箱走验证码并刷新账号资料', (tester) async {
    final _FakeAccountApi account = _FakeAccountApi();
    final AuthRepository auth = await _auth(accountApi: account);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      Scaffold(body: const SecurityCenterPage()),
      settings: AppSettings(),
      auth: auth,
    );

    await tester.tap(find.byKey(SecurityCenterPage.securityEmailRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(SecurityContactPage), findsOneWidget);
    expect(find.byKey(SecurityContactPage.currentRowKey), findsOneWidget);

    await tester.enterText(
      find.byKey(SecurityContactPage.targetInputKey),
      'new@example.com',
    );
    await tester.tap(find.byKey(SecurityContactPage.sendCodeKey));
    await tester.pumpAndSettle();
    expect(account.contactTarget, 'new@example.com');

    await tester.enterText(
      find.byKey(SecurityContactPage.codeInputKey),
      '999999',
    );
    await tester.tap(find.byKey(SecurityContactPage.submitKey));
    await tester.pumpAndSettle();

    expect(find.byType(SecurityCenterPage), findsOneWidget);
    expect(auth.email, 'new@example.com');
    expect(account.contactCode, '999999');
  });

  // 有密码的账号注销必须再输一次密码，成功后回到 Splash。
  testWidgets('注销账号需要密码并清空本机会话', (tester) async {
    final _FakeAccountApi account = _FakeAccountApi();
    final _FakeAuthApi api = _FakeAuthApi(hasPassword: true);
    final AuthRepository auth = await _auth(api: api, accountApi: account);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      const SecurityCenterPage(),
      // 已同意隐私协议：注销后回到 Welcome 时不再升起同意 sheet。
      settings: AppSettings()..acceptLegalConsent(),
      auth: auth,
    );

    await tester.tap(find.byKey(SecurityCenterPage.deleteRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountPage), findsOneWidget);
    expect(find.byKey(DeleteAccountPage.passwordInputKey), findsOneWidget);

    await tester.enterText(
      find.byKey(DeleteAccountPage.passwordInputKey),
      'secret1',
    );
    await tester.tap(find.byKey(DeleteAccountPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.byKey(AnchorDialog.dialogKey), findsOneWidget);
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));

    expect(account.deleted, isTrue);
    expect(account.deletedWithPassword, 'secret1');
    expect(auth.isSignedIn, isFalse);
    expect(find.byType(SplashPage), findsOneWidget);
  });

  // 没有密码的账号改用绑定手机收验证码，注销请求带上渠道与验证码。
  testWidgets('无密码账号注销走验证码', (tester) async {
    final _FakeAccountApi account = _FakeAccountApi();
    final _FakeAuthApi api = _FakeAuthApi(hasPassword: false);
    final AuthRepository auth = await _auth(api: api, accountApi: account);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      Scaffold(body: const SecurityCenterPage()),
      // 已同意隐私协议：注销后回到 Welcome 时不再升起同意 sheet。
      settings: AppSettings()..acceptLegalConsent(),
      auth: auth,
    );

    await tester.tap(find.byKey(SecurityCenterPage.deleteRowKey));
    await tester.pumpAndSettle();
    expect(find.byKey(DeleteAccountPage.passwordInputKey), findsNothing);
    expect(find.text('138****8000'), findsOneWidget);

    await tester.tap(find.byKey(DeleteAccountPage.sendCodeKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(DeleteAccountPage.codeInputKey),
      '999999',
    );
    await tester.tap(find.byKey(DeleteAccountPage.submitKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));

    expect(account.deleted, isTrue);
    expect(account.deletedWithChannel, ContactChannel.phone);
    expect(account.deletedWithCode, '999999');
    expect(auth.isSignedIn, isFalse);
  });

  // 关于与支持：隐私设置开关写回 AppSettings，关于页与两份合规文档都能打开。
  // 意见反馈入口只在 L01 的 Help and feedback，L02 不再重复放一份。
  testWidgets('L02 隐私设置 / 关于 / 隐私政策 / 用户协议', (tester) async {
    AppVersion.load = () async => PackageInfo(
      appName: 'HostBox',
      packageName: 'com.virtheart.hostbox',
      version: '1.3.0',
      buildNumber: '2026111902',
    );
    addTearDown(() => AppVersion.load = PackageInfo.fromPlatform);
    final AppSettings settings = AppSettings();
    await _pumpDesign(
      tester,
      const SettingsPage(),
      settings: settings,
      auth: await _auth(),
    );

    await tester.ensureVisible(find.byKey(SettingsPage.privacySettingsRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsPage.privacySettingsRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacySettingsPage), findsOneWidget);
    expect(find.byType(AnchorSwitch), findsNWidgets(2));
    await tester.tap(find.byType(AnchorSwitch).at(1));
    await tester.pumpAndSettle();
    expect(settings.usageAnalytics, isFalse);
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(SettingsPage.aboutRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsPage.aboutRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.text('1.3.0 (2026111902)'), findsOneWidget);
    await tester.tap(find.byKey(AboutPage.termsRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(LegalPage), findsOneWidget);
    // 条款正文改为加载官网页面，测试环境没有 WebView 时展示地址入口。
    expect(
      find.text('https://hostbox.virtheart.com/terms/embed'),
      findsOneWidget,
    );
    // 网页版条款页顶栏用的是通用顶栏，直接弹栈返回。
    Navigator.of(tester.element(find.byType(LegalPage))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(SettingsPage.privacyPolicyRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsPage.privacyPolicyRowKey));
    await tester.pumpAndSettle();
    expect(
      find.text('https://hostbox.virtheart.com/privacy/embed'),
      findsOneWidget,
    );
  });

  // 传的是「标准时间偏移」（不含夏令时），由 1 月 / 7 月两个月反推：
  // 夏令时永远 +1，两季取小就是标准时间，波特兰夏天 -7 不会被认成山地。
  test('时区默认取系统标准时间偏移，且保存过的手动选择优先', () {
    expect(
      AppSettings.systemTimeZoneKey(offsetHours: 8),
      'China Standard Time',
    );
    expect(
      AppSettings.systemTimeZoneKey(offsetHours: 9),
      'Japan Standard Time',
    );
    expect(
      AppSettings.systemTimeZoneKey(offsetHours: 5.5),
      'India Standard Time',
    );
    expect(
      AppSettings.systemTimeZoneKey(offsetHours: 10),
      'Australian Eastern Time',
    );
    expect(
      AppSettings.systemTimeZoneKey(offsetHours: 1),
      'Central European Time',
    );
    expect(AppSettings.systemTimeZoneKey(offsetHours: 0), 'GMT');
    expect(AppSettings.systemTimeZoneKey(offsetHours: -8), 'Pacific Time');
    expect(AppSettings.systemTimeZoneKey(offsetHours: -7), 'Mountain Time');
    expect(AppSettings.systemTimeZoneKey(offsetHours: -6), 'Central Time');
    expect(AppSettings.systemTimeZoneKey(offsetHours: -5), 'Eastern Time');
    // 表里没有的偏移（东非 +3）取最近的一条，不能抛也不能空。
    expect(AppSettings.systemTimeZoneKey(offsetHours: 3), isNotEmpty);
    expect(AppSettings().timeZone, AppSettings.systemTimeZoneKey());
    // 列表与偏移表必须一一对应（有加时区时别只改一边）。
    expect(
      const AppStrings(Locale('en')).timeZoneKeys,
      appTimeZoneOffsets.keys.toList(),
    );
  });

  testWidgets('L03 切 Light / Dark / Auto 真的改变整个 app 的亮度', (tester) async {
    final AppSettings settings = AppSettings();
    final Widget home = Stack(
      children: <Widget>[
        const AppearancePage(),
        Positioned(
          left: 0,
          top: 0,
          child: Builder(
            builder: (BuildContext context) =>
                Text('brightness:${Theme.of(context).brightness.name}'),
          ),
        ),
      ],
    );
    await _pumpDesign(tester, home, settings: settings);

    expect(find.text('brightness:light'), findsOneWidget);
    expect(find.byType(AnchorSwitch), findsOneWidget);
    await tester.tap(find.byKey(AppearancePage.themeDarkKey));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(find.text('brightness:dark'), findsOneWidget);

    await tester.tap(find.byKey(AppearancePage.themeAutoKey));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.system);
    expect(find.text('brightness:light'), findsOneWidget);
  });

  testWidgets('L03 关掉 Show completed tasks 后 B01 隐藏已完成任务', (tester) async {
    final AppSettings settings = AppSettings();
    await _pumpDesign(tester, const TodayPage(), settings: settings);
    expect(find.text('Book dentist checkup'), findsOneWidget);
    expect(find.text('3/9'), findsOneWidget);

    settings.setShowCompletedTasks(false);
    await tester.pumpAndSettle();
    expect(find.text('Book dentist checkup'), findsNothing);
    // 进度环仍按完整任务池统计，不因为隐藏而改变。
    expect(find.text('3/9'), findsOneWidget);
    expect(find.text('Draft Q4 launch brief'), findsOneWidget);
  });

  testWidgets('L04 十颗开关默认值照稿，点击写回设置', (tester) async {
    final AppSettings settings = AppSettings();
    await _pumpDesign(tester, const NotificationsPage(), settings: settings);

    expect(find.byType(AnchorSwitch), findsNWidgets(10));
    expect(settings.taskReminders, isTrue);
    expect(settings.eveningReview, isFalse);
    expect(settings.comments, isFalse);
    expect(settings.quietHours, isFalse);
    expect(settings.backgroundReminderConsent, isFalse);

    // 第五颗 = Evening review（任务 / 习惯 / 简报之后）。
    await tester.tap(find.byType(AnchorSwitch).at(4));
    await tester.pumpAndSettle();
    expect(settings.eveningReview, isTrue);

    // 全屏提醒不再有开关，始终全屏优先；系统区只保留状态行。
    expect(find.byKey(const Key('settings_full_screen_row')), findsOneWidget);
  });

  testWidgets('L04 登录后开关读写服务端偏好', (tester) async {
    final AppSettings settings = AppSettings();
    final _FakeAuthApi api = _FakeAuthApi()
      ..profile = const AppProfile(
        age: 30,
        gender: 'undisclosed',
        focusAreas: <String>[],
        workStart: '09:00',
        workEnd: '18:00',
        energyPeak: 'morning',
        timezone: 'Asia/Shanghai',
        notificationsOptIn: true,
        commentsEnabled: true,
        quietHoursEnabled: true,
      );
    final AuthRepository auth = await _auth(api: api);
    await _signIn(auth);
    await _pumpDesign(
      tester,
      const NotificationsPage(),
      settings: settings,
      auth: auth,
    );

    expect(find.byType(AnchorSwitch), findsNWidgets(10));
    expect(
      tester.widget<AnchorSwitch>(find.byType(AnchorSwitch).at(8)).value,
      isTrue,
      reason: 'Comments 应回显服务端的开启状态',
    );

    await tester.tap(find.byType(AnchorSwitch).at(8));
    await tester.pumpAndSettle();
    expect(api.notificationUpdates.last, <String, Object?>{
      'comments_enabled': false,
    });
    expect(auth.profile?.commentsEnabled, isFalse);

    await tester.tap(find.byType(AnchorSwitch).at(9));
    await tester.pumpAndSettle();
    expect(api.notificationUpdates.last, <String, Object?>{
      'quiet_hours_enabled': false,
    });
    expect(auth.profile?.quietHoursEnabled, isFalse);
  });

  testWidgets('L06 paywall 展示永久权益与兑换入口，没有虚构价格', (tester) async {
    await _pumpDesign(
      tester,
      const ProPaywallPage(),
      settings: AppSettings(),
      membership: await _membershipStore(),
    );

    for (final String text in const <String>[
      'Plan less.',
      'Do more.',
      'One payment. Every non-AI feature, forever.',
      'Unlimited reminders',
      'Full history and advanced stats',
      'Collaboration and data export',
      'Redeem Pro with a code',
      'Have a code? You can still redeem it now.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '缺少 L06 文案：$text');
    }
    for (final String text in const <String>[
      'Start 7-day free trial',
      'BEST VALUE · SAVE 33%',
      'Annual',
      'Monthly',
    ]) {
      expect(find.text(text), findsNothing, reason: 'L06 不应再出现虚构套餐：$text');
    }
    expect(find.textContaining('Docket'), findsNothing);

    await tester.tap(find.byKey(ProPaywallPage.primaryKey));
    await tester.pumpAndSettle();
    expect(find.byType(ManagePlanPage), findsOneWidget);
    expect(find.text('Your plan'), findsOneWidget);
  });

  testWidgets('完整闭环：L01 免费横幅 → L06 → L08 输入兑换码开通 Pro', (tester) async {
    final MembershipStore membership = await _membershipStore();
    await _pumpDesign(
      tester,
      const TodayPage(),
      settings: AppSettings(),
      auth: await _signedInAuth(),
      membership: membership,
    );

    // B01 头像 → L01：免费用户横幅显示兑换入口。
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    expect(find.text('Redeem'), findsOneWidget);
    expect(find.text('Manage'), findsNothing);
    await tester.tap(find.byKey(ProfilePage.proBannerKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProPaywallPage), findsOneWidget);

    // 兑换入口 → L08。
    await tester.tap(find.byKey(ProPaywallPage.primaryKey));
    await tester.pumpAndSettle();
    expect(find.byType(ManagePlanPage), findsOneWidget);
    expect(find.text('HostBox Free'), findsWidgets);
    expect(find.text('Redeem membership'), findsOneWidget);
    expect(find.text('No redemptions yet'), findsOneWidget);

    // 错误的码留在页面并提示原因。
    await tester.enterText(
      find.byKey(ManagePlanPage.redeemFieldKey),
      'WRONGCODE',
    );
    await tester.tap(find.byKey(ManagePlanPage.redeemButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('兑换码不存在'), findsOneWidget);
    expect(find.text('HostBox Free'), findsWidgets);

    // 正确的码 → 会员状态与兑换记录即刻刷新。
    await tester.enterText(
      find.byKey(ManagePlanPage.redeemFieldKey),
      'anchor-2026',
    );
    await tester.tap(find.byKey(ManagePlanPage.redeemButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('兑换成功，Pro 会员已到账'), findsOneWidget);
    expect(find.text('HostBox Pro'), findsOneWidget);
    expect(find.text('Pro is active'), findsOneWidget);
    expect(find.text('30 days of Pro'), findsOneWidget);
    expect(find.text('ANCHOR2026'), findsOneWidget);

    // 返回 L01 后横幅切换为管理入口。
    await tester.tap(find.byKey(SettingsPageScaffold.leadingKey));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Manage'), findsOneWidget);
    expect(find.text('Redeem'), findsNothing);
  });

  // 回归：设备逻辑宽度只有 384（不是稿面的 402）时，L03 的主题预览
  // 曾经比可用宽度多 2px 而画黄黑溢出条。
  testWidgets('L03 在 384 窄屏下不溢出', (tester) async {
    await _pumpDesign(
      tester,
      const AppearancePage(),
      size: const Size(384, 800),
      settings: AppSettings(),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Show completed tasks'), findsOneWidget);
  });

  testWidgets('L01–L08 浅/深两态都能完整渲染，且中英文都没有 Docket', (tester) async {
    final List<Widget> pages = <Widget>[
      const ProfilePage(),
      const SettingsPage(),
      const AppearancePage(),
      const NotificationsPage(),
      const ProPaywallPage(),
      const ManagePlanPage(),
    ];
    final AuthRepository auth = await _signedInAuth();
    for (final Locale locale in const <Locale>[Locale('en'), Locale('zh')]) {
      for (final Brightness brightness in Brightness.values) {
        for (final Widget page in pages) {
          await _pumpDesign(
            tester,
            page,
            locale: locale,
            brightness: brightness,
            settings: AppSettings(),
            auth: auth,
          );
          expect(
            find.textContaining('Docket'),
            findsNothing,
            reason: '${page.runtimeType} / $locale / $brightness 出现 Docket',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${page.runtimeType} / $locale / $brightness 渲染异常',
          );
        }
      }
    }
  });

  testWidgets('中文环境 L 分区文案切换，HostBox Pro 与 Ask 保留英文', (tester) async {
    await _pumpDesign(
      tester,
      const ProfilePage(),
      locale: const Locale('zh'),
      settings: AppSettings(),
      auth: await _signedInAuth(),
    );
    expect(find.text('HostBox Pro'), findsOneWidget);
    expect(find.text('兑换 Pro'), findsOneWidget);
    expect(find.text('共享项目'), findsOneWidget);
    expect(find.text('个人资料'), findsNothing); // 头像语义标签不是可见文字
    expect(find.textContaining('Docket'), findsNothing);
    expect(const AppStrings(Locale('zh')).askLabel, 'Ask');
  });

  // ── C01 记录卡的自然语言解析（纯函数） ──────────────────────────────────────

  group('C01 解析', () {
    // 2026-11-11 是周三。设计稿的示例写的是「Wednesday, Nov 12」，但稿上的
    // 日期是虚构的（2026-11-12 实际是周四），所以基准日取真实的周三。
    final DateTime wed = DateTime(2026, 11, 11);

    test('英文：日期 / 时间 / 优先级 / 项目，日期与时间算一项', () {
      final CaptureDraft d = CaptureParser.parse(
        'Call Maya about the venue tmrw 4pm !1 #Studio',
        now: wed,
      );
      expect(d.title, 'Call Maya about the venue');
      expect(d.date, DateTime(2026, 11, 12));
      expect(d.time, const TimeOfDay(hour: 16, minute: 0));
      expect(d.priority, 1);
      expect(d.project, 'Studio');
      expect(d.detailCount, 3);
    });

    test('中文：明天下午4点半，标题只留动作', () {
      final CaptureDraft d = CaptureParser.parse('明天下午4点半给妈妈打电话', now: wed);
      expect(d.title, '给妈妈打电话');
      expect(d.date, DateTime(2026, 11, 12));
      expect(d.time, const TimeOfDay(hour: 16, minute: 30));
      expect(d.detailCount, 1);
    });

    test('说当天的星期几算下周（与日历 App 一致）', () {
      expect(CaptureParser.parse('wed', now: wed).date, DateTime(2026, 11, 18));
      expect(CaptureParser.parse('周五', now: wed).date, DateTime(2026, 11, 13));
      expect(
        CaptureParser.parse('next week', now: wed).date,
        DateTime(2026, 11, 16),
      );
    });

    test('没有识别结果时标题就是原文，不会吞字', () {
      final CaptureDraft d = CaptureParser.parse('买咖啡滤纸', now: wed);
      expect(d.title, '买咖啡滤纸');
      expect(d.detailCount, 0);
      expect(d.tokens, isEmpty);
    });

    test('token 位置可用于高亮：按顺序、不重叠', () {
      final CaptureDraft d = CaptureParser.parse(
        'tmrw 4pm !2 #Studio',
        now: wed,
      );
      expect(d.tokens.map((CaptureToken t) => t.field).toList(), <CaptureField>[
        CaptureField.date,
        CaptureField.time,
        CaptureField.priority,
        CaptureField.project,
      ]);
      for (int i = 1; i < d.tokens.length; i++) {
        expect(d.tokens[i].start, greaterThanOrEqualTo(d.tokens[i - 1].end));
      }
      expect(d.title, isEmpty);
    });

    test('不把 sp4 / p10 误判成优先级', () {
      expect(CaptureParser.parse('sp4 p10', now: wed).priority, isNull);
      expect(CaptureParser.parse('!4', now: wed).priority, 4);
    });
  });

  // ── C03–C09：安排 / 时间 / 重复 / 优先级 / 任务详情 ──────────────────────

  group('C03–C09', () {
    final DateTime wed = DateTime(2025, 11, 12);
    final AppStrings en = AppStrings(const Locale('en'));

    testWidgets('C03 安排：快捷行 / 真实月历 / 时间联动', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        ScheduleSheet(
          strings: en,
          now: wed,
          initial: ScheduleSelection(
            date: wed,
            time: const TimeOfDay(hour: 16, minute: 0),
          ),
        ),
      );

      expect(find.text('Schedule'), findsOneWidget);
      expect(find.byIcon(Icons.event_note_outlined), findsNothing);
      await tester.ensureVisible(find.byKey(ScheduleSheet.timeRowKey));
      expect(
        find.descendant(
          of: find.byKey(ScheduleSheet.timeRowKey),
          matching: find.text('4:00 - 5:00 PM'),
        ),
        findsOneWidget,
      );
      expect(find.text('November'), findsOneWidget);
      expect(find.text('Next week'), findsOneWidget);
      expect(find.text('Mon, Nov 17'), findsOneWidget);

      // 顶栏的 Cancel / Done 必须贴到抽屉左右边缘（Stack 不能收缩到标题宽度）。
      final Rect sheet = tester.getRect(find.byType(CaptureSheetScaffold));
      final Rect cancel = tester.getRect(
        find.byKey(CaptureSheetScaffold.cancelKey),
      );
      final Rect done = tester.getRect(
        find.byKey(CaptureSheetScaffold.doneKey),
      );
      expect(cancel.left - sheet.left, lessThan(30));
      expect(sheet.right - done.right, lessThan(30));

      // 过去的日子划线；选中的 12 号是黑底白字。
      expect(
        tester.widget<Text>(find.text('10')).style?.decoration,
        TextDecoration.lineThrough,
      );
      final Container selected = tester.widget<Container>(
        find
            .ancestor(of: find.text('12'), matching: find.byType(Container))
            .first,
      );
      expect(
        (selected.decoration! as BoxDecoration).color,
        AppSemanticColors.light.bgPrimary,
      );

      await tester.tap(find.byKey(ScheduleSheet.tomorrowKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.timeRowKey));
      expect(
        find.descendant(
          of: find.byKey(ScheduleSheet.timeRowKey),
          matching: find.text('4:00 - 5:00 PM'),
        ),
        findsOneWidget,
      );

      // 时间行打开 C04，选 30m 后保持日期并回填时长。
      await tester.ensureVisible(find.byKey(ScheduleSheet.timeRowKey));
      await tester.tap(find.byKey(ScheduleSheet.timeRowKey));
      await tester.pumpAndSettle();
      expect(find.byType(TimeReminderSheet), findsOneWidget);
      await tester.tap(find.text('30m'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TimeReminderSheet),
          matching: find.byKey(CaptureSheetScaffold.doneKey),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.timeRowKey));
      expect(
        find.descendant(
          of: find.byKey(ScheduleSheet.timeRowKey),
          matching: find.text('4:00 - 4:30 PM'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('C03 安排：各模式状态值统一右对齐', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        ScheduleSheet(
          strings: en,
          now: wed,
          initial: ScheduleSelection(
            date: wed,
            time: const TimeOfDay(hour: 16, minute: 0),
            reminder: ReminderOption.atTime,
          ),
        ),
      );

      Rect valueRect(Key rowKey) {
        final Finder values = find.descendant(
          of: find.byKey(rowKey),
          matching: find.byType(Text),
        );
        return tester.getRect(values.last);
      }

      void expectAligned(List<Key> rows) {
        final List<Rect> rects = <Rect>[
          for (final Key row in rows) valueRect(row),
        ];
        final double right = rects.first.right;
        for (final Rect rect in rects) {
          expect(rect.right, closeTo(right, 0.01));
        }
      }

      await tester.ensureVisible(find.byKey(ScheduleSheet.timeRowKey));
      expectAligned(<Key>[
        ScheduleSheet.timeRowKey,
        ScheduleSheet.reminderRowKey,
      ]);

      await tester.ensureVisible(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.tap(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.repeatRowKey));
      expectAligned(<Key>[
        ScheduleSheet.timeRowKey,
        ScheduleSheet.reminderRowKey,
        ScheduleSheet.repeatRowKey,
      ]);

      await tester.ensureVisible(find.byKey(ScheduleSheet.spanModeKey));
      await tester.tap(find.byKey(ScheduleSheet.spanModeKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.dailyReminderRowKey));
      expect(find.byKey(ScheduleSheet.dailyReminderRowKey), findsOneWidget);
    });

    test('安排模式在保存前互斥，并清理无日期依赖', () {
      final ScheduleSelection span = ScheduleSelection(
        date: wed,
        time: const TimeOfDay(hour: 16, minute: 0),
        reminder: ReminderOption.atTime,
        endDate: DateTime(2025, 11, 13),
      ).normalized;
      expect(span.mode, ScheduleMode.span);
      expect(span.time, isNull);
      expect(span.dailyReminderTime, const TimeOfDay(hour: 16, minute: 0));
      expect(span.repeat.kind, RepeatKind.never);

      final ScheduleSelection repeat = ScheduleSelection(
        date: wed,
        time: const TimeOfDay(hour: 16, minute: 0),
        reminder: ReminderOption.none,
        endDate: DateTime(2025, 11, 13),
        dailyReminderTime: const TimeOfDay(hour: 9, minute: 0),
        repeat: const RepeatSetting(kind: RepeatKind.weekly),
      ).normalized;
      expect(repeat.mode, ScheduleMode.repeat);
      expect(repeat.endDate, isNull);
      expect(repeat.dailyReminderTime, isNull);
      expect(repeat.repeat.kind, RepeatKind.weekly);

      final ScheduleSelection noDate = ScheduleSelection(
        time: const TimeOfDay(hour: 16, minute: 0),
        reminder: ReminderOption.atTime,
        repeat: const RepeatSetting(kind: RepeatKind.daily),
      ).normalized;
      expect(noDate.date, isNull);
      expect(noDate.time, isNull);
      expect(noDate.reminder, ReminderOption.none);
      expect(noDate.repeat.kind, RepeatKind.never);
    });

    test('提醒线格式完整映射，详情保存不会同时写区间和重复', () {
      expect(reminderFromWire('none'), ReminderOption.none);
      expect(
        reminderFromWire('ten_minutes_before'),
        ReminderOption.tenMinutesBefore,
      );
      final Map<String, dynamic> patch = detailPatch(
        TaskDetail(
          id: 'task',
          titleKey: 'Task',
          date: wed,
          time: const TimeOfDay(hour: 16, minute: 0),
          reminder: ReminderOption.none,
          endDate: DateTime(2025, 11, 13),
          dailyReminderTime: const TimeOfDay(hour: 9, minute: 0),
          repeat: const RepeatSetting(kind: RepeatKind.daily),
        ),
        fallbackDate: wed,
        strings: en,
      );
      expect(patch['reminder'], 'none');
      expect(patch['end_on'], isNull);
      expect(patch['daily_reminder_time'], isNull);
      expect(patch['repeat_kind'], 'daily');
      expect(patch['scheduled_time'], '16:00');
    });

    testWidgets('C03 三种模式只显示对应字段，无日期时禁用依赖项', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        ScheduleSheet(
          strings: en,
          now: wed,
          initial: ScheduleSelection(date: wed),
        ),
      );

      await tester.ensureVisible(find.byKey(ScheduleSheet.spanModeKey));
      await tester.tap(find.byKey(ScheduleSheet.spanModeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ScheduleSheet.dailyReminderRowKey), findsOneWidget);
      expect(find.byKey(ScheduleSheet.timeRowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.repeatRowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.todayKey), findsNothing);
      expect(find.byKey(ScheduleSheet.tomorrowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.noDateKey), findsNothing);
      expect(find.byIcon(Icons.event_note_outlined), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(ScheduleSheet.dailyReminderRowKey)).dy,
        lessThan(tester.getTopLeft(find.byKey(ScheduleSheet.calendarKey)).dy),
      );

      await tester.ensureVisible(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.tap(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ScheduleSheet.repeatRowKey), findsOneWidget);
      expect(find.byKey(ScheduleSheet.dailyReminderRowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.todayKey), findsNothing);
      expect(find.byKey(ScheduleSheet.tomorrowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.noDateKey), findsNothing);

      await tester.ensureVisible(find.byKey(ScheduleSheet.singleModeKey));
      await tester.tap(find.byKey(ScheduleSheet.singleModeKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.noDateKey));
      await tester.tap(find.byKey(ScheduleSheet.noDateKey));
      await tester.pumpAndSettle();
      expect(find.text('No date'), findsWidgets);
      expect(find.text('Pick a date to set time and reminder'), findsOneWidget);
      expect(find.byKey(ScheduleSheet.timeRowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.reminderRowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.repeatRowKey), findsNothing);
      expect(
        tester
            .widget<GestureDetector>(find.byKey(ScheduleSheet.repeatModeKey))
            .onTap,
        isNotNull,
      );
      await tester.ensureVisible(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.tap(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ScheduleSheet.repeatModeKey), findsOneWidget);
      expect(find.text('Pick a date to set time and reminder'), findsOneWidget);
      expect(find.byKey(ScheduleSheet.repeatRowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.todayKey), findsNothing);
    });

    testWidgets('C03 可以先选连续多日，再选开始日期', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        ScheduleSheet(
          strings: en,
          now: wed,
          initial: const ScheduleSelection(),
        ),
      );

      await tester.tap(find.byKey(ScheduleSheet.spanModeKey));
      await tester.pumpAndSettle();
      expect(find.text('Pick a date to set time and reminder'), findsOneWidget);
      expect(find.byKey(ScheduleSheet.todayKey), findsNothing);
      expect(find.byKey(ScheduleSheet.tomorrowKey), findsNothing);
      expect(find.byKey(ScheduleSheet.noDateKey), findsNothing);
    });

    testWidgets('C03 连续多日可在日历上点选开始与结束日期', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        ScheduleSheet(
          strings: en,
          now: wed,
          initial: const ScheduleSelection(),
        ),
      );

      Color? dayColor(String day) {
        final Container cell = tester.widget<Container>(
          find
              .ancestor(of: find.text(day), matching: find.byType(Container))
              .first,
        );
        return (cell.decoration! as BoxDecoration).color;
      }

      await tester.tap(find.byKey(ScheduleSheet.spanModeKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('12'));
      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();
      expect(dayColor('12'), AppSemanticColors.light.bgPrimary);
      expect(dayColor('13'), isNull);

      await tester.ensureVisible(find.text('16'));
      await tester.tap(find.text('16'));
      await tester.pumpAndSettle();
      expect(dayColor('12'), AppSemanticColors.light.bgPrimary);
      expect(dayColor('13'), AppSemanticColors.light.bgPrimarySubtle);
      expect(dayColor('16'), AppSemanticColors.light.accentPurple);
      final Rect middleA = tester.getRect(
        find
            .ancestor(of: find.text('13'), matching: find.byType(Container))
            .first,
      );
      final Rect middleB = tester.getRect(
        find
            .ancestor(of: find.text('14'), matching: find.byType(Container))
            .first,
      );
      expect(middleA.right, closeTo(middleB.left, 0.01));
      expect(find.byIcon(Icons.event_note_outlined), findsNothing);
    });

    testWidgets('C04 时间与提醒：滚轮、时长胶囊与提醒单选', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        TimeReminderSheet(
          strings: en,
          date: wed,
          now: wed,
          time: const TimeOfDay(hour: 13, minute: 0),
          durationMinutes: 60,
          reminder: ReminderOption.tenMinutesBefore,
        ),
      );

      expect(find.text('Time & reminder'), findsOneWidget);
      expect(find.byKey(TimeReminderSheet.timeWheelKey), findsOneWidget);
      expect(find.text('1:00 - 2:00 PM'), findsOneWidget);
      expect(find.text('No reminder'), findsOneWidget);
      await tester.tap(find.text('No reminder'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, 'No reminder'),
            )
            .selected,
        isTrue,
      );

      // 五枚时长胶囊按内容宽度排成多行，不能被 Wrap 拉满整行。
      final Rect chip = tester.getRect(
        find
            .ancestor(of: find.text('15m'), matching: find.byType(Container))
            .first,
      );
      expect(chip.width, lessThan(120));

      await tester.tap(find.text('30m'));
      await tester.pumpAndSettle();
      expect(find.text('1:00 - 1:30 PM'), findsOneWidget);

      await tester.ensureVisible(find.text('1 hour before'));
      await tester.tap(find.text('1 hour before'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, '1 hour before'),
            )
            .selected,
        isTrue,
      );

      await tester.ensureVisible(find.text('1 hour before'));
      expect(find.text('Remind me at a place'), findsNothing);
    });

    testWidgets('C04 时间太近：提前提醒置灰并回落到到点提醒', (WidgetTester tester) async {
      final DateTime now = DateTime(2025, 11, 12, 12, 55);
      await _pumpDesign(
        tester,
        TimeReminderSheet(
          strings: en,
          date: now,
          now: now,
          time: const TimeOfDay(hour: 13, minute: 0),
          durationMinutes: 60,
          reminder: ReminderOption.tenMinutesBefore,
        ),
      );

      // 距离 13:00 只剩 5 分钟：提前 10 分钟与提前 1 小时都会落到过去。
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, 'At 1 PM'),
            )
            .selected,
        isTrue,
      );
      expect(
        find.text('Too close to now for advance reminders'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, '10 minutes before'),
            )
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, '1 hour before'),
            )
            .enabled,
        isFalse,
      );

      await tester.ensureVisible(find.text('10 minutes before'));
      await tester.tap(find.text('10 minutes before'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, '10 minutes before'),
            )
            .selected,
        isFalse,
      );
      expect(
        tester
            .widget<CaptureRadioRow>(
              find.widgetWithText(CaptureRadioRow, 'At 1 PM'),
            )
            .selected,
        isTrue,
      );
    });

    test('C05 重复副标题使用任务开始日且中文不重复「周」', () {
      final AppStrings zh = AppStrings(const Locale('zh'));
      expect(zh.captureRepeatWeeklyOn(wed), '每周三');
      expect(zh.captureRepeatMonthlyOn(wed), '每月 12 日');
    });

    testWidgets('C05 重复：工作日选中，接下来三次跳过周末', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        RepeatSheet(
          strings: en,
          now: wed,
          initial: const RepeatSetting(kind: RepeatKind.weekdays),
        ),
      );

      expect(find.text('Every weekday'), findsOneWidget);
      expect(find.text('Mon to Fri'), findsOneWidget);
      expect(find.byKey(RepeatSheet.customCardKey), findsOneWidget);
      expect(
        find.text('Next: Thu Nov 13, Fri Nov 14, Mon Nov 17'),
        findsOneWidget,
      );

      // Custom 卡片里 7 颗周几；默认周一至周五选中。
      for (final String day in <String>['M', 'T', 'W', 'T', 'F', 'S', 'S']) {
        expect(find.text(day), findsWidgets);
      }

      await tester.tap(find.text('Every day'));
      await tester.pumpAndSettle();
      expect(
        find.text('Next: Thu Nov 13, Fri Nov 14, Sat Nov 15'),
        findsOneWidget,
      );
    });

    testWidgets('C05 重复规则与预览锚定任务开始日，而不是今天', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        RepeatSheet(
          strings: en,
          now: wed,
          startOn: DateTime(2025, 11, 14),
          initial: const RepeatSetting(kind: RepeatKind.weekly),
        ),
      );
      expect(find.text('Every Friday'), findsOneWidget);
      expect(find.text('On Wednesday'), findsNothing);
      expect(
        find.text('Next: Fri Nov 21, Fri Nov 28, Fri Dec 5'),
        findsOneWidget,
      );

      await tester.tap(find.text('Every month'));
      await tester.pumpAndSettle();
      expect(find.text('On day 14'), findsOneWidget);
      expect(find.text('On the 12th'), findsNothing);
    });

    testWidgets('C05 总次数包含开始日，预览不再多算一次', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        RepeatSheet(
          strings: en,
          now: wed,
          startOn: wed,
          initial: const RepeatSetting(
            kind: RepeatKind.daily,
            end: RepeatEnd.afterCount,
            count: 2,
          ),
        ),
      );
      expect(find.text('Next: Thu Nov 13'), findsOneWidget);
      expect(find.text('Next: Thu Nov 13, Fri Nov 14'), findsNothing);
      expect(find.text('Includes the first occurrence'), findsOneWidget);
    });

    testWidgets('C05 结束条件：指定日期与次数控件可编辑', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        RepeatSheet(
          strings: en,
          now: wed,
          initial: RepeatSetting(
            kind: RepeatKind.daily,
            end: RepeatEnd.onDate,
            endOn: DateTime(2026, 11, 30),
          ),
        ),
      );

      expect(find.byKey(RepeatSheet.endDateKey), findsOneWidget);
      expect(find.text('Nov 30, 2026'), findsOneWidget);
      expect(
        find.text('Next: Thu Nov 13, Fri Nov 14, Sat Nov 15'),
        findsOneWidget,
      );

      await tester.tap(find.text('10 total'));
      await tester.pumpAndSettle();
      expect(find.byKey(RepeatSheet.endDateKey), findsNothing);
      expect(find.byKey(RepeatSheet.countPlusKey), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('Includes the first occurrence'), findsOneWidget);

      await tester.tap(find.byKey(RepeatSheet.countPlusKey));
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget);
      expect(find.text('11 total'), findsOneWidget);
    });

    testWidgets('C06 优先级与标签：默认两枚选中，可搜索与新建', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        PriorityLabelsSheet(
          strings: en,
          priority: TaskPriority.p1,
          labels: <String>['deep-work', 'writing'],
        ),
      );

      expect(find.text('Priority & labels'), findsOneWidget);
      expect(find.text('Urgent'), findsOneWidget);
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.text('calls'));
      await tester.pumpAndSettle();
      expect(find.text('3 selected'), findsOneWidget);

      await tester.enterText(
        find.byKey(PriorityLabelsSheet.filterKey),
        'focus',
      );
      await tester.pumpAndSettle();
      expect(find.text('Create “focus”'), findsOneWidget);
      await tester.tap(find.byKey(PriorityLabelsSheet.createKey));
      await tester.pumpAndSettle();
      expect(find.text('4 selected'), findsOneWidget);
      expect(find.text('focus'), findsOneWidget);
    });

    testWidgets('C06 键盘弹起时弹层整体上移，不遮挡标签搜索', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          const Locale('en'),
          Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => PriorityLabelsSheet.show(
                    context,
                    strings: en,
                    priority: TaskPriority.p1,
                    labels: <String>['deep-work', 'writing'],
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      // CaptureSheetScaffold 自带一层 AnchorSheet，show 里还有一层外壳；
      // 取外层，它决定弹层贴在键盘上方的位置。
      final Rect sheet = tester.getRect(find.byKey(AnchorSheet.sheetKey).first);
      expect(sheet.bottom, lessThanOrEqualTo(874 - 300));
      expect(
        tester.getRect(find.byKey(PriorityLabelsSheet.filterKey)).bottom,
        lessThanOrEqualTo(874 - 300),
      );
    });

    testWidgets('C07 任务详情：属性卡、子任务、操作栏，勾选写回 store', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      final TaskDetailStore store = TaskDetailStore(now: wed);
      await _pumpDesign(
        tester,
        TaskDetailPage(task: task, store: store, now: wed),
      );

      expect(find.text('Draft Q4 launch brief'), findsOneWidget);
      expect(find.textContaining('One page for the team'), findsOneWidget);
      expect(find.text('Today, 1:00 PM'), findsOneWidget);
      expect(find.text('At 1 PM'), findsOneWidget);
      expect(find.text('P1 Urgent'), findsOneWidget);
      expect(find.text('deep-work'), findsOneWidget);
      expect(find.text('writing'), findsOneWidget);
      expect(find.text('2/4'), findsOneWidget);
      expect(find.text('Collect goals from Jonah'), findsOneWidget);
      expect(find.text('Focus for 25 min'), findsOneWidget);

      await tester.tap(find.byKey(TaskDetailPage.checkboxKey));
      await tester.pumpAndSettle();
      expect(store.detailFor(task).done, isTrue);

      // 「设为当前焦点」开关直接写回详情（真实接口会清掉同日其他高亮）。
      expect(store.detailFor(task).isHighlighted, isTrue);
      await tester.ensureVisible(
        find.byKey(const Key('task_detail_highlight_switch')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('task_detail_highlight_switch')));
      await tester.pumpAndSettle();
      expect(store.detailFor(task).isHighlighted, isFalse);

      // 点 Subtasks 标题进入 C08。
      await tester.tap(find.text('Subtasks'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskSubtasksPage), findsOneWidget);
      expect(find.text('Files & links'), findsOneWidget);
    });

    testWidgets('C07 任务详情：当前焦点入选理由展示全文', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      final TaskDetailStore store = TaskDetailStore(now: wed);
      const String reason = 'P1 适配任务，直接安排在今天下午，完成后再提交商店版本';
      await _pumpDesign(
        tester,
        TaskDetailPage(task: task, store: store, now: wed, focusReason: reason),
      );

      final Finder focusReasonCard = find.byKey(TaskDetailPage.focusReasonKey);
      expect(focusReasonCard, findsOneWidget);
      expect(find.text(en.taskDetailFocusReason), findsOneWidget);
      expect(find.text(reason), findsOneWidget);
      expect(tester.widget<Text>(find.text(reason)).maxLines, isNull);

      final Container card = tester.widget<Container>(focusReasonCard);
      expect(
        (card.decoration! as BoxDecoration).color,
        AppSemanticColors.light.accentSkySubtle,
      );
      final Icon icon = tester.widget<Icon>(
        find.descendant(
          of: focusReasonCard,
          matching: find.byIcon(Icons.auto_awesome_outlined),
        ),
      );
      expect(icon.color, AppSemanticColors.light.accentSky);
    });

    testWidgets('C07 任务详情：点标题就地改名，点描述进入编辑', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      final TaskDetailStore store = TaskDetailStore(now: wed);
      TaskDetail? last;
      await _pumpDesign(
        tester,
        TaskDetailPage(
          task: task,
          store: store,
          now: wed,
          onChanged: (TaskDetail detail) => last = detail,
        ),
      );

      // 标题：点一下变成输入框，回车保存。
      await tester.tap(find.byKey(TaskDetailPage.titleKey));
      await tester.pumpAndSettle();
      expect(find.byKey(TaskDetailPage.titleFieldKey), findsOneWidget);

      await tester.enterText(find.byKey(TaskDetailPage.titleFieldKey), '新的任务名');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byKey(TaskDetailPage.titleFieldKey), findsNothing);
      expect(find.text('新的任务名'), findsOneWidget);
      expect(store.detailFor(task).titleKey, '新的任务名');
      expect(last?.titleKey, '新的任务名');

      // 描述：点正文打开编辑抽屉，保存后回写。
      await tester.tap(find.byKey(TaskDetailPage.descriptionKey));
      await tester.pumpAndSettle();
      expect(find.byKey(TaskDetailPage.descriptionFieldKey), findsOneWidget);

      await tester.enterText(
        find.byKey(TaskDetailPage.descriptionFieldKey),
        '补充说明：先跟设计确认版式。',
      );
      await tester.tap(find.byKey(TaskDetailPage.descriptionSaveKey));
      await tester.pumpAndSettle();

      expect(store.detailFor(task).descriptionKey, '补充说明：先跟设计确认版式。');
      expect(find.text('补充说明：先跟设计确认版式。'), findsOneWidget);
      expect(last?.descriptionKey, '补充说明：先跟设计确认版式。');
    });

    testWidgets('C07 重复任务：更多菜单可跳过本次', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      final TaskDetailStore store = TaskDetailStore(now: wed);
      int skipped = 0;
      await _pumpDesign(
        tester,
        TaskDetailPage(
          task: task,
          store: store,
          now: wed,
          onSkip: () async => skipped += 1,
        ),
      );

      await tester.tap(find.byKey(TaskDetailPage.moreKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TaskDetailPage.moreSkipKey));
      await tester.pumpAndSettle();

      expect(skipped, 1);
    });

    testWidgets('C08 子任务与文件：服务端附件、接受建议、行内新增子任务', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      final TaskDetailStore store = TaskDetailStore(now: wed);
      final _FakeCollaborationApi api = _FakeCollaborationApi(
        attachments: <TaskAttachmentData>[
          TaskAttachmentData(
            id: 'a1',
            taskId: task.id,
            name: 'launch-brief.docx',
            contentType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            sizeBytes: 2048,
            downloadPath: '/app/attachments/a1',
            createdAt: DateTime(2026, 3, 2, 9),
            uploader: const CommentAuthorData(
              id: 'user-2',
              displayName: 'Jonah Price',
            ),
          ),
          TaskAttachmentData(
            id: 'a2',
            taskId: task.id,
            name: 'brand-guidelines.pdf',
            contentType: 'application/pdf',
            sizeBytes: 4404019,
            downloadPath: '/app/attachments/a2',
            createdAt: DateTime(2026, 3, 2, 9, 30),
          ),
        ],
      );
      await _pumpDesign(
        tester,
        TaskSubtasksPage(task: task, store: store, now: wed, api: api),
      );
      await tester.pumpAndSettle();

      expect(find.text('Suggested by HostBox'), findsOneWidget);
      expect(find.text('Add launch timeline table'), findsOneWidget);
      expect(find.text('launch-brief.docx'), findsOneWidget);
      expect(find.text('brand-guidelines.pdf'), findsOneWidget);
      expect(find.text('2 KB · Jonah Price'), findsOneWidget);

      await tester.longPress(find.text('launch-brief.docx'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this attachment?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('launch-brief.docx'), findsNothing);
      expect(api.attachments.length, 1);

      await tester.tap(find.byKey(const Key('suggestion_add_0')));
      await tester.pumpAndSettle();
      expect(store.detailFor(task).subtasks.length, 5);
      expect(find.text('2/5'), findsOneWidget);

      await tester.tap(find.byKey(TaskSubtasksFullCard.addRowKey));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(TaskSubtasksFullCard.addFieldKey),
        'Send recap email',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(store.detailFor(task).subtasks.length, 6);
      expect(find.text('Send recap email'), findsOneWidget);
      expect(find.text('2/6'), findsOneWidget);
    });

    testWidgets('C09 动态：服务端事件 + 评论，发评论写回 API', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      final _FakeCollaborationApi api = _FakeCollaborationApi(
        comments: <TaskCommentData>[
          TaskCommentData(
            id: 'c1',
            taskId: task.id,
            body: 'Goals are in the doc.',
            author: const CommentAuthorData(
              id: 'user-2',
              displayName: 'Jonah Price',
            ),
            createdAt: DateTime(2026, 3, 2, 9, 12),
          ),
        ],
        activity: <TaskActivityData>[
          TaskActivityData(
            id: 'e1',
            kind: 'updated',
            summary: 'Set priority to P1',
            actor: const CommentAuthorData(
              id: 'user-1',
              displayName: 'Riley Carter',
            ),
            createdAt: DateTime(2026, 3, 2, 9),
          ),
        ],
      );
      await _pumpDesign(tester, TaskActivityPage(task: task, api: api));
      await tester.pumpAndSettle();

      expect(find.text('Activity'), findsOneWidget);
      expect(find.textContaining('Set priority to P1'), findsOneWidget);
      expect(find.text('Jonah Price'), findsOneWidget);
      expect(find.textContaining('Goals are in the doc'), findsOneWidget);

      await tester.enterText(
        find.byKey(TaskActivityPage.commentFieldKey),
        'Looks good to me',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TaskActivityPage.sendKey));
      await tester.pumpAndSettle();
      expect(find.text('Looks good to me'), findsOneWidget);
      expect(find.text('Riley Carter'), findsWidgets);
      expect(api.comments.length, 2);
    });

    testWidgets('C09 键盘弹起时评论框与发送按钮仍在键盘上方', (WidgetTester tester) async {
      final TodayTask task = todaySampleTasks().first;
      await _pumpDesign(
        tester,
        TaskActivityPage(task: task, api: _FakeCollaborationApi()),
      );

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      const double keyboardTop = 874 - 300;
      final Rect field = tester.getRect(
        find.byKey(TaskActivityPage.commentFieldKey),
      );
      final Rect send = tester.getRect(find.byKey(TaskActivityPage.sendKey));
      expect(field.bottom, lessThanOrEqualTo(keyboardTop));
      expect(send.bottom, lessThanOrEqualTo(keyboardTop));
    });

    testWidgets('C01 点「Schedule」chip 打开 C03，选完日期回填 chip', (
      WidgetTester tester,
    ) async {
      await _pumpDesign(tester, const HomePage());

      await tester.tap(find.byKey(AnchorTabBar.captureKey));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('capture_chip_schedule')), findsOneWidget);

      await tester.tap(find.byKey(const Key('capture_chip_schedule')));
      await tester.pumpAndSettle();
      expect(find.byType(ScheduleSheet), findsOneWidget);

      await tester.tap(find.byKey(ScheduleSheet.todayKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CaptureSheetScaffold.doneKey));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('capture_chip_date')), findsOneWidget);
      expect(find.text('1 detail found'), findsOneWidget);
    });

    testWidgets('C01 重新打开安排保留时长与重复规则', (WidgetTester tester) async {
      await _pumpDesign(tester, const HomePage());
      await tester.tap(find.byKey(AnchorTabBar.captureKey));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(CaptureInput.fieldKey),
        'Weekly review',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('capture_chip_schedule')));
      await tester.pumpAndSettle();
      expect(find.byType(ScheduleSheet), findsOneWidget);
      await tester.tap(find.byKey(ScheduleSheet.todayKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ScheduleSheet.timeRowKey), findsOneWidget);
      await tester.ensureVisible(find.byKey(ScheduleSheet.timeRowKey));
      await tester.tap(find.byKey(ScheduleSheet.timeRowKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30m'));
      await tester.tap(
        find.descendant(
          of: find.byType(TimeReminderSheet),
          matching: find.byKey(CaptureSheetScaffold.doneKey),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.tap(find.byKey(ScheduleSheet.repeatModeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CaptureSheetScaffold.doneKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('capture_chip_date')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(ScheduleSheet.repeatRowKey));
      expect(
        find.descendant(
          of: find.byKey(ScheduleSheet.repeatRowKey),
          matching: find.text('Every day'),
        ),
        findsOneWidget,
      );
      final Finder timeValues = find.descendant(
        of: find.byKey(ScheduleSheet.timeRowKey),
        matching: find.byType(Text),
      );
      expect(tester.widget<Text>(timeValues.last).data, '9:00 - 9:30 AM');
    });

    testWidgets('B01 点任务卡进入 C07，勾选完成后返回同步 Today', (WidgetTester tester) async {
      await _pumpDesign(tester, const TodayPage());

      await tester.tap(find.text('Draft Q4 launch brief'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskDetailPage), findsOneWidget);

      await tester.tap(find.byKey(TaskDetailPage.checkboxKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.byType(TodayPage), findsOneWidget);
      final Text title = tester.widget<Text>(
        find.text('Draft Q4 launch brief'),
      );
      expect(title.style?.decoration, TextDecoration.lineThrough);
    });
  });

  group('H · AI Assistant', () {
    Future<void> openAssistant(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byType(TodayHeader),
          matching: find.text('Ask'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AssistantHomePage), findsOneWidget);
    }

    testWidgets('B01 Ask 打开 H01：四张动作卡，无历史时不显示最近对话', (
      WidgetTester tester,
    ) async {
      await _pumpDesign(tester, const HomePage(), auth: await _betaAuth());
      await openAssistant(tester);

      expect(find.text('What should we sort out?'), findsOneWidget);
      expect(find.byKey(AssistantHomePage.planKey), findsOneWidget);
      expect(find.byKey(AssistantHomePage.breakdownKey), findsOneWidget);
      expect(find.byKey(AssistantHomePage.brainDumpKey), findsOneWidget);
      expect(find.byKey(AssistantHomePage.rebalanceKey), findsOneWidget);
      expect(find.byKey(AssistantHomePage.seeAllKey), findsNothing);
      expect(find.text('Recent'), findsNothing);
    });

    testWidgets('H01 最近对话来自真实历史，发问后追加并支持展开', (WidgetTester tester) async {
      final AppSettings settings = AppSettings();
      for (int i = 0; i < 3; i++) {
        settings.recordAssistantRecent('Earlier question $i');
      }
      await _pumpDesign(
        tester,
        const HomePage(),
        settings: settings,
        auth: await _betaAuth(),
      );
      await openAssistant(tester);

      // 默认只展示最近 2 条，且最新的在前。
      expect(find.text('Earlier question 2'), findsOneWidget);
      expect(find.text('Earlier question 1'), findsOneWidget);
      expect(find.text('Earlier question 0'), findsNothing);

      await tester.tap(find.byKey(AssistantHomePage.seeAllKey));
      await tester.pumpAndSettle();
      expect(find.text('Earlier question 0'), findsOneWidget);
      expect(find.text('Show less'), findsOneWidget);

      // 从底部输入条发一个新问题，返回后它出现在最前面。
      await tester.enterText(
        find.byType(TextField).last,
        'What should I focus on?',
      );
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(
        settings.assistantRecents.first.question,
        'What should I focus on?',
      );
      expect(find.text('What should I focus on?'), findsOneWidget);
    });

    testWidgets('H01 麦克风复用语音抽屉，确认后回填输入框', (WidgetTester tester) async {
      VoiceCaptureSheet.debugSessionFactory = () =>
          _FakeVoiceSession('plan my week');
      addTearDown(() => VoiceCaptureSheet.debugSessionFactory = null);

      await _pumpDesign(tester, const HomePage(), auth: await _betaAuth());
      await openAssistant(tester);

      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      // 声波是循环动画，不能 pumpAndSettle（永远不静止）。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(VoiceCaptureSheet.sheetKey), findsOneWidget);

      await tester.tap(find.byKey(VoiceCaptureSheet.confirmKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      final TextField field = tester.widget<TextField>(
        find.byType(TextField).last,
      );
      expect(field.controller?.text, 'plan my week');
    });

    testWidgets('H02 调接口生成计划，接受后写回 Today', (WidgetTester tester) async {
      final TodayTask first = todaySampleTasks().first;
      final _FakeAssistantApi assistant = _FakeAssistantApi();
      await _pumpDesign(
        tester,
        Scaffold(
          body: TodayPage(
            initialTasks: <TodayTask>[first],
            assistantApi: assistant,
          ),
        ),
        auth: await _betaAuth(),
      );
      await openAssistant(tester);

      await tester.tap(find.byKey(AssistantHomePage.planKey));
      // 生成页按 450ms 点亮一步，不能用 pumpAndSettle 等它稳定。
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Planning'), findsOneWidget);
      expect(find.text('Draft plan'), findsOneWidget);
      expect(assistant.calls, 1);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Here is your'), findsOneWidget);
      expect(find.text('Deep work: Q4 launch brief'), findsOneWidget);
      expect(find.text('90 min'), findsOneWidget);
      expect(find.text('2 kept'), findsOneWidget);

      await tester.tap(find.byKey(AssistantPlanFlowPage.acceptKey));
      await tester.pumpAndSettle();
      expect(find.text('Plan accepted'), findsOneWidget);
      expect(find.text('Deep work: Q4 launch brief'), findsOneWidget);
      expect(find.text('Review homepage copy'), findsOneWidget);
    });

    testWidgets('H04 精简步骤 / 隐藏时间联动总结与按钮条数', (WidgetTester tester) async {
      // 无 AuthScope 时页面走内置示例数据（AI 入口只对内测账号开放，
      // 这里直接挂入口，验证页面交互与回传结果）。
      AssistantOutcome? outcome;
      await _pumpDesign(
        tester,
        Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  outcome = await AssistantBreakdownPage.show(
                    context,
                    strings: AppStrings(const Locale('en')),
                    inboxStore: InboxStore(),
                  );
                },
                child: const Text('open breakdown'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open breakdown'));
      await tester.pumpAndSettle();
      expect(find.byType(AssistantBreakdownPage), findsOneWidget);
      expect(
        find.text(
          '5 steps, about 1h 25m in total. '
          'Booking first, since Saturday tables go fast.',
        ),
        findsOneWidget,
      );
      expect(find.text('Add 4 subtasks'), findsOneWidget);

      await tester.tap(find.byKey(AssistantBreakdownPage.fewerKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 steps, about 30 min'), findsOneWidget);
      expect(find.text('Add 3 subtasks'), findsOneWidget);

      await tester.tap(find.byKey(AssistantBreakdownPage.timesKey));
      await tester.pumpAndSettle();
      expect(find.text('Add times'), findsOneWidget);
      expect(find.text('15 min · Today'), findsNothing);

      await tester.tap(find.byKey(AssistantBreakdownPage.addKey));
      await tester.pumpAndSettle();
      // 页面只负责回传结果，落地提示由 Today 层展示。
      expect(outcome?.effect, AssistantEffect.subtasksAdded);
      expect(outcome?.count, 3);
      expect(find.byType(AssistantBreakdownPage), findsNothing);
    });

    testWidgets('H05 Select all 与写入 Inbox 走同一份 store', (
      WidgetTester tester,
    ) async {
      final InboxStore store = InboxStore();
      AssistantOutcome? outcome;
      await _pumpDesign(
        tester,
        Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  outcome = await AssistantBrainDumpPage.show(
                    context,
                    strings: AppStrings(const Locale('en')),
                    inboxStore: store,
                  );
                },
                child: const Text('open dump'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open dump'));
      await tester.pumpAndSettle();
      expect(find.byType(AssistantBrainDumpPage), findsOneWidget);
      expect(find.text('Found 5 tasks'), findsOneWidget);
      expect(find.text('Add 5 tasks to Inbox'), findsOneWidget);

      await tester.tap(find.byKey(AssistantBrainDumpPage.selectAllKey));
      await tester.pumpAndSettle();
      expect(find.text('Add 0 tasks to Inbox'), findsOneWidget);

      await tester.tap(find.byKey(AssistantBrainDumpPage.addKey));
      await tester.pumpAndSettle();
      expect(find.text('Select at least one task'), findsOneWidget);
      // 等提示条消失，否则它盖住底部按钮，下一次点击会打到提示条上。
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AssistantBrainDumpPage.selectAllKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AssistantBrainDumpPage.addKey));
      await tester.pumpAndSettle();
      // 页面负责回传结果，任务已写进传入的同一份 store。
      expect(outcome?.effect, AssistantEffect.inboxAdded);
      expect(outcome?.count, 5);

      // Inbox 示例数据里本来就有一条同名任务，dump 再加一条 → 两条。
      const AppStrings s = AppStrings(Locale('en'));
      final int sameTitle = store.allOpenTasks
          .where(
            (InboxTask t) =>
                s.inboxTaskTitle(t.titleKey) == 'Call landlord about the sink',
          )
          .length;
      expect(sameTitle, 2);
    });

    testWidgets('H06 开关联动条数，Move 4 tasks 回执', (WidgetTester tester) async {
      AssistantOutcome? outcome;
      await _pumpDesign(
        tester,
        Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  outcome = await AssistantRebalancePage.show(
                    context,
                    strings: AppStrings(const Locale('en')),
                    inboxStore: InboxStore(),
                  );
                },
                child: const Text('open rebalance'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open rebalance'));
      await tester.pumpAndSettle();
      expect(find.text('Move 3 tasks'), findsOneWidget);
      expect(
        find.text('Thursday drops to 5h and fits your free time'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(AssistantRebalancePage.toggleKey(3)));
      await tester.pumpAndSettle();
      expect(find.text('Move 4 tasks'), findsOneWidget);

      await tester.tap(find.byKey(AssistantRebalancePage.moveKey));
      await tester.pumpAndSettle();
      expect(outcome?.effect, AssistantEffect.rebalanced);
      expect(outcome?.count, 4);
    });

    testWidgets('H07 对话：Move to Monday 与继续提问', (WidgetTester tester) async {
      final AppSettings settings = AppSettings();
      settings.recordAssistantRecent(
        'What can I push to next week?',
        rich: true,
      );
      await _pumpDesign(
        tester,
        AssistantHomePage(
          strings: AppStrings(const Locale('en')),
          day: DateTime(2026, 11, 17),
          inboxStore: InboxStore(),
        ),
        settings: settings,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('What can I push to next week?'));
      await tester.pumpAndSettle();
      expect(find.byType(AssistantChatPage), findsOneWidget);
      expect(
        find.text(
          'These 3 have no deadline this week and nobody is waiting on them:',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(AssistantChatPage.moveMondayKey));
      await tester.pumpAndSettle();
      expect(find.text('Moved to Monday'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Plan Friday');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(
        find.text('On it. I will keep everything unchanged until you accept.'),
        findsOneWidget,
      );
      expect(find.text('Plan Friday'), findsOneWidget);
    });

    testWidgets('H07 注入接口后展示真实回复', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(
        tester,
        AssistantChatPage(
          strings: AppStrings(const Locale('en')),
          question: 'What should I do first?',
          inboxStore: store,
          api: _FakeAssistantApi(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('What should I do first?'), findsOneWidget);
      expect(find.text('收到。'), findsOneWidget);
    });

    testWidgets('H04 注入接口后展示模型拆解步骤', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(
        tester,
        AssistantBreakdownPage(
          strings: AppStrings(const Locale('en')),
          inboxStore: store,
          api: _FakeAssistantApi(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('拆成 2 步。'), findsOneWidget);
      expect(find.text('收集材料'), findsOneWidget);
      expect(find.text('完成初稿'), findsOneWidget);
      expect(find.text('Add 2 subtasks'), findsOneWidget);
    });

    testWidgets('H05 注入接口后识别随手记', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(
        tester,
        AssistantBrainDumpPage(
          strings: AppStrings(const Locale('en')),
          inboxStore: store,
          api: _FakeAssistantApi(),
        ),
      );
      await tester.enterText(
        find.byKey(AssistantBrainDumpPage.noteKey),
        'Reply to the client tomorrow',
      );
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();
      expect(find.text('回复客户邮件'), findsOneWidget);
      expect(find.text('Add 1 task to Inbox'), findsOneWidget);
    });

    testWidgets('H06 无建议时展示接口总结且按钮为 0', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(
        tester,
        AssistantRebalancePage(
          strings: AppStrings(const Locale('en')),
          inboxStore: store,
          api: _FakeAssistantApi(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('把任务挪出高峰日。'), findsOneWidget);
      expect(find.text('Move 0 tasks'), findsOneWidget);
    });
  });

  group('J · Sharing', () {
    testWidgets('J01 成员页：角色抽屉与重发邀请', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(tester, MembersPage(store: store, projectId: 'q4'));

      expect(find.text('Q4 Launch members'), findsOneWidget);
      expect(find.text('Riley Carter (you)'), findsOneWidget);
      expect(find.text('sam.ortiz@gmail.com'), findsOneWidget);
      expect(find.text('Invited 2 days ago · Viewer'), findsOneWidget);

      // 编辑者角色用抽屉改，选中项打勾后行内胶囊跟着变。
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('sharing_member_jonah')),
          matching: find.text('Editor'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Change role'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sharing_option_1')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('sharing_member_jonah')),
          matching: find.text('Viewer'),
        ),
        findsOneWidget,
      );

      // 重发回执。
      await tester.tap(find.text('Resend'));
      await tester.pumpAndSettle();
      expect(find.text('Invite resent'), findsOneWidget);
    });

    testWidgets('J02 邀请页：预填邀请语、邮箱标签与角色', (WidgetTester tester) async {
      await _pumpDesign(
        tester,
        const InvitePage(projectName: 'Q4 Launch', projectId: 'q4'),
      );

      expect(find.text('Invite to Q4 Launch'), findsOneWidget);
      expect(
        find.text('Adding you to Q4 Launch so you can grab tasks.'),
        findsOneWidget,
      );

      // 手输邮箱按回车加入标签。
      await tester.enterText(
        find.byKey(InvitePage.inputKey),
        'diego@ruiz.design',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('diego@ruiz.design'), findsOneWidget);

      // 角色胶囊切到 Viewer。
      await tester.tap(find.byKey(InvitePage.roleKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sharing_option_1')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(InvitePage.roleKey),
          matching: find.text('Viewer'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('J01 → J02：邀请发送后落成 Pending 行', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(tester, MembersPage(store: store, projectId: 'q4'));

      await tester.tap(find.byKey(MembersPage.inviteKey));
      await tester.pumpAndSettle();
      expect(find.byType(InvitePage), findsOneWidget);

      await tester.enterText(
        find.byKey(InvitePage.inputKey),
        'ava@northwind.co',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(InvitePage.sendKey));
      await tester.pumpAndSettle();

      expect(find.byType(MembersPage), findsOneWidget);
      expect(find.text('Sent 1 invite'), findsOneWidget);
      expect(find.text('ava@northwind.co'), findsOneWidget);
    });

    testWidgets('J03 分配任务：选中成员后写回 store 并弹回执', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(tester, ProjectPage(store: store, projectId: 'q4'));

      await tester.tap(find.text('Draft Q4 launch brief'));
      await tester.pumpAndSettle();

      expect(find.text('Assign task'), findsOneWidget);
      expect(find.text('Riley Carter'), findsOneWidget);
      expect(find.text('Assign to Riley Carter'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sharing_assign_member_maya')));
      await tester.pumpAndSettle();
      expect(find.text('Assign to Maya Lin'), findsOneWidget);

      await tester.tap(find.byKey(AssignTaskSheet.assignKey));
      await tester.pumpAndSettle();

      expect(find.text('Assigned to Maya Lin'), findsOneWidget);
      final InboxTask task = store.projectItems.firstWhere(
        (InboxTask t) => t.id == 'q4-1',
      );
      expect(task.assigneeKey, 'maya');
      // 列表行同步显示新的负责人（Hero image 原本就分给 Maya，共两处）。
      expect(find.text('Maya'), findsNWidgets(2));
    });

    testWidgets('项目页人员入口与看板卡片都能打开 J 页', (WidgetTester tester) async {
      final InboxStore store = InboxStore();
      await _pumpDesign(tester, ProjectPage(store: store, projectId: 'q4'));

      await tester.tap(find.byKey(const Key('project_members')));
      await tester.pumpAndSettle();
      expect(find.byType(MembersPage), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('project_avatars')));
      await tester.pumpAndSettle();
      expect(find.byType(MembersPage), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('project_view_board')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Legal review of pricing'));
      await tester.pumpAndSettle();
      expect(find.text('Assign task'), findsOneWidget);
    });
  });

  group('I · Insights', () {
    final DateTime today = DateTime(2026, 11, 12); // 周四，本周从 11 月 9 日开始

    testWidgets('I01 周洞察：真实数字、周切换、分享与 Block it', (WidgetTester tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await _pumpDesign(
        tester,
        WeeklyInsightsPage(store: _fakeInsightsStore()),
      );

      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Nov 9 - 15'), findsOneWidget);
      expect(find.text('26'), findsOneWidget);
      expect(find.text('+4 vs last week'), findsOneWidget);
      expect(find.text('Active days'), findsOneWidget);
      expect(find.text('9–12'), findsOneWidget);
      expect(find.text('4/4'), findsOneWidget);
      expect(find.text('4 done'), findsOneWidget);
      expect(find.text('Best: Tuesday'), findsOneWidget);

      // 往左翻到上周：所有数字一起换。
      await tester.tap(find.byKey(WeeklyInsightsPage.weekEarlierKey));
      await tester.pumpAndSettle();
      expect(find.text('Last week'), findsOneWidget);
      expect(find.text('Nov 2 - 8'), findsOneWidget);
      expect(find.text('22'), findsOneWidget);
      expect(find.text('-1 vs last week'), findsOneWidget);
      expect(find.text('Best: Wednesday'), findsOneWidget);

      // 右箭头只能在历史周往回走。
      await tester.tap(find.byKey(WeeklyInsightsPage.weekLaterKey));
      await tester.pumpAndSettle();
      expect(find.text('This week'), findsOneWidget);

      // Block it 切成已留出并给回执。
      await tester.tap(find.byKey(WeeklyInsightsPage.blockItKey));
      await tester.pumpAndSettle();
      expect(find.text('Marked your 9–12 focus window'), findsOneWidget);
      expect(find.text('Blocked'), findsOneWidget);

      // SnackBar 有 2 秒展示期，先让它退场，否则分享回执会排队。
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 分享复制本周摘要。
      await tester.tap(find.byKey(WeeklyInsightsPage.shareKey));
      await tester.pumpAndSettle();
      expect(find.text('Weekly summary copied'), findsOneWidget);
    });

    testWidgets('I01 入口与跳转：Profile → I01 → I03 / I02', (
      WidgetTester tester,
    ) async {
      await _pumpDesign(
        tester,
        const ProfilePage(),
        auth: await _signedInAuth(),
        insights: _fakeInsightsStore(),
        membership: await _membershipStore(expiresAt: DateTime(2027, 1, 1)),
      );

      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(find.byType(WeeklyInsightsPage), findsOneWidget);

      await tester.tap(find.byKey(WeeklyInsightsPage.tasksDoneCardKey));
      await tester.pumpAndSettle();
      expect(find.byType(CompletedLogPage), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(WeeklyInsightsPage.tasksByDayKey));
      await tester.pumpAndSettle();
      expect(find.byType(TrendsPage), findsOneWidget);
      expect(find.text('34'), findsOneWidget);
      expect(find.text('Up 18%'), findsOneWidget);
      expect(find.text('When you get things done'), findsOneWidget);

      await tester.tap(find.byKey(TrendsPage.periodKey(0)));
      await tester.pumpAndSettle();
      expect(find.text('26'), findsOneWidget);
      expect(find.text('Up 9%'), findsOneWidget);

      await tester.tap(find.byKey(TrendsPage.periodKey(2)));
      await tester.pumpAndSettle();
      expect(find.text('29'), findsOneWidget);
      expect(find.text('Up 24%'), findsOneWidget);

      await tester.tap(find.byKey(TrendsPage.calendarKey));
      await tester.pumpAndSettle();
      expect(find.byType(CompletedLogPage), findsOneWidget);
    });

    testWidgets('I03 完成记录：项目筛选、搜索与空态', (WidgetTester tester) async {
      // 加宽画布让所有项目胶囊同时可见，避免横向滚动影响点击。
      await _pumpDesign(
        tester,
        CompletedLogPage(store: _fakeInsightsStore(), today: today),
        size: const Size(900, 874),
      );

      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('All projects'), findsOneWidget);
      expect(find.text('Today, Nov 12'), findsOneWidget);
      expect(find.text('Wednesday, Nov 11'), findsOneWidget);
      expect(find.text('3 done'), findsNWidgets(2));
      expect(find.text('Reply to Maya about venue'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);

      // Studio 只留下两条记录，两天的计数都变成 1。
      await tester.tap(find.byKey(CompletedLogPage.filterKey('studio')));
      await tester.pumpAndSettle();
      expect(find.text('Book dentist checkup'), findsOneWidget);
      expect(find.text('Reply to Maya about venue'), findsOneWidget);
      expect(find.text('Update portfolio case study'), findsOneWidget);
      expect(find.text('Stretch for 10 minutes'), findsNothing);
      expect(find.text('Pay rent'), findsNothing);
      expect(find.text('2 done'), findsOneWidget);
      expect(find.text('1 done'), findsOneWidget);

      await tester.tap(find.byKey(CompletedLogPage.filterAllKey));
      await tester.pumpAndSettle();
      expect(find.text('3 done'), findsNWidgets(2));

      // 搜索与筛选取交集。
      await tester.tap(find.byKey(CompletedLogPage.searchKey));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(CompletedLogPage.searchFieldKey),
        'rent',
      );
      await tester.pumpAndSettle();
      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Reply to Maya about venue'), findsNothing);

      await tester.enterText(
        find.byKey(CompletedLogPage.searchFieldKey),
        'zzz',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(CompletedLogPage.emptyKey), findsOneWidget);

      await tester.tap(find.byKey(CompletedLogPage.searchClearKey));
      await tester.pumpAndSettle();
      expect(find.text('3 done'), findsNWidgets(2));
    });
  });

  // ── 登录页隐私同意门禁 ─────────────────────────────────────────────────────

  testWidgets('首次进入先同意隐私协议，同意后邮箱登录放行', (WidgetTester tester) async {
    final AppSettings settings = AppSettings();
    expect(settings.legalConsentAccepted, isFalse);

    await _pumpDesign(
      tester,
      WelcomePage(auth: await _auth()),
      settings: settings,
      locale: const Locale('zh'),
    );
    await tester.pumpAndSettle();

    // 未同意时唯一门禁是不可关闭的隐私 sheet。
    expect(find.byType(PrivacyConsentSheet), findsOneWidget);
    expect(settings.legalConsentAccepted, isFalse);

    // 同意后 sheet 关闭，同意状态落盘。
    await tester.tap(find.text('同意并继续'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyConsentSheet), findsNothing);
    expect(settings.legalConsentAccepted, isTrue);

    // 同意后点邮箱入口进入账号认证页。
    await tester.tap(find.text('通过邮箱或手机号继续'));
    await tester.pumpAndSettle();
    expect(find.byType(EmailAuthPage), findsOneWidget);
  });

  testWidgets('已同意时不再弹 sheet，邮箱入口直接可用', (WidgetTester tester) async {
    final AppSettings settings = AppSettings()..acceptLegalConsent();

    await _pumpDesign(
      tester,
      WelcomePage(auth: await _auth()),
      settings: settings,
      locale: const Locale('zh'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PrivacyConsentSheet), findsNothing);

    await tester.tap(find.text('通过邮箱或手机号继续'));
    await tester.pumpAndSettle();
    expect(find.byType(EmailAuthPage), findsOneWidget);
  });
}

/// Later 区块头里的任务计数（Day Ribbon 图例也有类似文字，要限定范围）。
Finder _laterCount(String text) =>
    find.descendant(of: find.byType(LaterHeader), matching: find.text(text));

/// B04 滑动卡片当前的水平位移（Transform.translate 的 x 平移量）。
double _swipeOffset(WidgetTester tester, Key cardKey) {
  final Finder transforms = find.descendant(
    of: find.byKey(cardKey),
    matching: find.byType(Transform),
  );
  expect(transforms, findsOneWidget);
  return tester.widget<Transform>(transforms).transform.storage[12];
}

/// 输入一个合法邮箱并提交，进入 A07 Verify 态。
Future<void> _toVerify(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(EmailStep.inputKey),
    'riley.carter@gmail.com',
  );
  await tester.tap(find.byKey(EmailStep.submitKey));
  await tester.pumpAndSettle();
}

/// 填完引导第一步的昵称 / 年龄 / 性别。
Future<void> _fillIdentity(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('setup_nickname_input')),
    'Riley',
  );
  await tester.enterText(find.byKey(const Key('setup_age_input')), '29');
  await tester.tap(find.byKey(const Key('setup_gender_0')));
  await tester.pumpAndSettle();
}

// ── I · Insights 假数据 ─────────────────────────────────────────────────────

InsightsStore _fakeInsightsStore() {
  final InsightsStore store = InsightsStore(api: _FakeInsightsApi());
  store.bindUser('test-user');
  return store;
}

class _FakeInsightsApi implements InsightsApi {
  @override
  Future<List<InsightsWeekData>> weeks({int count = 4}) async =>
      <InsightsWeekData>[
        InsightsWeekData(
          weekStart: DateTime(2026, 11, 9),
          weekEnd: DateTime(2026, 11, 15),
          tasksDone: 26,
          previousTasksDone: 22,
          days: const <int>[2, 10, 8, 6, 0, 0, 0],
          bestDay: 2,
          activeDays: 4,
          previousActiveDays: 3,
          top3Days: 4,
          top3Target: 4,
          peakStartHour: 9,
          peakEndHour: 12,
          peakCount: 4,
          insightKey: 'morning',
        ),
        InsightsWeekData(
          weekStart: DateTime(2026, 11, 2),
          weekEnd: DateTime(2026, 11, 8),
          tasksDone: 22,
          previousTasksDone: 23,
          days: const <int>[5, 4, 6, 4, 3, 0, 0],
          bestDay: 3,
          activeDays: 5,
          previousActiveDays: 4,
          top3Days: 3,
          top3Target: 7,
          peakStartHour: 9,
          peakEndHour: 12,
          peakCount: 5,
          insightKey: 'morning',
        ),
        InsightsWeekData(
          weekStart: DateTime(2026, 10, 26),
          weekEnd: DateTime(2026, 11, 1),
          tasksDone: 19,
          previousTasksDone: 20,
          days: const <int>[4, 3, 5, 3, 4, 0, 0],
          bestDay: 3,
          activeDays: 4,
          previousActiveDays: 4,
          top3Days: 2,
          top3Target: 7,
          peakStartHour: 15,
          peakEndHour: 18,
          peakCount: 3,
          insightKey: 'afternoon',
        ),
        InsightsWeekData(
          weekStart: DateTime(2026, 10, 19),
          weekEnd: DateTime(2026, 10, 25),
          tasksDone: 24,
          previousTasksDone: 18,
          days: const <int>[6, 5, 4, 5, 4, 0, 0],
          bestDay: 1,
          activeDays: 5,
          previousActiveDays: 3,
          top3Days: 3,
          top3Target: 7,
          peakStartHour: 9,
          peakEndHour: 12,
          peakCount: 6,
          insightKey: 'morning',
        ),
      ];

  @override
  Future<InsightsTrendsData> trends() async => InsightsTrendsData(
    periods: <InsightsPeriod, InsightsTrendPeriodData>{
      InsightsPeriod.fourWeeks: _trend(
        average: 26,
        changePct: 9,
        counts: const <int>[19, 24, 22, 26],
      ),
      InsightsPeriod.threeMonths: _trend(
        average: 34,
        changePct: 18,
        counts: const <int>[28, 31, 26, 34],
      ),
      InsightsPeriod.year: _trend(
        average: 29,
        changePct: 24,
        counts: const <int>[22, 25, 28, 31],
      ),
    },
  );

  @override
  Future<List<InsightsCompletionData>> completions({
    int days = 30,
    int limit = 200,
  }) async => <InsightsCompletionData>[
    _completion(
      id: 'c1',
      title: 'Book dentist checkup',
      projectId: 'studio',
      projectName: 'Studio',
      projectColor: 'purple',
      at: DateTime(2026, 11, 12, 9, 4),
    ),
    _completion(
      id: 'c2',
      title: 'Reply to Maya about venue',
      projectId: 'studio',
      projectName: 'Studio',
      projectColor: 'purple',
      at: DateTime(2026, 11, 12, 10, 22),
    ),
    _completion(
      id: 'c3',
      title: 'Stretch for 10 minutes',
      projectId: 'health',
      projectName: 'Health',
      projectColor: 'green',
      at: DateTime(2026, 11, 12, 18, 40),
    ),
    _completion(
      id: 'c4',
      title: 'Update portfolio case study',
      projectId: 'studio',
      projectName: 'Studio',
      projectColor: 'purple',
      at: DateTime(2026, 11, 11, 11, 15),
    ),
    _completion(
      id: 'c5',
      title: 'Pay rent',
      projectId: 'home',
      projectName: 'Home',
      projectColor: 'orange',
      at: DateTime(2026, 11, 11, 9, 30),
    ),
    _completion(
      id: 'c6',
      title: 'Call Mom',
      projectId: 'personal',
      projectName: 'Personal',
      projectColor: 'green',
      at: DateTime(2026, 11, 11, 20, 5),
    ),
  ];

  static InsightsTrendPeriodData _trend({
    required int average,
    required int changePct,
    required List<int> counts,
  }) => InsightsTrendPeriodData(
    average: average,
    changePct: changePct,
    counts: counts,
    starts: <DateTime>[
      for (int i = 0; i < counts.length; i++)
        DateTime(2026, 8, 17).add(Duration(days: 7 * i)),
    ],
    heat: <List<int>>[
      <int>[0, 0, 0, 2, 3, 1, 0, 0],
      <int>[0, 0, 1, 3, 2, 1, 0, 0],
      <int>[0, 0, 1, 2, 2, 1, 0, 0],
      <int>[0, 0, 0, 2, 1, 1, 0, 0],
      <int>[0, 0, 0, 1, 2, 0, 0, 0],
    ],
  );

  static InsightsCompletionData _completion({
    required String id,
    required String title,
    required String projectId,
    required String projectName,
    required String projectColor,
    required DateTime at,
  }) => InsightsCompletionData(
    id: id,
    title: title,
    priority: 2,
    projectId: projectId,
    projectName: projectName,
    projectColor: projectColor,
    completedAt: at,
  );
}

class _FakeVoiceSession extends VoiceSession {
  _FakeVoiceSession(this._text);

  final String _text;
  final ValueNotifier<double> _level = ValueNotifier<double>(0.55);
  VoicePhase _phase = VoicePhase.listening;

  @override
  VoicePhase get phase => _phase;

  @override
  String get text => _text;

  @override
  Duration get elapsed => const Duration(seconds: 4);

  @override
  ValueListenable<double> get level => _level;

  @override
  VoiceError? get error => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> togglePause() async {
    _phase = _phase == VoicePhase.listening
        ? VoicePhase.paused
        : VoicePhase.listening;
    notifyListeners();
  }

  @override
  Future<void> suspend() async {
    _phase = VoicePhase.paused;
    notifyListeners();
  }

  @override
  Future<void> close() async {}
}
