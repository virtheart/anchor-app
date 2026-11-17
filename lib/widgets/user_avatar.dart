import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/media_url.dart';

/// 用户头像：有上传图时读服务端，没有时回落到品牌占位图。
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.size,
    this.avatarUrl,
    this.onTap,
    this.showEditBadge = false,
    this.semanticLabel,
  });

  static const String fallbackAsset = 'assets/images/profile_avatar.png';

  final double size;
  final String? avatarUrl;
  final VoidCallback? onTap;
  final bool showEditBadge;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? url = avatarUrl;

    final Widget image = url == null || url.isEmpty
        ? _fallback()
        : CachedNetworkImage(
            imageUrl: resolveApiMediaUrl(url),
            width: size,
            height: size,
            fit: BoxFit.cover,
            fadeInDuration: Duration.zero,
            placeholder: (_, _) => Container(color: c.bgSurface),
            errorWidget: (_, _, _) => _fallback(),
          );

    Widget content = SizedBox(
      width: size,
      height: size,
      child: ClipOval(child: image),
    );

    if (showEditBadge) {
      final double badge = (size * 0.34).clamp(22.0, 32.0).toDouble();
      content = Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          content,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: badge,
              height: badge,
              decoration: BoxDecoration(
                color: c.bgPrimary,
                shape: BoxShape.circle,
                border: Border.all(color: c.bgCanvas, width: 2),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.photo_camera_outlined,
                size: badge * 0.55,
                color: c.textOnPrimary,
              ),
            ),
          ),
        ],
      );
    }

    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      ),
    );
  }

  Widget _fallback() =>
      Image.asset(fallbackAsset, width: size, height: size, fit: BoxFit.cover);
}
