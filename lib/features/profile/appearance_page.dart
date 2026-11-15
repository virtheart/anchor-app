import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';

/// L03 Appearance（node 2031:6754 / 2044:14428）。
///
/// 这一页的三处状态都真的生效，不是摆设：
/// - Light / Dark / Auto → 改 [AppSettings.theme]，整个 MaterialApp 换亮度；
/// - 应用图标 / 图标配色 → 本地 UI 选择（换 launcher icon 需要原生工程，先做 UI）；
/// - Show completed tasks → 控制 B01 Today 是否显示已完成的任务卡。
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  static const Key themeLightKey = Key('appearance_theme_light');
  static const Key themeDarkKey = Key('appearance_theme_dark');
  static const Key themeAutoKey = Key('appearance_theme_auto');
  static const Key showCompletedKey = Key('appearance_show_completed');

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AppSettings settings = AppSettingsScope.of(context);

    return SettingsPageScaffold(
      title: s.settingAppearance,
      children: <Widget>[
        Text(
          s.appearanceTheme,
          style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 14),
        _ThemePreview(colors: c),
        const SizedBox(height: 14),
        _ThemeSwitch(strings: s, colors: c, settings: settings),
        const SizedBox(height: 14),
        Text(
          s.appearanceAppIcon,
          style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 14),
        _AppIconPicker(strings: s, colors: c, settings: settings),
        const SizedBox(height: 14),
        _IconStylePicker(strings: s, colors: c, settings: settings),
        const SizedBox(height: 14),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: showCompletedKey,
              icon: Icons.check_box_outlined,
              title: s.appearanceShowCompleted,
              trailing: AnchorSwitch(
                label: s.appearanceShowCompleted,
                value: settings.showCompletedTasks,
                onChanged: settings.setShowCompletedTasks,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 两张 104×164 的浅 / 深主题缩略图（设计稿 Theme preview）。
///
/// 稿件在 402 宽下是「左右各留 69 + 中间 16」。这里改用「整行居中 + 16 间距」：
/// 402 宽时算出来正好也是 69，视觉与稿件一致；窄屏（如 384）只是两侧留白变少，
/// 不会像写死 69 那样溢出 2px。
class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.colors});

  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.symmetric(vertical: 21, horizontal: 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const <Widget>[
        _MiniPreview(dark: false),
        SizedBox(width: 16),
        _MiniPreview(dark: true),
      ],
    ),
  );
}

class _MiniPreview extends StatelessWidget {
  const _MiniPreview({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final Color card = dark ? const Color(0xFF15161B) : Colors.white;
    final Color bar = dark ? const Color(0xFF44454F) : const Color(0xFFE7E7EA);
    final Color line = dark ? Colors.white : const Color(0xFF15161B);
    final Color marker = AppSemanticColors.of(context).highlightMarker;

    return Container(
      width: 104,
      height: 164,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: dark ? null : Border.all(color: const Color(0xFFE7E7EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: marker,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < 3; i++) ...<Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: line, width: 1.2),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: bar,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
            if (i == 0)
              Padding(
                padding: const EdgeInsets.only(left: 14, top: 4, bottom: 4),
                child: Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: marker,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              )
            else if (i < 2)
              const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// 362×44 三段切换：选中段取 bg/primary + text/on-primary，深色自动反白。
class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch({
    required this.strings,
    required this.colors,
    required this.settings,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: colors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Row(
      children: <Widget>[
        _Segment(
          key: AppearancePage.themeLightKey,
          label: strings.appearanceLight,
          icon: Icons.wb_sunny_outlined,
          preference: AppThemePreference.light,
          settings: settings,
          colors: colors,
        ),
        _Segment(
          key: AppearancePage.themeDarkKey,
          label: strings.appearanceDark,
          icon: Icons.nightlight_outlined,
          preference: AppThemePreference.dark,
          settings: settings,
          colors: colors,
        ),
        _Segment(
          key: AppearancePage.themeAutoKey,
          label: strings.appearanceAuto,
          icon: Icons.autorenew,
          preference: AppThemePreference.system,
          settings: settings,
          colors: colors,
        ),
      ],
    ),
  );
}

class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.label,
    required this.icon,
    required this.preference,
    required this.settings,
    required this.colors,
  });

  final String label;
  final IconData icon;
  final AppThemePreference preference;
  final AppSettings settings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final bool selected = settings.theme == preference;
    final Color fg = selected ? colors.textOnPrimary : colors.textSecondary;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => settings.setTheme(preference),
          child: Container(
            decoration: BoxDecoration(
              color: selected ? colors.bgPrimary : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTextStyles.labelMedium.copyWith(color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 三个应用图标位：默认中间黄色 Anchor（设计稿标的 Docket 已改名）。
class _AppIconPicker extends StatelessWidget {
  const _AppIconPicker({
    required this.strings,
    required this.colors,
    required this.settings,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < 3; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 20),
          _AppIconTile(
            index: i,
            strings: strings,
            colors: colors,
            settings: settings,
          ),
        ],
      ],
    ),
  );
}

class _AppIconTile extends StatelessWidget {
  const _AppIconTile({
    required this.index,
    required this.strings,
    required this.colors,
    required this.settings,
  });

  final int index;
  final AppStrings strings;
  final AppSemanticColors colors;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final bool selected = settings.appIconIndex == index;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? strings.appearanceAnchorIcon : '${index + 1}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => settings.setAppIcon(index),
        child: SizedBox(
          width: 60,
          child: Column(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: selected ? colors.highlightMarker : colors.bgMuted,
                  borderRadius: BorderRadius.circular(14),
                  border: selected
                      ? Border.all(color: colors.borderFocus, width: 1.5)
                      : null,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(14),
                child: selected
                    ? ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          colors.highlightOnMarker,
                          BlendMode.srcIn,
                        ),
                        child: Image.asset('assets/images/anchor_symbol.png'),
                      )
                    : null,
              ),
              const SizedBox(height: 8),
              if (selected)
                Text(
                  strings.appearanceAnchorIcon,
                  style: AppTextStyles.bodySmallMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                )
              else
                Container(
                  width: 24,
                  height: 4,
                  margin: const EdgeInsets.only(top: 6, bottom: 6),
                  decoration: BoxDecoration(
                    color: colors.bgMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Highlighter / Ink / Paper / Graphite 四款图标配色（设计稿 Icons 行）。
class _IconStylePicker extends StatelessWidget {
  const _IconStylePicker({
    required this.strings,
    required this.colors,
    required this.settings,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) => SettingsCard(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    // 稿件是 4 个 86 宽的等分格（362 卡片 + 左右各 8）。用 Expanded 等分，
    // 402 宽下每格 86.5 与稿件一致，窄屏也不会挤爆。
    child: Row(
      children: <Widget>[
        for (int i = 0; i < 4; i++)
          Expanded(
            child: _IconStyleTile(
              index: i,
              label: strings.optionLabel(strings.iconStyleKeys[i]),
              colors: colors,
              settings: settings,
            ),
          ),
      ],
    ),
  );
}

class _IconStyleTile extends StatelessWidget {
  const _IconStyleTile({
    required this.index,
    required this.label,
    required this.colors,
    required this.settings,
  });

  final int index;
  final String label;
  final AppSemanticColors colors;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final bool selected = settings.iconStyleIndex == index;
    final List<Color> backgrounds = <Color>[
      colors.highlightMarker,
      AppSemanticColors.light.bgContrast,
      AppSemanticColors.light.bgSurface,
      const Color(0xFF5E5E68),
    ];
    final List<Color> foregrounds = <Color>[
      colors.highlightOnMarker,
      colors.highlightMarker,
      AppSemanticColors.light.textPrimary,
      Colors.white,
    ];

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => settings.setIconStyle(index),
        child: Column(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: backgrounds[index],
                borderRadius: BorderRadius.circular(14),
                border: selected
                    ? Border.all(color: colors.borderFocus, width: 1.5)
                    : (index == 2
                          ? Border.all(color: colors.borderDefault)
                          : null),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(14),
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  foregrounds[index],
                  BlendMode.srcIn,
                ),
                child: Image.asset('assets/images/anchor_symbol.png'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
