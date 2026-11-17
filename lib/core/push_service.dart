import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:getuiflut/getuiflut.dart';

import 'package:anchor_app/core/device_label.dart';
import 'package:anchor_app/core/push_api.dart';

/// 个推设备注册：登录后拿 CID 上报后端，退出时解绑，保证推送只到当前账号。
///
/// Android 的 AppID 来自构建期 manifestPlaceholders；iOS 需要 AppID /
/// AppKey / AppSecret，由后端 `/app/push/config` 下发，避免把凭证写进仓库。
class AppPushService {
  AppPushService(this._api, {this.onNotificationTap});

  final PushApi _api;
  final void Function()? onNotificationTap;
  final Getuiflut _getui = Getuiflut();

  bool _handlersReady = false;
  bool _signedIn = false;
  bool _registered = false;
  String? _clientId;
  Future<void>? _startOperation;
  String? _registeredDeviceName;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> setSignedIn(bool signedIn) async {
    _signedIn = signedIn;
    if (!_supported) return;
    if (!signedIn) {
      await _unregister();
      return;
    }
    await _ensureStarted();
    await _registerIfPossible();
  }

  Future<void> _ensureStarted() {
    return _startOperation ??= _startInternal().catchError((Object error) {
      _startOperation = null;
      debugPrint('个推初始化失败：$error');
    });
  }

  Future<void> _startInternal() async {
    final PushConfig config = await _api.config();
    if (!config.enabled) return;

    _readyHandlers();

    if (Platform.isAndroid) {
      _getui.initGetuiSdk;
    } else {
      final String? appId = config.appId;
      final String? appKey = config.appKey;
      final String? appSecret = config.appSecret;
      if (appId == null || appKey == null || appSecret == null) return;
      _getui.startSdk(appId: appId, appKey: appKey, appSecret: appSecret);
    }

    // CID 通常由回调送达；这里再主动取一次，避免回调晚于登录完成。
    try {
      final String cid = await _getui.getClientId;
      if (cid.isNotEmpty) {
        await _handleClientId(cid);
      }
    } catch (error) {
      debugPrint('获取个推 CID 失败：$error');
    }
  }

  void _readyHandlers() {
    if (_handlersReady) return;
    _handlersReady = true;
    _getui.addEventHandler(
      onReceiveClientId: (String value) async => _handleClientId(value),
      onRegisterDeviceToken: (String value) async {},
      onReceiveOnlineState: (String value) async {},
      onReceivePayload: (Map<String, dynamic> message) async =>
          onNotificationTap?.call(),
      onReceiveNotificationResponse: (Map<String, dynamic> message) async =>
          onNotificationTap?.call(),
      onNotificationMessageArrived: (Map<String, dynamic> message) async {},
      onNotificationMessageClicked: (Map<String, dynamic> message) async =>
          onNotificationTap?.call(),
      onTransmitUserMessageReceive: (Map<String, dynamic> message) async {},
      onSetTagResult: (Map<String, dynamic> message) async {},
      onAliasResult: (Map<String, dynamic> message) async {},
      onQueryTagResult: (Map<String, dynamic> message) async {},
      onPushModeResult: (Map<String, dynamic> message) async {},
      onWillPresentNotification: (Map<String, dynamic> message) async {},
      onOpenSettingsForNotification: (Map<String, dynamic> message) async {},
      onAppLinkPayload: (String value) async {},
      onGrantAuthorization: (String value) async {},
      onLiveActivityResult: (Map<String, dynamic> message) async {},
      onRegisterPushToStartTokenResult: (Map<String, dynamic> message) async {},
    );
  }

  Future<void> _handleClientId(String value) async {
    final String cid = value.trim();
    if (cid.isEmpty) return;
    _clientId = cid;
    _registered = false;
    await _registerIfPossible();
  }

  Future<void> _registerIfPossible() async {
    final String? cid = _clientId;
    if (!_signedIn || cid == null || _registered) return;
    try {
      final String? deviceName = await currentDeviceLabel();
      await _api.registerDevice(
        clientId: cid,
        platform: Platform.isIOS ? 'ios' : 'android',
        deviceName: deviceName,
      );
      _registered = true;
      _registeredDeviceName = deviceName;
    } catch (error) {
      debugPrint('上报个推设备失败：$error');
    }
  }

  Future<void> _unregister() async {
    final String? cid = _clientId;
    if (cid == null || !_registered) return;
    try {
      await _api.unregisterDevice(cid);
    } catch (error) {
      debugPrint('解绑个推设备失败：$error');
    } finally {
      _registered = false;
      _registeredDeviceName = null;
    }
  }

  @visibleForTesting
  String? get debugClientId => _clientId;

  @visibleForTesting
  String? get debugDeviceName => _registeredDeviceName;
}
