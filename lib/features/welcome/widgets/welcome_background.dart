import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 设计稿根 FRAME 的三层 fills：
/// 线性底色 + 左上白色光晕 + 右下灰色光晕（静态，不参与动画）。
class WelcomeBackground extends StatelessWidget {
  const WelcomeBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                AppWelcomeGradient.top,
                AppWelcomeGradient.middle,
                AppWelcomeGradient.bottom,
              ],
              stops: AppWelcomeGradient.stops,
            ),
          ),
          child: SizedBox.expand(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.36, -0.52),
              radius: 0.9,
              colors: <Color>[
                AppWelcomeGradient.topGlow,
                AppWelcomeGradient.topGlowTransparent,
              ],
            ),
          ),
          child: SizedBox.expand(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.90, 1.04),
              radius: 0.75,
              colors: <Color>[
                AppWelcomeGradient.bottomGlow,
                AppWelcomeGradient.bottomGlowTransparent,
              ],
            ),
          ),
          child: SizedBox.expand(),
        ),
      ],
    );
  }
}
