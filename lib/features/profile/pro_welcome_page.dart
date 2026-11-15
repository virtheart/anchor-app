import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/appearance_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// L07 Pro welcome（node 2032:6895 / 2061:9104）。
///
/// 设计稿没有返回按钮，是「试用已开通」的完成页。流程上它由 L06 的
/// 「Start 7-day free trial」pushReplacement 进入；底部「Plan tomorrow」
/// 直接 pop 到根路由回主页面，不再退回价格页或 Profile 栈。
/// 「Choose an app icon」对应 L03 的 App icon 区块；另外两条 Try first
/// 在 L 分区没有对应画框（F · Focus 等其它分区），本轮保留静态行。
class ProWelcomePage extends StatelessWidget {
  const ProWelcomePage({super.key});

  static const Key primaryKey = Key('pro_welcome_primary');
  static const Key appIconRowKey = Key('pro_welcome_app_icon');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Widget bottomBar = AnchorActionButton(
      key: primaryKey,
      label: s.planTomorrow,
      onTap: () =>
          Navigator.of(context)
              .popUntil((Route<dynamic> route) => route.isFirst),
    );

    return SettingsPageScaffold(
      showTopBar: false,
      bottomBar: bottomBar,
      children: <Widget>[
        const SizedBox(height: 108),
        _Hero(strings: s, colors: c),
        const SizedBox(height: 18),
        Text(
          s.proWelcomeTitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.headingH2.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          s.proWelcomeBody,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMediumRegular.copyWith(
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.auto_awesome,
              title: s.proWelcomePlanTomorrow,
              showChevron: true,
            ),
            SettingsRow(
              icon: Icons.headphones_outlined,
              title: s.proWelcomeFocusSound,
              showChevron: true,
            ),
            SettingsRow(
              key: appIconRowKey,
              icon: Icons.palette_outlined,
              title: s.proWelcomeAppIcon,
              showChevron: true,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const AppearancePage()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 96×96 黄色应用图标 + 压在底部的 74×30 PRO 胶囊。
class _Hero extends StatelessWidget {
  const _Hero({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    height: 173,
    child: Stack(
      alignment: Alignment.topCenter,
      children: <Widget>[
        const Positioned(top: 12, child: ProGlyph(size: 96, radius: 24)),
        Positioned(
          top: 94,
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: colors.bgPrimary,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.bolt, size: 14, color: colors.textOnPrimary),
                const SizedBox(width: 4),
                Text(
                  strings.proChip,
                  style: AppTextStyles.labelSmallSemiBold.copyWith(
                    color: colors.textOnPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
