import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 成员头像。设计稿是照片，仓库里没有这些人的头像资源，用首字母圆代替，
/// 颜色取 accent 语义色，深色下自动提亮（与项目页的 _AvatarStack 一致）。
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    this.avatarKey,
    this.size = 40,
  });

  final String name;

  /// 决定配色的稳定 key；不传时用名字。
  final String? avatarKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color color = _color(c, avatarKey ?? name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: AppTextStyles.bodyMediumMedium.copyWith(
          fontSize: size * 0.36,
          height: 1,
          color: color,
        ),
      ),
    );
  }

  static Color _color(AppSemanticColors c, String key) =>
      switch (key.toLowerCase()) {
        'riley' || 'r' => c.accentPink,
        'jonah' || 'j' => c.accentPurple,
        'maya' || 'm' => c.accentOrange,
        'ava' || 'a' => c.accentSky,
        'ben' || 'b' => c.accentGreen,
        'sam' => c.accentRed,
        'diego' || 'd' => c.accentSky,
        _ => c.accentSky,
      };
}
