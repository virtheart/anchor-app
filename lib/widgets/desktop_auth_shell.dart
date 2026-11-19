import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/desktop_layout.dart';
import 'package:anchor_app/features/welcome/widgets/welcome_background.dart';
import 'package:anchor_app/widgets/home_indicator.dart';

/// 认证 / 引导表单页里的一块内容：设计稿里的纵向位置 [top]、可选固定高度 [height]。
///
/// 手机上按这两个数落在 402 × 874 的设计画布里；桌面上忽略 [top] 的绝对位置，
/// 只用它决定先后顺序，按流式排版（见 [AuthCanvas]）。
class AuthSlot {
  const AuthSlot({required this.top, this.height, required this.child});

  final double top;
  final double? height;
  final Widget child;
}

/// 表单页画布：
/// - 手机 / 窄窗口：与原先完全一致的 402 × 874 设计画布，按短边等比缩放；
/// - 桌面宽窗口：左半品牌面板 + 右半流式表单（不再是放大的手机画面）。
class AuthCanvas extends StatelessWidget {
  const AuthCanvas({super.key, required this.slots});

  final List<AuthSlot> slots;

  @override
  Widget build(BuildContext context) {
    if (useDesktopLayout(context)) return _desktop(context);
    return _mobile(context);
  }

  Widget _mobile(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double sx =
            constraints.maxWidth / AppOnboardingMetrics.designWidth;
        final double sy =
            constraints.maxHeight / AppOnboardingMetrics.designHeight;
        final double scale = sx < sy ? sx : sy;
        return Center(
          child: SizedBox(
            width: AppOnboardingMetrics.designWidth * scale,
            height: AppOnboardingMetrics.designHeight * scale,
            child: Stack(
              children: <Widget>[
                for (final AuthSlot s in slots)
                  Positioned(
                    left: 20 * scale,
                    top: s.top * scale,
                    width: AppOnboardingMetrics.contentWidth * scale,
                    height: s.height == null ? null : s.height! * scale,
                    child: s.child,
                  ),
                HomeIndicator(color: AppWelcomeColors.homeIndicatorOf(context)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _desktop(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<AuthSlot> ordered = List<AuthSlot>.of(slots)
      ..sort((AuthSlot a, AuthSlot b) => a.top.compareTo(b.top));

    return Row(
      children: <Widget>[
        const Expanded(child: _BrandPanel()),
        Expanded(
          child: ColoredBox(
            color: c.bgCanvas,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 48,
                  vertical: 40,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < ordered.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 20),
                        ordered[i].height == null
                            ? ordered[i].child
                            : SizedBox(
                                height: ordered[i].height,
                                child: ordered[i].child,
                              ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 桌面左半：欢迎页同款背景 + 品牌标识。
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: WelcomeBackground()),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Image.asset('assets/images/anchor_symbol.png', width: 96),
              const SizedBox(height: 20),
              Text(
                'HostBox',
                style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
