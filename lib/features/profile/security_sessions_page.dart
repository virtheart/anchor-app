import 'package:flutter/material.dart';

import 'package:anchor_app/core/account_api.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// 登录设备：列出账号当前的会话（设备名 + 最近活跃），可以逐个退出，
/// 也可以一次性退出除本机外的全部设备。
class SecuritySessionsPage extends StatefulWidget {
  const SecuritySessionsPage({super.key});

  static const Key listKey = Key('security_sessions_list');
  static const Key revokeOthersKey = Key('security_sessions_revoke_others');
  static const Key retryKey = Key('security_sessions_retry');

  static Key revokeKey(String id) => Key('security_session_revoke_$id');

  @override
  State<SecuritySessionsPage> createState() => _SecuritySessionsPageState();
}

class _SecuritySessionsPageState extends State<SecuritySessionsPage> {
  AuthRepository? _auth;
  List<AccountSession>? _sessions;
  bool _loading = true;
  String? _error;
  bool _busy = false;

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
      final List<AccountSession> items = await auth.sessions();
      if (!mounted) return;
      setState(() {
        _sessions = items;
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

  Future<void> _revoke(AccountSession session) async {
    final AuthRepository? auth = _auth;
    if (auth == null || _busy) return;
    setState(() => _busy = true);
    try {
      await auth.revokeSession(session.id);
      if (!mounted) return;
      setState(() {
        _sessions = <AccountSession>[
          for (final AccountSession item in _sessions ?? <AccountSession>[])
            if (item.id != session.id) item,
        ];
        _busy = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSyncError();
    }
  }

  Future<void> _revokeOthers() async {
    final AuthRepository? auth = _auth;
    final AppStrings s = AppStrings.of(context);
    if (auth == null || _busy) return;
    final bool ok = await AnchorDialog.show(
      context,
      title: s.securityRevokeConfirmTitle,
      description: s.securityRevokeConfirmDescription,
      primaryLabel: s.securityRevokeOthers,
      secondaryLabel: s.cancelLabel,
      icon: Icons.devices_outlined,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await auth.revokeOtherSessions();
      if (!mounted) return;
      setState(() {
        _sessions = <AccountSession>[
          for (final AccountSession item in _sessions ?? <AccountSession>[])
            if (item.current) item,
        ];
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.securityRevokeDone),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSyncError();
    }
  }

  void _showSyncError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).networkErrorTitle),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<AccountSession> sessions = _sessions ?? <AccountSession>[];
    final bool hasOthers = sessions.any((AccountSession item) => !item.current);

    return SettingsPageScaffold(
      title: s.securityDevices,
      bottomBar: hasOthers
          ? AnchorActionButton(
              key: SecuritySessionsPage.revokeOthersKey,
              label: s.securityRevokeOthers,
              outlined: true,
              onTap: _revokeOthers,
            )
          : null,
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
                key: SecuritySessionsPage.retryKey,
                label: s.retryLabel,
                onTap: _load,
              ),
            ],
          )
        else
          SettingsSection(
            label: '',
            showLabel: false,
            rows: <Widget>[
              for (final AccountSession session in sessions)
                SettingsRow(
                  key: ValueKey<String>('session_${session.id}'),
                  icon: session.current
                      ? Icons.smartphone
                      : Icons.devices_outlined,
                  title: session.deviceName ?? s.securityUnknownDevice,
                  subtitle: s.deviceLastSeen(session.lastSeenAt),
                  height: 62,
                  trailing: session.current
                      ? Text(
                          s.securityCurrentDevice,
                          style: AppTextStyles.bodySmallMedium.copyWith(
                            color: c.textTertiary,
                          ),
                        )
                      : GestureDetector(
                          key: SecuritySessionsPage.revokeKey(session.id),
                          onTap: _busy ? null : () => _revoke(session),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              s.securityRevoke,
                              style: AppTextStyles.bodyMediumMedium.copyWith(
                                color: c.textDanger,
                              ),
                            ),
                          ),
                        ),
                ),
              if (sessions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      s.securityDevicesEmpty,
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
