import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/media_url.dart';

/// 用户头像：有上传图时读服务端，没有时回落到品牌占位图。
///
/// 弱网下图片可能只下载了一部分就被缓存下来，之后会一直解码失败。
/// 这里在加载失败时清掉这张图的磁盘缓存并重试一次，避免永久卡在占位图。
class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    required this.size,
    this.avatarUrl,
    this.onTap,
    this.showEditBadge = false,
    this.pending = false,
    this.semanticLabel,
  });

  static const String fallbackAsset = 'assets/images/profile_avatar.png';

  final double size;
  final String? avatarUrl;
  final VoidCallback? onTap;
  final bool showEditBadge;

  /// 新头像正在审核：仍显示旧图，右下角换成「审核中」角标。
  final bool pending;
  final String? semanticLabel;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  int _attempt = 0;
  String? _retryScheduledFor;

  @override
  void didUpdateWidget(covariant UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _attempt = 0;
      _retryScheduledFor = null;
    }
  }

  void _handleError(String url, Object error) {
    // 只重试一次；404 说明服务端确实没有这张图，重试没有意义。
    if (_attempt >= 1) return;
    if (error is NetworkImageLoadException && error.statusCode == 404) return;
    if (_retryScheduledFor == url) return;
    _retryScheduledFor = url;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await CachedNetworkImage.evictFromCache(url);
      if (!mounted) return;
      setState(() => _attempt += 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String? rawUrl = widget.avatarUrl;
    final String? url = rawUrl == null || rawUrl.isEmpty
        ? null
        : resolveApiMediaUrl(rawUrl);

    final Widget image = url == null
        ? _fallback()
        : CachedNetworkImage(
            key: ValueKey<String>('$url#$_attempt'),
            imageUrl: url,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.cover,
            fadeInDuration: Duration.zero,
            placeholder: (_, _) => Container(color: c.bgSurface),
            errorWidget: (_, failedUrl, error) {
              _handleError(failedUrl, error);
              return _fallback();
            },
          );

    Widget content = SizedBox(
      width: widget.size,
      height: widget.size,
      child: ClipOval(child: image),
    );

    if (widget.showEditBadge || widget.pending) {
      final double badge = (widget.size * 0.34).clamp(22.0, 32.0).toDouble();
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
                color: widget.pending ? c.accentOrange : c.bgPrimary,
                shape: BoxShape.circle,
                border: Border.all(color: c.bgCanvas, width: 2),
              ),
              alignment: Alignment.center,
              child: Icon(
                widget.pending
                    ? Icons.hourglass_top
                    : Icons.photo_camera_outlined,
                size: badge * 0.55,
                color: c.textOnPrimary,
              ),
            ),
          ),
        ],
      );
    }

    if (widget.onTap == null) return content;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      ),
    );
  }

  Widget _fallback() => Image.asset(
    UserAvatar.fallbackAsset,
    width: widget.size,
    height: widget.size,
    fit: BoxFit.cover,
  );
}
