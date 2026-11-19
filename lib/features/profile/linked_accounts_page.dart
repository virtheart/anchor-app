import 'package:flutter/material.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/alipay_auth.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/douyin_auth.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/core/wechat_auth.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// 互联登录：查看已绑定的微信 / 支付宝 / 抖音，并在这里绑定或解绑。
///
/// 规则：同一渠道只能绑一个账号，换绑必须先解绑；解绑由服务端兜底，
/// 不允许把最后一个登录方式也解掉。
class LinkedAccountsPage extends StatefulWidget {
  const LinkedAccountsPage({
    super.key,
    this.alipay,
    this.douyin,
    this.wechat,
  });

  /// 三个 SDK 包装；默认走真实实现，测试可注入假实现。
  final AlipayAuthorizer? alipay;
  final DouyinAuthorizer? douyin;
  final WechatAuthorizer? wechat;

  static const Key listKey = Key('linked_accounts_list');
  static const Key retryKey = Key('linked_accounts_retry');

  static Key rowKey(String provider) => Key('linked_account_$provider');

  static Key actionKey(String provider) => Key('linked_account_action_$provider');

  @override
  State<LinkedAccountsPage> createState() => _LinkedAccountsPageState();
}

class _LinkedAccountsPageState extends State<LinkedAccountsPage> {
  AuthRepository? _auth;
  AlipayAuthorizer? _alipayInstance;
  DouyinAuthorizer? _douyinInstance;
  WechatAuthorizer? _wechatInstance;

  // 真正点「绑定」时才构造：fluwx 构造即订阅原生事件流，只打开页面不该初始化 SDK。
  AlipayAuthorizer get _alipay =>
      widget.alipay ?? (_alipayInstance ??= TobiasAlipayAuthorizer());
  DouyinAuthorizer get _douyin =>
      widget.douyin ?? (_douyinInstance ??= DouyinSdkAuthorizer());
  WechatAuthorizer get _wechat =>
      widget.wechat ?? (_wechatInstance ??= FluwxWechatAuthorizer());

  LinkedAccountState? _state;
  bool _loading = true;
  String? _error;

  /// 正在处理中的渠道，避免重复点击；null 表示空闲。
  String? _busyProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_auth != null) return;
    _auth = AuthScope.of(context);
    _load();
  }

  Future<void> _load() async {
    final AuthRepository? auth = _auth;
    if (auth == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final LinkedAccountState state = await auth.linkedAccounts();
      if (!mounted) return;
      setState(() {
        _state = state;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.detail ?? AppStrings.of(context).requestFailed;
      });
    }
  }

  Future<void> _bind(LinkedProvider provider) async {
    final AuthRepository? auth = _auth;
    if (auth == null || _busyProvider != null) return;
    final AppStrings s = AppStrings.of(context);
    final LoginProvider channel = _channelOf(provider.provider);
    setState(() => _busyProvider = provider.provider);
    try {
      final String authCode = await _authorize(auth, channel);
      final LinkedAccountState state = await auth.bindLinkedAccount(
        provider: provider.provider,
        authCode: authCode,
      );
      if (!mounted) return;
      setState(() {
        _state = state;
        _busyProvider = null;
      });
      _toast(s.linkedBindDone(provider.label));
    } on AlipayAuthException catch (error) {
      if (!mounted) return;
      setState(() => _busyProvider = null);
      _toast(_alipayMessage(s, channel, error.failure, error.detail));
    } on DouyinAuthException catch (error) {
      if (!mounted) return;
      setState(() => _busyProvider = null);
      _toast(_douyinMessage(s, channel, error.failure, error.detail));
    } on WechatAuthException catch (error) {
      if (!mounted) return;
      setState(() => _busyProvider = null);
      _toast(_wechatMessage(s, channel, error.failure, error.detail));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busyProvider = null);
      _toast(error.detail ?? s.oauthFailed(channel));
    } on Exception {
      if (!mounted) return;
      setState(() => _busyProvider = null);
      _toast(s.oauthFailed(channel));
    }
  }

  /// 各渠道拿一次性授权码的方式不同，这里统一成「先取配置、再唤起 SDK」。
  Future<String> _authorize(AuthRepository auth, LoginProvider channel) async {
    switch (channel) {
      case LoginProvider.alipay:
        final String authInfo = await auth.alipayAuthInfo();
        return _alipay.authorize(authInfo);
      case LoginProvider.douyin:
        final String clientKey = await auth.douyinClientKey();
        return _douyin.authorize(clientKey);
      default:
        final WechatClientConfig config = await auth.wechatClientConfig();
        return _wechat.authorize(
          appId: config.appId,
          universalLink: config.universalLink,
        );
    }
  }

  Future<void> _unbind(LinkedProvider provider) async {
    final AuthRepository? auth = _auth;
    if (auth == null || _busyProvider != null) return;
    final AppStrings s = AppStrings.of(context);
    final bool ok = await AnchorDialog.show(
      context,
      title: s.linkedUnbindTitle(provider.label),
      description: s.linkedUnbindBody(provider.label),
      primaryLabel: s.linkedUnbind,
      secondaryLabel: s.cancelLabel,
      icon: Icons.link_off,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busyProvider = provider.provider);
    try {
      final LinkedAccountState state = await auth.unbindLinkedAccount(
        provider.provider,
      );
      if (!mounted) return;
      setState(() {
        _state = state;
        _busyProvider = null;
      });
      _toast(s.linkedUnbindDone(provider.label));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busyProvider = null);
      _toast(error.detail ?? s.requestFailed);
    }
  }

  String _alipayMessage(
    AppStrings s,
    LoginProvider channel,
    AlipayAuthFailure failure,
    String? detail,
  ) {
    return switch (failure) {
      AlipayAuthFailure.notInstalled => s.oauthNotInstalled(channel),
      AlipayAuthFailure.cancelled => s.oauthCancelled(channel),
      AlipayAuthFailure.failed => s.oauthFailed(channel),
    };
  }

  String _douyinMessage(
    AppStrings s,
    LoginProvider channel,
    DouyinAuthFailure failure,
    String? detail,
  ) {
    return switch (failure) {
      DouyinAuthFailure.notInstalled => s.oauthNotInstalled(channel),
      DouyinAuthFailure.cancelled => s.oauthCancelled(channel),
      DouyinAuthFailure.failed => s.oauthFailed(channel),
    };
  }

  String _wechatMessage(
    AppStrings s,
    LoginProvider channel,
    WechatAuthFailure failure,
    String? detail,
  ) {
    return switch (failure) {
      WechatAuthFailure.notInstalled => s.oauthNotInstalled(channel),
      WechatAuthFailure.cancelled => s.oauthCancelled(channel),
      // 微信的失败原因只在 detail 里，排查时全靠它。
      WechatAuthFailure.failed => detail == null
          ? s.oauthFailed(channel)
          : '${s.oauthFailed(channel)}（$detail）',
    };
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  LoginProvider _channelOf(String provider) => LoginProvider.values.firstWhere(
    (LoginProvider item) => item.name == provider,
    orElse: () => LoginProvider.wechat,
  );

  IconData _iconOf(String provider) {
    return switch (provider) {
      'alipay' => Icons.account_balance_wallet_outlined,
      'douyin' => Icons.music_note_outlined,
      _ => Icons.chat_bubble_outline,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final LinkedAccountState? state = _state;

    return SettingsPageScaffold(
      title: s.linkedAccounts,
      children: <Widget>[
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
              AnchorTextAction(
                key: LinkedAccountsPage.retryKey,
                label: s.retryLabel,
                onTap: _load,
              ),
            ],
          )
        else if (state != null)
          SettingsSection(
            key: LinkedAccountsPage.listKey,
            label: s.linkedAccountsSection,
            rows: <Widget>[
              for (final LinkedProvider provider in state.providers)
                _row(context, s, c, state, provider),
            ],
          ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            s.linkedAccountsNote,
            style: AppTextStyles.bodySmallRegular.copyWith(color: c.textTertiary),
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    AppStrings s,
    AppSemanticColors c,
    LinkedAccountState state,
    LinkedProvider provider,
  ) {
    final LinkedAccount? account = state.accountOf(provider.provider);
    final bool busy = _busyProvider == provider.provider;
    final bool canBind = account == null && provider.available;
    final bool canUnbind = account != null;

    final String subtitle;
    if (account != null) {
      final String name =
          account.nickname ?? s.linkedAccountDefaultName(provider.label);
      subtitle = account.boundAt == null
          ? name
          : '$name · ${s.linkedBoundAt(account.boundAt!)}';
    } else {
      subtitle = provider.available
          ? s.linkedAccountsHint(provider.label)
          : s.linkedUnavailableNote;
    }

    return SettingsRow(
      key: LinkedAccountsPage.rowKey(provider.provider),
      icon: _iconOf(provider.provider),
      title: provider.label,
      subtitle: subtitle,
      height: 62,
      onTap: busy || (!canBind && !canUnbind)
          ? null
          : () => canUnbind ? _unbind(provider) : _bind(provider),
      trailing: busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : GestureDetector(
              key: LinkedAccountsPage.actionKey(provider.provider),
              onTap: busy || (!canBind && !canUnbind)
                  ? null
                  : () => canUnbind ? _unbind(provider) : _bind(provider),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 8,
                ),
                child: Text(
                  canUnbind
                      ? s.linkedUnbind
                      : provider.available
                      ? s.linkedBind
                      : s.linkedUnavailable,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: canUnbind
                        ? c.textDanger
                        : provider.available
                        ? c.textPrimary
                        : c.textTertiary,
                  ),
                ),
              ),
            ),
    );
  }
}
