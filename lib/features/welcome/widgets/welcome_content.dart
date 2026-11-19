import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/features/auth/widgets/legal_consent_checkbox.dart';
import 'package:anchor_app/features/welcome/widgets/login_button.dart';
import 'package:anchor_app/features/welcome/widgets/welcome_button.dart';
import 'package:anchor_app/widgets/home_indicator.dart';

/// 下半部分：整组只在首次进入做一次淡入 + 上滑（由页面传入 [fade] / [slide]），
/// 之后标题 / 副标题随 [index] 切换，其余元素保持不动。
class WelcomeContent extends StatelessWidget {
  const WelcomeContent({
    super.key,
    required this.index,
    required this.strings,
    required this.logins,
    required this.fade,
    required this.slide,
    required this.onLogin,
    required this.onEmail,
    required this.legalAccepted,
    required this.onLegalChanged,
    required this.x,
    required this.y,
  });

  final int index;
  final AppStrings strings;

  /// 按机型挑出来的第三方登录入口，左右顺序即列表顺序。
  final List<LoginProvider> logins;

  final Animation<double> fade;
  final Animation<Offset> slide;

  /// 第三方登录入口；页面按 provider 决定走哪套 SDK。
  final Future<void> Function(LoginProvider provider) onLogin;

  /// 邮箱登录：进入 A05/A07 邮箱认证页，不再直接进主页面。
  final Future<void> Function() onEmail;

  /// 首次登录的隐私合规勾选。未勾选时由页面拦住所有登录入口。
  final bool legalAccepted;
  final ValueChanged<bool> onLegalChanged;

  final double Function(double) x;
  final double Function(double) y;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: Stack(
          children: <Widget>[
            Positioned(
              key: const Key('welcome_brand_glyph'),
              left: x(20),
              top: y(492),
              width: x(40),
              height: y(40),
              child: const _BrandGlyph(),
            ),
            Positioned(
              left: x(20),
              top: y(548),
              width: x(362),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                layoutBuilder: _topLeftLayout,
                child: Text(
                  strings.headlines[index],
                  key: ValueKey<int>(index),
                  style: AppTextStyles.displayMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
            Positioned(
              left: x(20),
              top: y(600),
              width: x(330),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                layoutBuilder: _topLeftLayout,
                child: Text(
                  strings.subtitles[index],
                  key: ValueKey<int>(index),
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
            ),
            // 第三方登录：等宽并排，左侧深底为主、其余描边为次。
            // 后台一个渠道都没启用时整行隐藏，只保留邮箱入口。
            if (logins.isNotEmpty)
              Positioned(
                left: x(20),
                top: y(684),
                width: x(362),
                height: y(56),
                child: Row(
                  // 必须 stretch：Row 默认 crossAxisAlignment.center，
                  // 按钮会缩到文字自然高度（约 20），56 的行高变成空白。
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < logins.length; i++) ...<Widget>[
                      if (i > 0) SizedBox(width: x(12)),
                      Expanded(
                        child: LoginButton(
                          provider: logins[i],
                          strings: strings,
                          primary: i == 0,
                          compact: logins.length > 2,
                          dense: logins.length > 3,
                          onTap: () => onLogin(logins[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            Positioned(
              left: x(20),
              top: y(756),
              width: x(362),
              height: y(44),
              child: WelcomeButton(
                label: strings.continueWithEmail,
                icon: Icons.mail_outline,
                onTap: onEmail,
              ),
            ),
            // 登录前的一次性合规勾选：未勾选时页面拦住邮箱 / 第三方入口。
            Positioned(
              left: x(20),
              top: y(810),
              width: x(362),
              child: LegalConsentCheckbox(
                value: legalAccepted,
                onChanged: onLegalChanged,
              ),
            ),
            HomeIndicator(color: AppWelcomeColors.homeIndicatorOf(context)),
          ],
        ),
      ),
    );
  }
}

/// [AnimatedSwitcher] 默认布局器是 `Stack(alignment: center)`：父级只给了宽度、
/// 没给高度，`Text` 拿到松约束会缩到自身文字宽度，然后被居中 ——
/// 标题就比副标题多缩进了一截，看起来没左对齐。这里改成左上对齐。
Widget _topLeftLayout(Widget? current, List<Widget> previous) => Stack(
  alignment: Alignment.topLeft,
  children: <Widget>[...previous, ?current],
);

/// 品牌方块：40×40 黄色 r=12，内嵌深色 Symbol 26×15。
class _BrandGlyph extends StatelessWidget {
  const _BrandGlyph();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppSemanticColors.of(context).highlightMarker,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Center(
        child: Image.asset(
          'assets/images/anchor_symbol.png',
          width: 26,
          height: 15,
          // 黄色块上的符号两态都是 ink（highlight/on-marker 在 Light / Dark 同值），
          // 不能跟着 text/primary 变成白色。
          color: AppSemanticColors.of(context).highlightOnMarker,
          colorBlendMode: BlendMode.srcIn,
          semanticLabel: AppStrings.of(context).brandLabel,
        ),
      ),
    );
  }
}
