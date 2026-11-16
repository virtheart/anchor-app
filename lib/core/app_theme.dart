import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Anchor 待办的设计系统 token 源（Flutter 侧）。
///
/// 产品名与代码命名统一为 Anchor；下方 Figma 节点号只用于溯源，
/// `anchor_symbol.png` 是本产品自己的品牌符号资源，不是设计稿原名。
///
/// 数据来源：Figma 设计稿 file key `snsyaga5Bf9YLIyRpelArY`（外部 To-Do List UI Kit）
///   - Colors .................... node 15:197（Light / Dark 语义变量、设计稿品牌色 token、
///                                    Brand themes 色阶、Alpha overlays）
///   - Typography ................ node 15:200（26 个文字样式）
///   - Spacing and radius ........ node 15:203（8pt 节奏、圆角阶梯）
///   - A01 Splash ................ node 2054:9533
///
/// 本文件中的每一个色值、字号、行高、字距、圆角、间距都逐项抄录自上述节点，
/// 没有自造颜色、没有 ColorScheme.fromSeed 推导、没有近似值。
/// 需要改视觉时，请先改设计稿，再同步本文件。
///
/// 字体按用户要求统一使用本机下载目录中的 MiSans（assets/fonts/ 下 Regular /
/// Medium / Semibold 三档，对应 400 / 500 / 600），已在 pubspec.yaml 注册。
/// 设计稿原用 Instrument Sans（界面）/ Geist Mono（数字），现统一替换为 MiSans；
/// 字号 / 行高 / 字重 / 字距仍严格按设计稿，未做近似。

// ─────────────────────────────────────────────────────────────────────────────
// 1. 语义色（Light / Dark 各 51 个变量，逐项来自 Colors > Light / Dark）
// ─────────────────────────────────────────────────────────────────────────────

class AppSemanticColors {
  const AppSemanticColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgSubtle,
    required this.bgMuted,
    required this.bgContrast,
    required this.bgPrimary,
    required this.bgPrimaryPressed,
    required this.bgPrimarySubtle,
    required this.bgSuccessSubtle,
    required this.bgWarningSubtle,
    required this.bgDangerSubtle,
    required this.bgDanger,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.textBrand,
    required this.textOnPrimary,
    required this.textOnContrast,
    required this.textSuccess,
    required this.textWarning,
    required this.textDanger,
    required this.borderSubtle,
    required this.borderDefault,
    required this.borderStrong,
    required this.borderFocus,
    required this.borderDanger,
    required this.accentRed,
    required this.accentOrange,
    required this.accentYellow,
    required this.accentGreen,
    required this.accentSky,
    required this.accentPurple,
    required this.accentPink,
    required this.accentRedSubtle,
    required this.accentOrangeSubtle,
    required this.accentYellowSubtle,
    required this.accentGreenSubtle,
    required this.accentSkySubtle,
    required this.accentPurpleSubtle,
    required this.accentPinkSubtle,
    required this.highlightMarker,
    required this.highlightMarkerSoft,
    required this.highlightOnMarker,
    required this.highlightFill,
    required this.surfaceInverse,
    required this.surfaceOnInverse,
    required this.streakDone,
    required this.chartLow,
    required this.chartMid,
    required this.chartHigh,
  });

  // bg/*
  final Color bgCanvas;
  final Color bgSurface;

  /// 浮在页面之上的表面（C01 记录卡、C02 语音抽屉、M02 对话框）。
  /// Light 与 `bgSurface` 同色（#FFFFFF），Dark 是 #24252C —— 比 `bgSurface`
  /// 亮一档，卡片压在深色页面上才分得出来。
  final Color bgElevated;
  final Color bgSubtle;
  final Color bgMuted;
  final Color bgContrast;
  final Color bgPrimary;
  final Color bgPrimaryPressed;
  final Color bgPrimarySubtle;
  final Color bgSuccessSubtle;
  final Color bgWarningSubtle;
  final Color bgDangerSubtle;
  final Color bgDanger;

  // text/*
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;
  final Color textBrand;
  final Color textOnPrimary;
  final Color textOnContrast;
  final Color textSuccess;
  final Color textWarning;
  final Color textDanger;

  // border/*
  final Color borderSubtle;
  final Color borderDefault;
  final Color borderStrong;
  final Color borderFocus;
  final Color borderDanger;

  // accent/*
  final Color accentRed;
  final Color accentOrange;
  final Color accentYellow;
  final Color accentGreen;
  final Color accentSky;
  final Color accentPurple;
  final Color accentPink;
  final Color accentRedSubtle;
  final Color accentOrangeSubtle;
  final Color accentYellowSubtle;
  final Color accentGreenSubtle;
  final Color accentSkySubtle;
  final Color accentPurpleSubtle;
  final Color accentPinkSubtle;

  // 设计稿品牌色 token
  final Color highlightMarker;
  final Color highlightMarkerSoft;

  /// 黄色高亮块（[highlightMarker]）上的文字与图标专用色。
  /// Light / Dark 两态都是 ink `#15161B` —— 黄色底不随主题反色，
  /// 所以这里绝不能用 [textPrimary] 代替，深色下会变成白字。
  final Color highlightOnMarker;
  final Color highlightFill;
  final Color surfaceInverse;
  final Color surfaceOnInverse;
  final Color streakDone;
  final Color chartLow;
  final Color chartMid;
  final Color chartHigh;

  static const AppSemanticColors light = AppSemanticColors(
    bgCanvas: Color(0xFFF7F7F8),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFFFFFFF),
    bgSubtle: Color(0xFFF1F1F3),
    bgMuted: Color(0xFFE7E7EA),
    bgContrast: Color(0xFF15161B),
    bgPrimary: Color(0xFF15161B),
    bgPrimaryPressed: Color(0xFF2D2E36),
    bgPrimarySubtle: Color(0xFFF1F1F3),
    bgSuccessSubtle: Color(0xFFDDF7E7),
    bgWarningSubtle: Color(0xFFFFF4D1),
    bgDangerSubtle: Color(0xFFFFE4E4),
    bgDanger: Color(0xFFDC2626),
    textPrimary: Color(0xFF15161B),
    textSecondary: Color(0xFF5E5E5E),
    textTertiary: Color(0xFF6F6F76),
    textDisabled: Color(0xFF8F8F96),
    textBrand: Color(0xFF15161B),
    textOnPrimary: Color(0xFFFFFFFF),
    textOnContrast: Color(0xFFFFFFFF),
    textSuccess: Color(0xFF15803D),
    textWarning: Color(0xFFA16D00),
    textDanger: Color(0xFFB91C1C),
    borderSubtle: Color(0xFFF1F1F3),
    borderDefault: Color(0xFFE7E7EA),
    borderStrong: Color(0xFFD4D4D4),
    borderFocus: Color(0xFF15161B),
    borderDanger: Color(0xFFF04444),
    accentRed: Color(0xFFE0524D),
    accentOrange: Color(0xFFE8833A),
    accentYellow: Color(0xFFE3A72F),
    accentGreen: Color(0xFF3FA36B),
    accentSky: Color(0xFF3B8FD0),
    accentPurple: Color(0xFF8366D6),
    accentPink: Color(0xFFD45C97),
    accentRedSubtle: Color(0xFFFFE4E4),
    accentOrangeSubtle: Color(0xFFFFEBDC),
    accentYellowSubtle: Color(0xFFFFF4D1),
    accentGreenSubtle: Color(0xFFDDF7E7),
    accentSkySubtle: Color(0xFFDCF3FF),
    accentPurpleSubtle: Color(0xFFEEE7FF),
    accentPinkSubtle: Color(0xFFFFE4F1),
    highlightMarker: Color(0xFFFFD43B),
    highlightMarkerSoft: Color(0xFFFFF4BF),
    highlightOnMarker: Color(0xFF15161B),
    highlightFill: Color(0xFF15161B),
    surfaceInverse: Color(0xFF15161B),
    surfaceOnInverse: Color(0xFFFFFFFF),
    streakDone: Color(0xFF15161B),
    chartLow: Color(0xFFE7E7EA),
    chartMid: Color(0xFF8F8F96),
    chartHigh: Color(0xFF15161B),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    bgCanvas: Color(0xFF15161B),
    bgSurface: Color(0xFF1D1E24),
    bgElevated: Color(0xFF24252C),
    bgSubtle: Color(0xFF2D2E36),
    bgMuted: Color(0xFF44454F),
    bgContrast: Color(0xFFFFFFFF),
    bgPrimary: Color(0xFFFFFFFF),
    bgPrimaryPressed: Color(0xFFE7E7EA),
    bgPrimarySubtle: Color(0xFF2D2E36),
    bgSuccessSubtle: Color(0xFF15803D),
    bgWarningSubtle: Color(0xFFA16D00),
    bgDangerSubtle: Color(0xFFB91C1C),
    bgDanger: Color(0xFFF04444),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFB4B4BA),
    textTertiary: Color(0xFF8F8F96),
    textDisabled: Color(0xFF6F6F76),
    textBrand: Color(0xFFFFFFFF),
    textOnPrimary: Color(0xFF15161B),
    textOnContrast: Color(0xFF15161B),
    textSuccess: Color(0xFF22C55E),
    textWarning: Color(0xFFFFB800),
    textDanger: Color(0xFFF87171),
    borderSubtle: Color(0xFF2D2E36),
    borderDefault: Color(0xFF44454F),
    borderStrong: Color(0xFF5E5E5E),
    borderFocus: Color(0xFFFFFFFF),
    borderDanger: Color(0xFFF04444),
    accentRed: Color(0xFFEE6B66),
    accentOrange: Color(0xFFF09650),
    accentYellow: Color(0xFFEDB84A),
    accentGreen: Color(0xFF52B57D),
    accentSky: Color(0xFF56A3DD),
    accentPurple: Color(0xFF977DE3),
    accentPink: Color(0xFFE073A8),
    accentRedSubtle: Color(0xFF5C292E),
    accentOrangeSubtle: Color(0xFF613A21),
    accentYellowSubtle: Color(0xFF614C19),
    accentGreenSubtle: Color(0xFF1F5035),
    accentSkySubtle: Color(0xFF19475F),
    accentPurpleSubtle: Color(0xFF3E3163),
    accentPinkSubtle: Color(0xFF5B2B47),
    highlightMarker: Color(0xFFEDCB4C),
    highlightMarkerSoft: Color(0xFF3A3418),
    highlightOnMarker: Color(0xFF15161B),
    highlightFill: Color(0xFFFFFFFF),
    surfaceInverse: Color(0xFF2D2E36),
    surfaceOnInverse: Color(0xFFFFFFFF),
    streakDone: Color(0xFFB4B4BA),
    chartLow: Color(0xFF44454F),
    chartMid: Color(0xFF8F8F96),
    chartHigh: Color(0xFFFFFFFF),
  );

  /// 按当前主题亮度取语义色。
  ///
  /// 页面级代码一律用 [of]，不要直接引用 [light] / [dark]：`MaterialApp` 的
  /// `themeMode` 由 L03 Appearance 的 Light / Dark / Auto 控制（默认 system），
  /// 只有跟着 `Theme.of(context).brightness` 取值才会随系统或用户选择切换。
  /// 底部导航是例外（固定反色组件），见 [AppTabBarColors]。
  static AppSemanticColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. 品牌主题色阶（Colors > Brand themes，50 → 900）
//    设计稿提供 Blue / Purple / Green / Orange / Pink / Yellow / Black 七套。
// ─────────────────────────────────────────────────────────────────────────────

class AppBrandScale {
  const AppBrandScale(
    this.s50,
    this.s100,
    this.s200,
    this.s300,
    this.s400,
    this.s500,
    this.s600,
    this.s700,
    this.s800,
    this.s900,
  );

  final Color s50;
  final Color s100;
  final Color s200;
  final Color s300;
  final Color s400;
  final Color s500;
  final Color s600;
  final Color s700;
  final Color s800;
  final Color s900;
}

abstract class AppBrand {
  static const AppBrandScale blue = AppBrandScale(
    Color(0xFFEEF5FF),
    Color(0xFFD9E9FF),
    Color(0xFFB3D3FF),
    Color(0xFF80B6FF),
    Color(0xFF4795FF),
    Color(0xFF1F7BFF),
    Color(0xFF0A63E6),
    Color(0xFF084FB8),
    Color(0xFF0B3F8C),
    Color(0xFF0E2F62),
  );
  static const AppBrandScale purple = AppBrandScale(
    Color(0xFFF3F0FF),
    Color(0xFFE6E0FF),
    Color(0xFFCDC1FF),
    Color(0xFFAA94FF),
    Color(0xFF8463FF),
    Color(0xFF5B2EFF),
    Color(0xFF4A1FE6),
    Color(0xFF3B17B8),
    Color(0xFF2E138C),
    Color(0xFF221062),
  );
  static const AppBrandScale green = AppBrandScale(
    Color(0xFFF0FDF4),
    Color(0xFFDCFCE7),
    Color(0xFFBBF7D0),
    Color(0xFF86EFAC),
    Color(0xFF22C55E),
    Color(0xFF16A34A),
    Color(0xFF15803D),
    Color(0xFF166534),
    Color(0xFF14532D),
    Color(0xFF0F3D22),
  );
  static const AppBrandScale orange = AppBrandScale(
    Color(0xFFFFF4ED),
    Color(0xFFFFE6D5),
    Color(0xFFFFC9AA),
    Color(0xFFFFA273),
    Color(0xFFFF7A3D),
    Color(0xFFFF5A1F),
    Color(0xFFE8430A),
    Color(0xFFC0340B),
    Color(0xFF982B10),
    Color(0xFF7A2610),
  );
  static const AppBrandScale pink = AppBrandScale(
    Color(0xFFFFF0F5),
    Color(0xFFFFDDE8),
    Color(0xFFFFBBD1),
    Color(0xFFFF8AB0),
    Color(0xFFFF5A90),
    Color(0xFFFF2D78),
    Color(0xFFE6145F),
    Color(0xFFBF0D4D),
    Color(0xFF990F41),
    Color(0xFF7A1037),
  );
  static const AppBrandScale yellow = AppBrandScale(
    Color(0xFFFFFBEB),
    Color(0xFFFFF3C4),
    Color(0xFFFFE58A),
    Color(0xFFFFD84F),
    Color(0xFFFFCC1F),
    Color(0xFFFFC300),
    Color(0xFFE0A800),
    Color(0xFFB88400),
    Color(0xFF8F6400),
    Color(0xFF6B4A00),
  );
  static const AppBrandScale black = AppBrandScale(
    Color(0xFFF5F5F5),
    Color(0xFFE5E5E5),
    Color(0xFFD4D4D4),
    Color(0xFFA3A3A3),
    Color(0xFF737373),
    Color(0xFF111111),
    Color(0xFF2A2A2A),
    Color(0xFF0A0A0A),
    Color(0xFF050505),
    Color(0xFF000000),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. 透明度遮罩（Colors > Alpha overlays）
//    设计稿给的是百分比，这里按 5/10/20/40/60/80% 换算成 ARGB alpha。
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppOverlay {
  static const Color black5 = Color(0x0D000000);
  static const Color black10 = Color(0x1A000000);
  static const Color black20 = Color(0x33000000);
  static const Color black40 = Color(0x66000000);
  static const Color black60 = Color(0x99000000);
  static const Color black80 = Color(0xCC000000);

  static const Color white10 = Color(0x1AFFFFFF);
  static const Color white20 = Color(0x33FFFFFF);
  static const Color white40 = Color(0x66FFFFFF);
  static const Color white60 = Color(0x99FFFFFF);
  static const Color white80 = Color(0xCCFFFFFF);
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. 字体与 26 个文字样式（Typography > Type scale）
//    height = 设计稿 lineHeight / fontSize；letterSpacing 为设计稿 px 值。
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppFonts {
  /// 项目统一字体族名称（与 pubspec.yaml 的 family 一致）。
  static const String family = 'MiSans';
}

abstract class AppTextStyles {
  // DISPLAY
  static const TextStyle displayLarge = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 48,
    height: 56 / 48,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.96,
  );
  static const TextStyle displayMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 36,
    height: 44 / 36,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.54,
  );

  // HEADING
  static const TextStyle headingH1 = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 30,
    height: 38 / 30,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );
  static const TextStyle headingH2 = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.192,
  );
  static const TextStyle headingH3 = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.12,
  );
  static const TextStyle headingH4 = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.072,
  );
  static const TextStyle headingH5 = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.032,
  );

  // BODY
  static const TextStyle bodyLargeMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.016,
  );
  static const TextStyle bodyLargeRegular = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.016,
  );
  static const TextStyle bodyMediumMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle bodyMediumRegular = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const TextStyle bodySmallMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle bodySmallRegular = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  // LABEL
  static const TextStyle labelLarge = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle labelMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle labelMediumSemiBold = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  static const TextStyle labelSmall = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle labelSmallSemiBold = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  // CAPTION
  static const TextStyle captionMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
  static const TextStyle captionRegular = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const TextStyle captionMicro = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 10,
    height: 12 / 10,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  // NUMBER（Geist Mono）
  static const TextStyle numberHero = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 104,
    height: 112 / 104,
    fontWeight: FontWeight.w600,
    letterSpacing: -2.08,
  );
  static const TextStyle numberLarge = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.68,
  );
  static const TextStyle numberMedium = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.36,
  );
  static const TextStyle numberSmall = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.08,
  );
  static const TextStyle numberXSmall = TextStyle(
    fontFamily: AppFonts.family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. 间距与圆角（Spacing and radius）
//    设计稿说明：8pt rhythm，20px 屏幕边距，16px 区块间距。
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppSpacing {
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s64 = 64;

  static const double screenMargin = 20;
  static const double blockGap = 16;
}

abstract class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double full = 999;
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. A01 Splash 的设计尺寸（node 2054:9533，画布 402 × 874）
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppSplashMetrics {
  static const double designWidth = 402;
  static const double designHeight = 874;
  static const double symbolWidth = 104;
  static const double symbolHeight = 59;
  static const double statusBarHeight = 62;
  static const double homeIndicatorHeight = 34;
  static const double homeIndicatorWidth = 144;
  static const double homeIndicatorThickness = 5;
  static const double homeIndicatorBottom = 8;
}

// ─────────────────────────────────────────────────────────────────────────────
// 6.1 Splash Logo 入场柔光（复用 Colors > Alpha overlays，不新增色值）
//     只在入场动画期间出现，结束时完全散去，静止态仍与设计稿一致。
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppSplashColors {
  /// 柔光中心：Alpha overlays / white40，叠在 Dark/bg/canvas 上是极淡的白色光晕。
  static const Color logoGlow = AppOverlay.white40;

  /// 柔光边缘：白色完全透明，与 Welcome 光晕写法一致。
  static const Color logoGlowTransparent = Color(0x00FFFFFF);
}

// ─────────────────────────────────────────────────────────────────────────────
// 6.2 Onboarding 布局尺寸（A05/A07 与 A08–A11，画布统一 402 × 874）
//     所有色值直接复用 Light 语义色：bgCanvas / bgSurface / bgSubtle / bgMuted /
//     bgPrimary / textPrimary / textSecondary / textTertiary / border* /
//     highlightMarker，本段不再新增任何颜色。
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppOnboardingMetrics {
  static const double designWidth = 402;
  static const double designHeight = 874;

  static const double margin = 20;
  static const double contentWidth = 362;

  static const double topBarTop = 70;
  static const double topBarHeight = 44;
  static const double closeSize = 36;
  static const double closeRadius = 18;

  static const double ribbonTop = 126;
  static const double ribbonHeight = 44;
  static const double ribbonRadius = 14;
  static const double ribbonPadding = 6;
  static const double ribbonGap = 6;
  static const double segmentHeight = 32;
  static const double segmentRadius = 9;

  static const double progressTop = 182;
  static const double stepIconTop = 214;
  static const double stepIconSize = 28;
  static const double titleTop = 256;
  static const double descriptionTop = 302;

  static const double contentTop = 350;

  /// A06 Log in 没有 ribbon 和进度文案，图标 / 标题 / 说明整体上移：
  /// 图标 150、标题 192、说明 238（与 [StepHeader] 的 14 / 8 间距正好对齐）。
  static const double loginIconTop = 150;

  /// A06 第一个输入框（邮箱或手机号）在 286，第二个（密码）在 358，
  /// 间距 16；忘记密码在 430。
  static const double loginContentTop = 286;
  static const double loginFieldGap = 16;

  /// 内容区底部与下方动作按钮之间留的空隙。
  static const double contentBottomGap = 20;

  /// 内容区高度 = 下方动作按钮顶部 − [contentBottomGap] − [contentTop]。
  ///
  /// 不写死数字：设计稿里内容最底在 719、按钮在 772，本来就有余量；
  /// 写死一个高度的话，Tab 内容是按固定像素排版的（不跟 y() 缩放），
  /// 屏幕比例一旦和 402×874 不同，内容区就会被压得比内容还矮，底部被裁掉。
  static double contentHeightFor(double buttonTop) =>
      buttonTop - contentBottomGap - contentTop;

  static const double emailInputTop = 374;
  static const double inputHeight = 56;
  static const double inputRadius = 28;
  static const double submitSize = 40;
  static const double submitRadius = 20;

  static const double resendTop = 350;
  static const double digitTop = 394;
  static const double digitWidth = 52;
  static const double digitHeight = 60;
  static const double digitGap = 10;
  static const double digitRadius = 12;

  static const double buttonTop = 772;
  static const double buttonHeight = 56;
  static const double remindersButtonTop = 726;
  static const double remindersLaterTop = 788;
}

// ─────────────────────────────────────────────────────────────────────────────
// 6.5 Welcome 背景渐变（A02/A03/A04 根 FRAME 的三层 fills，node 2054:9549 等）
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppWelcomeGradient {
  /// GRADIENT_LINEAR：(0.5,0)→(0.5,1)，#FAFAFB → #EDEDF0 → #D2D3D8。
  static const Color top = Color(0xFFFAFAFB);
  static const Color middle = Color(0xFFEDEDF0);
  static const Color bottom = Color(0xFFD2D3D8);
  static const List<double> stops = <double>[0.0, 0.5, 1.0];

  /// 左上白色光晕：#FFFFFF → 透明（Figma 中心 0.32/0.24）。
  static const Color topGlow = Color(0xFFFFFFFF);
  static const Color topGlowTransparent = Color(0x00FFFFFF);

  /// 右下灰色光晕：#B9BAC1 @55% → 透明（Figma 中心 0.95/1.02）。
  static const Color bottomGlow = Color(0x8CB9BAC1);
  static const Color bottomGlowTransparent = Color(0x00B9BAC1);
}

// ─────────────────────────────────────────────────────────────────────────────
// 6.6 Welcome 专属色（A02/A03/A04 与用户提供的动画态截图）
// ─────────────────────────────────────────────────────────────────────────────

abstract class AppWelcomeColors {
  /// 未激活词：设计稿 ink `#15161B` 按动画态截图淡化为 18% 不透明度；
  /// 深色版（A02 - Dark）改为白色 18%。
  static Color inactiveWordOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0x2EFFFFFF)
      : const Color(0x2E15161B);

  /// Home Indicator：浅色底设计稿 `#000000`，深色版 `#FFFFFF`。
  static Color homeIndicatorOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF000000);
}

// ─────────────────────────────────────────────────────────────────────────────
// 6.7 Anchor Tab Bar（设计系统组件集，node 2006:4320）
// ─────────────────────────────────────────────────────────────────────────────

/// 底部导航是「固定反色」组件，不能整套跟随 Light / Dark 语义色。
///
/// 设计稿 `2009:358`（Light）与 `2044:6203`（Dark）逐节点比对：唯一变化是
/// 容器 `#15161B → #2D2E36`（`light.bgContrast` → `dark.surfaceInverse`）；
/// 白色药丸、深色图标文案、白色描边图标、白竖线、白 + 按钮两版完全相同。
/// 若按 dark 整套取色，容器会变白、药丸变深灰、文字变白，正好与设计稿相反。
/// Color rules 也写明「tab bar use surface/inverse, a raised dark gray」。
abstract class AppTabBarColors {
  /// 唯一随主题变化的颜色：胶囊容器。
  static Color containerOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppSemanticColors.dark.surfaceInverse
      : AppSemanticColors.light.bgContrast;

  /// 激活药丸 / Capture 底：两种模式都取 light 的 `bg/surface`。
  static Color get pill => AppSemanticColors.light.bgSurface;

  /// 药丸内文字、实心图标、+ 号：两种模式都取 light 的 `text/primary`。
  static Color get content => AppSemanticColors.light.textPrimary;

  /// 未激活描边图标、竖线：两种模式都取 light 的 `text/on-contrast`。
  static Color get onContainer => AppSemanticColors.light.textOnContrast;
}

/// 底部导航栏尺寸与投影。颜色定义见 [AppTabBarColors]。
abstract class AppTabBarMetrics {
  /// 胶囊容器：高 64、圆角 32、内边距 8、子项间距 6。
  static const double height = 64;
  static const double radius = 32;
  static const double padding = 8;
  static const double gap = 6;

  /// 单个 Tab：48 × 48、圆角 24；未激活只显示图标。
  static const double itemSize = 48;
  static const double itemRadius = 24;
  static const double iconSize = 22;

  /// 激活态胶囊：左 14 / 右 16 内边距，图标与文字间距 6。
  static const double activeLeft = 14;
  static const double activeRight = 16;
  static const double activeGap = 6;

  /// 分割线：1 × 28，纯白（和未激活图标一样属于 textOnContrast）。
  static const double dividerWidth = 1;
  static const double dividerHeight = 28;

  /// Capture 按钮的加号图标 24 × 24。
  static const double captureIconSize = 24;

  /// 未激活图标的白色不透明度（设计稿 frame opacity 0.72）。
  static const double inactiveOpacity = 0.72;

  /// 距离屏幕底部：Home Indicator 安全区之上再留 6（设计稿 874 画布里栏底在 834）。
  static const double bottomInset = 6;

  /// 设备不上报底部安全区（常见于 Android 手势条）时距屏幕底部的距离。
  /// 设计稿的 34 是 iOS Home Indicator 区，没有这个区还留 34 会让胶囊悬得太高。
  static const double bottomInsetNoSafeArea = 20;

  /// 两层投影：近处 (0,2) 6 模糊 @5%，远处 (0,16) 40 模糊 负扩散 @9%。
  static const List<BoxShadow> shadows = <BoxShadow>[
    BoxShadow(color: Color(0x0D14171C), offset: Offset(0, 2), blurRadius: 6),
    BoxShadow(
      color: Color(0x1714171C),
      offset: Offset(0, 16),
      blurRadius: 40,
      spreadRadius: -10,
    ),
  ];
}

/// 底部导航选中态切换的动效参数。
///
/// 白药丸用欠阻尼弹簧（ζ ≈ 0.6）驱动：会越过目标约 10% 再回弹，而不是缓动到位。
/// 选物理弹簧而不是固定 Curve，是因为中途再点别的 Tab 时可以从「当前几何」
/// 继续，不会跳回起点；controller 上界留出余量，回弹才不会被裁剪掉。
abstract class AppTabBarMotion {
  static const SpringDescription selectionSpring = SpringDescription(
    mass: 1,
    stiffness: 260,
    damping: 19.3, // ζ = damping / (2√(mass × stiffness)) ≈ 0.6
  );

  /// 弹簧 overshoot 时进度会 >1，控制器上界必须大于 1。
  static const double progressUpperBound = 1.5;
  static const double progressLowerBound = -0.5;
}

// ─────────────────────────────────────────────────────────────────────────────
// 7. ThemeData 组装与系统栏样式
// ─────────────────────────────────────────────────────────────────────────────

/// 系统状态栏 / 导航栏图标随主题亮度反转。
///
/// 浅色底用深色图标，深色底用浅色图标；状态栏与导航栏背景保持透明，
/// 让页面自己的 `bg/canvas` 透出来。Splash 是固定深色画面，不用这里。
abstract class AppSystemUi {
  static SystemUiOverlayStyle of(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: dark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }
}

abstract class AppTheme {
  static ThemeData get light =>
      _build(AppSemanticColors.light, Brightness.light);
  static ThemeData get dark => _build(AppSemanticColors.dark, Brightness.dark);

  static ThemeData _build(AppSemanticColors c, Brightness brightness) {
    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: c.bgPrimary,
      onPrimary: c.textOnPrimary,
      primaryContainer: c.bgPrimarySubtle,
      onPrimaryContainer: c.textPrimary,
      secondary: c.bgContrast,
      onSecondary: c.textOnContrast,
      surface: c.bgSurface,
      onSurface: c.textPrimary,
      outline: c.borderDefault,
      outlineVariant: c.borderSubtle,
      error: c.bgDanger,
      onError: c.textOnPrimary,
    );

    final TextTheme textTheme = TextTheme(
      displayLarge: AppTextStyles.displayLarge,
      displayMedium: AppTextStyles.displayMedium,
      headlineLarge: AppTextStyles.headingH1,
      headlineMedium: AppTextStyles.headingH2,
      headlineSmall: AppTextStyles.headingH3,
      titleLarge: AppTextStyles.headingH4,
      titleMedium: AppTextStyles.headingH5,
      titleSmall: AppTextStyles.labelMediumSemiBold,
      bodyLarge: AppTextStyles.bodyLargeRegular,
      bodyMedium: AppTextStyles.bodyMediumRegular,
      bodySmall: AppTextStyles.bodySmallRegular,
      labelLarge: AppTextStyles.labelLarge,
      labelMedium: AppTextStyles.labelMedium,
      labelSmall: AppTextStyles.labelSmall,
    ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bgCanvas,
      canvasColor: c.bgCanvas,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgCanvas,
        foregroundColor: c.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      dividerTheme: DividerThemeData(
        color: c.borderSubtle,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
