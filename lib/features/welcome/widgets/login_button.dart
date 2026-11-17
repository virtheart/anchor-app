import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/login_provider.dart';

/// Welcome 下方左右并排的第三方登录按钮。
///
/// 左侧是深底白字（主），右侧是白底描边（次）—— 两个入口并排时保留一个视觉主次，
/// 和设计稿原本只有一个深色主按钮的重量感一致。
///
/// 品牌标识用官方矢量素材（assets/brands/*.png，来源 Simple Icons 收录的
/// 品牌官方 mark，24×24 画布、192px 单色渲染），运行时按按钮前景色着色，
/// 不自己画图标也不用通用 Material 图标代替。
class LoginButton extends StatelessWidget {
  const LoginButton({
    super.key,
    required this.provider,
    required this.strings,
    required this.onTap,
    this.primary = false,
    this.compact = false,
    this.dense = false,
  });

  static Key keyOf(LoginProvider provider) => Key('login_${provider.name}');

  /// 品牌 mark 的显示尺寸；24 画布里有留白，视觉上接近 18 的图标。
  static const double markSize = 22;

  final LoginProvider provider;
  final AppStrings strings;
  final Future<void> Function() onTap;
  final bool primary;

  /// 三个入口并排时按钮只有约 113 宽，收窄图标 / 内边距并改用短品牌名。
  final bool compact;

  /// 四个入口并排时每个只有约 81 宽，只留品牌图标，用无障碍标签补齐含义。
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color foreground = primary ? c.textOnPrimary : c.textPrimary;
    final double iconSize = dense ? 26 : (compact ? 18 : markSize);
    final double horizontalPadding = dense ? 4 : (compact ? 8 : 12);
    final double gap = dense ? 4 : (compact ? 6 : AppSpacing.s8);
    final TextStyle labelStyle = compact
        ? AppTextStyles.labelMedium
        : AppTextStyles.labelLarge;

    // 素材是黑色单色 + 透明底，srcIn 按前景色着色。
    final Widget mark = Image.asset(
      'assets/brands/${provider.name}.png',
      width: iconSize,
      height: iconSize,
      color: foreground,
      colorBlendMode: BlendMode.srcIn,
      excludeFromSemantics: true,
    );

    return Material(
      color: primary ? c.bgPrimary : c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        key: keyOf(provider),
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Container(
          decoration: primary
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: c.borderDefault),
                ),
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: dense
              ? Center(
                  child: Semantics(
                    label: strings.loginLabel(provider),
                    child: mark,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    mark,
                    SizedBox(width: gap),
                    // 文案较长时收窄而不是溢出（测试用的 Ahem 字体每字 1em）。
                    Flexible(
                      child: Text(
                        compact
                            ? strings.shortLoginLabel(provider)
                            : strings.loginLabel(provider),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle.copyWith(color: foreground),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
