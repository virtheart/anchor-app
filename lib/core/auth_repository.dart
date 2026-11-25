import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

enum AuthSessionState { signedOut, needsOnboarding, ready }

/// App 会话：dio 登录、token 持久化、单飞刷新与引导完成门禁。
///
/// access token 失效时首个 401 触发刷新，其余请求等待同一次刷新结果，
/// 重试仍失败就清空本机会话，由 Splash / 登录页重新走认证。
class AuthRepository extends ChangeNotifier implements TaskAccessTokenSource {
  AuthRepository(this._prefs, {AuthApi? api, AccountApi? accountApi})
    : _api = api ?? DioAuthApi(),
      _account = accountApi ?? DioAccountApi();

  static const String accessTokenKey = 'anchor.auth.access_token';
  static const String tokenKey = accessTokenKey;
  static const String refreshTokenKey = 'anchor.auth.refresh_token';
  static const String meCacheKey = 'anchor.auth.me';

  final SharedPreferences _prefs;
  final AuthApi _api;
  final AccountApi _account;

  String? _accessToken;
  String? _refreshToken;
  AppUser? _user;
  AppProfile? _profile;
  List<PendingReview> _pendingReviews = const <PendingReview>[];
  List<ModerationQuota> _moderationQuota = const <ModerationQuota>[];
  bool _hasPassword = false;
  bool _onboardingCompleted = false;
  bool _initialized = false;
  AuthSessionState _state = AuthSessionState.signedOut;
  Future<String?>? _refreshOperation;

  AuthSessionState get state => _state;
  bool get initialized => _initialized;
  bool get isSignedIn =>
      _accessToken != null && _state != AuthSessionState.signedOut;
  bool get needsOnboarding => _state == AuthSessionState.needsOnboarding;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get hasPassword => _hasPassword;
  AppUser? get user => _user;
  AppProfile? get profile => _profile;
  String get displayName => _user?.displayName ?? 'HostBox';
  String? get email => _user?.email;
  String? get phone => _user?.phone;

  /// 审核中的变更：昵称/头像提交后不会立刻变，这里给 UI 显示「审核中」。
  List<PendingReview> get pendingReviews => _pendingReviews;

  PendingReview? pendingFor(String target) {
    for (final PendingReview review in _pendingReviews) {
      if (review.target == target) return review;
    }
    return null;
  }

  bool isPending(String target) => pendingFor(target) != null;

  /// 本月剩余修改次数；没有该目标的限额信息时返回 null。
  ModerationQuota? quotaFor(String target) {
    for (final ModerationQuota quota in _moderationQuota) {
      if (quota.target == target) return quota;
    }
    return null;
  }

  String? get _refreshTokenValue => _refreshToken;

  Future<AuthSessionState> restoreSession() async {
    _accessToken = _prefs.getString(accessTokenKey);
    _refreshToken = _prefs.getString(refreshTokenKey);

    if (_refreshToken == null) {
      await _clearLocalSession();
      return _state;
    }
    if (_accessToken == null) {
      _accessToken = await _refreshAccessToken();
      if (_accessToken == null) {
        _initialized = true;
        notifyListeners();
        return _state;
      }
    }

    try {
      final MeData me = await _withAuth(_api.me);
      _applyMe(me, notify: false);
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _clearLocalSession();
        return _state;
      }
      final MeData? cached = _readCachedMe();
      if (cached == null) {
        _state = AuthSessionState.signedOut;
        _initialized = true;
        notifyListeners();
        return _state;
      }
      _applyMe(cached, notify: false);
    }

    _initialized = true;
    notifyListeners();
    return _state;
  }

  Future<CodeDelivery> sendLoginCode(String identifier) {
    final LoginChannel channel = LoginChannel.fromIdentifier(identifier);
    return _api.sendLoginCode(identifier: identifier, channel: channel);
  }

  Future<AuthSessionState> loginWithCode({
    required String identifier,
    required String code,
  }) async {
    final LoginChannel channel = LoginChannel.fromIdentifier(identifier);
    final AuthTokens tokens = await _api.verifyLoginCode(
      identifier: identifier,
      channel: channel,
      code: code,
    );
    return _completeLogin(tokens);
  }

  Future<AuthSessionState> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    final AuthTokens tokens = await _api.loginWithPassword(
      identifier: identifier,
      password: password,
    );
    return _completeLogin(tokens);
  }

  Future<OAuthProviderAvailability> oauthProviders() => _api.oauthProviders();

  Future<AuthSessionState> loginWithXiaomi({required String authCode}) async {
    final AuthTokens tokens = await _api.loginWithXiaomi(authCode: authCode);
    return _completeLogin(tokens);
  }

  Future<String> alipayAuthInfo() => _api.alipayAuthInfo();

  /// 已关联第三方账号的账号直接建立会话；未关联时只带回一次性 ticket，不建号。
  Future<OAuthLoginResult> loginWithAlipay({required String authCode}) async {
    final OAuthLoginResult result = await _api.loginWithAlipay(
      authCode: authCode,
    );
    final AuthTokens? tokens = result.tokens;
    if (tokens != null) await _completeLogin(tokens);
    return result;
  }

  Future<AuthSessionState> registerWithAlipay({required String ticket}) async {
    final AuthTokens tokens = await _api.registerWithAlipay(ticket: ticket);
    return _completeLogin(tokens);
  }

  Future<AuthSessionState> bindAlipay({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    final AuthTokens tokens = await _api.bindAlipay(
      ticket: ticket,
      channel: channel,
      target: target,
      code: code,
    );
    return _completeLogin(tokens);
  }

  Future<String> douyinClientKey() => _api.douyinClientKey();

  Future<OAuthLoginResult> loginWithDouyin({required String authCode}) async {
    final OAuthLoginResult result = await _api.loginWithDouyin(
      authCode: authCode,
    );
    final AuthTokens? tokens = result.tokens;
    if (tokens != null) await _completeLogin(tokens);
    return result;
  }

  Future<AuthSessionState> registerWithDouyin({required String ticket}) async {
    final AuthTokens tokens = await _api.registerWithDouyin(ticket: ticket);
    return _completeLogin(tokens);
  }

  Future<AuthSessionState> bindDouyin({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    final AuthTokens tokens = await _api.bindDouyin(
      ticket: ticket,
      channel: channel,
      target: target,
      code: code,
    );
    return _completeLogin(tokens);
  }

  Future<WechatClientConfig> wechatClientConfig() => _api.wechatClientConfig();

  Future<OAuthLoginResult> loginWithWechat({required String authCode}) async {
    final OAuthLoginResult result = await _api.loginWithWechat(
      authCode: authCode,
    );
    final AuthTokens? tokens = result.tokens;
    if (tokens != null) await _completeLogin(tokens);
    return result;
  }

  Future<AuthSessionState> registerWithWechat({required String ticket}) async {
    final AuthTokens tokens = await _api.registerWithWechat(ticket: ticket);
    return _completeLogin(tokens);
  }

  Future<AuthSessionState> bindWithWechat({
    required String ticket,
    required LoginChannel channel,
    required String target,
    required String code,
  }) async {
    final AuthTokens tokens = await _api.bindWithWechat(
      ticket: ticket,
      channel: channel,
      target: target,
      code: code,
    );
    return _completeLogin(tokens);
  }

  Future<AuthSessionState> submitOnboarding(OnboardingPayload payload) async {
    final MeData me = await _withAuth(
      (String token) => _api.submitOnboarding(token, payload),
    );
    _applyMe(me);
    return _state;
  }

  Future<CodeDelivery> sendResetCode({
    required String identifier,
    required ResetChannel channel,
  }) => _api.sendResetCode(identifier: identifier, channel: channel);

  Future<void> resetPassword({
    required String identifier,
    required ResetChannel channel,
    required String code,
    required String newPassword,
  }) => _api.resetPassword(
    identifier: identifier,
    channel: channel,
    code: code,
    newPassword: newPassword,
  );

  Future<void> updatePassword({
    required String newPassword,
    String? currentPassword,
  }) async {
    await _withAuth(
      (String token) => _api.updatePassword(
        accessToken: token,
        newPassword: newPassword,
        currentPassword: currentPassword,
      ),
    );
    if (!_hasPassword) {
      _hasPassword = true;
      notifyListeners();
    }
  }

  /// L04 的三类提醒开关：服务端据此决定调度器是否继续生成通知。
  Future<void> setNotificationPreferences({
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
    final MeData me = await _withAuth(
      (String token) => _api.updateNotificationSettings(
        token,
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
      ),
    );
    _applyMe(me);
  }

  /// L02 工作时间 / 时区等：引导里采集的档案由服务端保存，设置页直接改同一份。
  Future<void> updateProfilePreferences(ProfilePreferencesUpdate update) async {
    final MeData me = await _withAuth(
      (String token) => _api.updateProfile(token, update),
    );
    _applyMe(me);
  }

  /// 昵称与档案同样走 PATCH /profile，只是它落在账号上。
  ///
  /// 返回 true 表示进入了审核，此刻昵称还没变，UI 应提示「审核中」。
  Future<bool> updateDisplayName(String displayName) async {
    await updateProfilePreferences(
      ProfilePreferencesUpdate(displayName: displayName),
    );
    return isPending('display_name');
  }

  /// 换头像。返回 true 表示进入审核，旧头像继续对外展示。
  Future<bool> updateAvatar({
    required Uint8List bytes,
    required String filename,
  }) async {
    final MeData me = await _withAuth(
      (String token) => _api.uploadAvatar(token, bytes, filename: filename),
    );
    _applyMe(me);
    return isPending('avatar');
  }

  /// 服务端通过 WebSocket 推来的账号快照（`type=account`）。
  ///
  /// 只覆盖账号本身（昵称 / 头像 / 状态），档案与登录态仍以 `/me` 为准；
  /// 换账号时推来的旧消息直接丢弃，避免把新登录用户覆盖成上一个人。
  void applyRemoteUser(Map<String, dynamic> json) {
    final AppUser? current = _user;
    if (current == null) return;
    final AppUser incoming;
    try {
      incoming = AppUser.fromJson(json);
    } on TypeError {
      return;
    }
    if (incoming.id != current.id) return;
    _user = incoming;
    _cacheMe(
      MeData(
        user: incoming,
        hasPassword: _hasPassword,
        profile: _profile,
        onboardingCompleted: _onboardingCompleted,
        // 快照只带账号本身；审核状态仍以 `/me` 为准，先原样保留，别把它清空。
        pendingReviews: _pendingReviews,
        moderationQuota: _moderationQuota,
      ),
    );
    notifyListeners();
    // 审核通过就是走这条推送：昵称 / 头像已经变了，但「审核中」标记得靠
    // `/me` 重拉才会消失，顺手补一次。
    unawaited(refreshMe());
  }

  /// 重新拉一次 `/me`：断线重连后补齐错过的资料 / 状态变化，失败保持静默。
  Future<void> refreshMe() async {
    if (_accessToken == null) return;
    try {
      _applyMe(await _withAuth(_api.me));
    } on ApiException {
      return;
    }
  }

  Future<List<AccountSession>> sessions() => _withAuth(_account.sessions);

  Future<void> revokeSession(String sessionId) =>
      _withAuth((String token) => _account.revokeSession(token, sessionId));

  Future<void> revokeOtherSessions() => _withAuth(_account.revokeOtherSessions);

  Future<CodeDelivery> sendContactCode({
    required ContactChannel channel,
    required String target,
  }) => _withAuth(
    (String token) =>
        _account.sendContactCode(token, channel: channel, target: target),
  );

  Future<void> updateContact({
    required ContactChannel channel,
    required String target,
    required String code,
  }) async {
    final MeData me = await _withAuth(
      (String token) => _account.updateContact(
        token,
        channel: channel,
        target: target,
        code: code,
      ),
    );
    _applyMe(me);
  }

  /// 注销成功后服务端已吊销全部会话，这里只负责清空本地状态。
  Future<void> deleteAccount({
    String? password,
    ContactChannel? channel,
    String? code,
  }) async {
    await _withAuth(
      (String token) => _account.deleteAccount(
        token,
        password: password,
        channel: channel,
        code: code,
      ),
    );
    await _clearLocalSession();
  }

  Future<AccountExport> exportData() => _withAuth(_account.exportData);

  Future<LinkedAccountState> linkedAccounts() =>
      _withAuth(_account.linkedAccounts);

  Future<LinkedAccountState> bindLinkedAccount({
    required String provider,
    required String authCode,
  }) => _withAuth(
    (String token) => _account.bindLinkedAccount(
      token,
      provider: provider,
      authCode: authCode,
    ),
  );

  Future<LinkedAccountState> unbindLinkedAccount(String provider) => _withAuth(
    (String token) => _account.unbindLinkedAccount(token, provider),
  );

  /// WebSocket 收到 4401 时强制换新 token 再重连。
  Future<String?> refreshAccessToken() => _refreshAccessToken();

  Future<void> signOut() async {
    final String? token = _accessToken;
    if (token != null) {
      try {
        await _api.logout(token);
      } on ApiException {
        // 退出登录以清理本地会话为准，服务端不可达时也不阻断。
      }
    }
    await _clearLocalSession();
  }

  Future<AuthSessionState> _completeLogin(AuthTokens tokens) async {
    await _storeTokens(tokens);
    final MeData me = await _withAuth(_api.me);
    _applyMe(me);
    return _state;
  }

  @override
  Future<T> withAccessToken<T>(Future<T> Function(String call) request) =>
      _withAuth(request);

  Future<T> _withAuth<T>(Future<T> Function(String token) call) async {
    final String? token = _accessToken;
    if (token == null) {
      throw const ApiException(statusCode: 401);
    }
    try {
      return await call(token);
    } on ApiException catch (error) {
      if (!error.isUnauthorized) rethrow;
      final String? refreshed = await _refreshAccessToken();
      if (refreshed == null) rethrow;
      return call(refreshed);
    }
  }

  Future<String?> _refreshAccessToken() {
    final Future<String?>? running = _refreshOperation;
    if (running != null) return running;

    final Future<String?> operation = _performRefresh();
    _refreshOperation = operation;
    return operation.whenComplete(() {
      if (identical(_refreshOperation, operation)) {
        _refreshOperation = null;
      }
    });
  }

  Future<String?> _performRefresh() async {
    final String? refreshToken = _refreshTokenValue;
    if (refreshToken == null) {
      await _clearLocalSession();
      return null;
    }
    try {
      final AuthTokens tokens = await _api.refresh(refreshToken);
      await _storeTokens(tokens);
      return tokens.accessToken;
    } on ApiException catch (error) {
      // 只有服务端明确拒绝刷新才清会话；断网 / 5xx 保留 token，下次启动再试。
      if (error.isUnauthorized || error.statusCode == 403) {
        await _clearLocalSession();
      }
      return null;
    }
  }

  Future<void> _storeTokens(AuthTokens tokens) async {
    _accessToken = tokens.accessToken;
    _refreshToken = tokens.refreshToken;
    _user = tokens.user;
    await _prefs.setString(accessTokenKey, tokens.accessToken);
    await _prefs.setString(refreshTokenKey, tokens.refreshToken);
  }

  void _applyMe(MeData me, {bool notify = true}) {
    _user = me.user;
    _profile = me.profile;
    _pendingReviews = me.pendingReviews;
    _moderationQuota = me.moderationQuota;
    _hasPassword = me.hasPassword;
    _onboardingCompleted = me.onboardingCompleted;
    _state = me.onboardingCompleted
        ? AuthSessionState.ready
        : AuthSessionState.needsOnboarding;
    _initialized = true;
    _cacheMe(me);
    if (notify) notifyListeners();
  }

  void _cacheMe(MeData me) {
    unawaited(_prefs.setString(meCacheKey, jsonEncode(me.toJson())));
  }

  MeData? _readCachedMe() {
    final String? raw = _prefs.getString(meCacheKey);
    if (raw == null) return null;
    try {
      return MeData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> _clearLocalSession() async {
    _accessToken = null;
    _refreshToken = null;
    _user = null;
    _profile = null;
    _hasPassword = false;
    _onboardingCompleted = false;
    _initialized = true;
    _state = AuthSessionState.signedOut;
    await _prefs.remove(accessTokenKey);
    await _prefs.remove(refreshTokenKey);
    await _prefs.remove(meCacheKey);
    notifyListeners();
  }
}
