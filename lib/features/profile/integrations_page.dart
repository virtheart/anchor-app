import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L05 Integrations（node 2032:6637 / 2044:14578）。
///
/// 用户明确要求：这一页先做 UI，不接真实 OAuth / 日历同步。
/// 所以 On / Connect 只改 [AppSettings] 的本地连接集合（L02 的「N on」
/// 会跟着变），点完不会真的打开授权页，也不写日历数据。
/// 六个品牌 logo 是从设计稿 Integration Logo 组件导出的 PNG，不是自绘近似。
class IntegrationsPage extends StatelessWidget {
  const IntegrationsPage({super.key});

  static const List<_Integration> _calendars = <_Integration>[
    _Integration(
      key: 'google',
      asset: 'assets/brands/google.png',
      title: 'Google Calendar',
      subtitle: 'riley.carter@gmail.com',
      connectedByDefault: true,
    ),
    _Integration(
      key: 'outlook',
      asset: 'assets/brands/outlook.png',
      title: 'Outlook',
      subtitle: 'Work calendar',
    ),
  ];

  static const List<_Integration> _work = <_Integration>[
    _Integration(
      key: 'slack',
      asset: 'assets/brands/slack.png',
      title: 'Slack',
      subtitle: 'Turn messages into tasks',
      connectedByDefault: true,
    ),
    _Integration(
      key: 'notion',
      asset: 'assets/brands/notion.png',
      title: 'Notion',
      subtitle: 'Link pages to tasks',
      connectedByDefault: true,
    ),
    _Integration(
      key: 'zoom',
      asset: 'assets/brands/zoom.png',
      title: 'Zoom',
      subtitle: 'Join calls from events',
    ),
    _Integration(
      key: 'linear',
      asset: 'assets/brands/linear.png',
      title: 'Linear',
      subtitle: 'Sync assigned issues',
    ),
  ];

  String _subtitle(AppStrings s, _Integration item) => switch (item.key) {
    'google' => s.integrationGoogleAccount,
    'outlook' => s.integrationOutlookSub,
    'slack' => s.integrationSlackSub,
    'notion' => s.integrationNotionSub,
    'zoom' => s.integrationZoomSub,
    'linear' => s.integrationLinearSub,
    _ => item.subtitle,
  };

  String _title(AppStrings s, _Integration item) => switch (item.key) {
    'outlook' => s.integrationOutlook,
    'slack' => s.integrationSlack,
    'notion' => s.integrationNotion,
    'zoom' => s.integrationZoom,
    'linear' => s.integrationLinear,
    _ => item.title,
  };

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);

    List<Widget> rows(List<_Integration> items) => <Widget>[
      for (final _Integration item in items)
        _IntegrationRow(
          item: item,
          title: _title(s, item),
          subtitle: _subtitle(s, item),
          connected: settings.isConnected(item.key),
          onToggle: () => settings.setIntegration(
            item.key,
            !settings.isConnected(item.key),
          ),
        ),
    ];

    return SettingsPageScaffold(
      title: s.integrationsTitle,
      children: <Widget>[
        SettingsSection(label: s.integrationsCalendars, rows: rows(_calendars)),
        const SizedBox(height: 10),
        SettingsSection(label: s.integrationsWork, rows: rows(_work)),
      ],
    );
  }
}

class _Integration {
  const _Integration({
    required this.key,
    required this.asset,
    required this.title,
    required this.subtitle,
    this.connectedByDefault = false,
  });

  final String key;
  final String asset;
  final String title;
  final String subtitle;
  final bool connectedByDefault;
}

class _IntegrationRow extends StatelessWidget {
  const _IntegrationRow({
    required this.item,
    required this.title,
    required this.subtitle,
    required this.connected,
    required this.onToggle,
  });

  final _Integration item;
  final String title;
  final String subtitle;
  final bool connected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SettingsRow(
      icon: Icons.apps,
      title: title,
      subtitle: subtitle,
      height: 64,
      tileSize: 44,
      tileGap: 12,
      tile: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        alignment: Alignment.center,
        child: Image.asset(item.asset, width: 24, height: 24),
      ),
      trailing: Semantics(
        button: true,
        label: connected ? s.integrationOn : s.connect,
        child: GestureDetector(
          onTap: onToggle,
          child: connected
              ? _OnChip(label: s.integrationOn)
              : _ConnectButton(label: s.connect),
        ),
      ),
    );
  }
}

class _OnChip extends StatelessWidget {
  const _OnChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFF3FA36B),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.bodySmallMedium.copyWith(color: c.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _ConnectButton extends StatelessWidget {
  const _ConnectButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: 120,
      height: 36,
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: c.borderStrong),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textPrimary),
        ),
      ),
    );
  }
}
