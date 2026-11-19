import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// 头像裁剪：正方形取景区可缩放拖动，确认后按圆形取景导出 PNG。
///
/// 不依赖原生裁剪插件，直接用 [RepaintBoundary] 把当前可见区域截出来，
/// 所以导出分辨率与屏幕无关（统一 800px），也不用给 Android/iOS 加配置。
class AvatarCropPage extends StatefulWidget {
  const AvatarCropPage({super.key, required this.bytes});

  final Uint8List bytes;

  static const Key confirmKey = Key('avatar_crop_confirm');
  static const Key cancelKey = Key('avatar_crop_cancel');
  static const Key viewportKey = Key('avatar_crop_viewport');

  /// 裁剪结果；用户取消时为 null。
  static Future<Uint8List?> show(BuildContext context, Uint8List bytes) =>
      Navigator.of(context).push<Uint8List>(
        MaterialPageRoute<Uint8List>(
          fullscreenDialog: true,
          builder: (BuildContext _) => AvatarCropPage(bytes: bytes),
        ),
      );

  @override
  State<AvatarCropPage> createState() => _AvatarCropPageState();
}

class _AvatarCropPageState extends State<AvatarCropPage> {
  static const double _outputSize = 800;

  final GlobalKey _boundaryKey = GlobalKey();
  final TransformationController _controller = TransformationController();

  double _side = 0;
  bool _exporting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final RenderObject? object = _boundaryKey.currentContext
          ?.findRenderObject();
      if (object is! RenderRepaintBoundary) {
        _toast(AppStrings.of(context).avatarUploadFailed);
        return;
      }
      final double pixelRatio = _side <= 0 ? 3 : (_outputSize / _side);
      final ui.Image image = await object.toImage(pixelRatio: pixelRatio);
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();
      if (data == null) {
        if (mounted) _toast(AppStrings.of(context).avatarUploadFailed);
        return;
      }
      if (mounted) {
        Navigator.of(context).pop(data.buffer.asUint8List());
      }
    } catch (_) {
      if (mounted) _toast(AppStrings.of(context).avatarUploadFailed);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  TextButton(
                    key: AvatarCropPage.cancelKey,
                    onPressed: _exporting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(
                      s.cancelLabel,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.avatarCropTitle,
                    style: AppTextStyles.bodyLargeMedium.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    key: AvatarCropPage.confirmKey,
                    onPressed: _exporting ? null : _confirm,
                    child: Text(
                      s.avatarCropConfirm,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints c) {
                    final double side =
                        (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight) -
                        32;
                    _side = side;
                    return SizedBox(
                      width: side,
                      height: side,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          RepaintBoundary(
                            key: _boundaryKey,
                            child: ClipRect(
                              child: InteractiveViewer(
                                key: AvatarCropPage.viewportKey,
                                transformationController: _controller,
                                minScale: 1,
                                maxScale: 4,
                                clipBehavior: Clip.hardEdge,
                                child: Image.memory(
                                  widget.bytes,
                                  width: side,
                                  height: side,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                ),
                              ),
                            ),
                          ),
                          // 圆形取景提示：只做视觉参考，导出仍是正方形 PNG。
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _CropMaskPainter(),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Text(
                s.avatarCropHint,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: Colors.white54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 正方形四周压暗，中间留一个圆形亮区。
class _CropMaskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.shortestSide / 2;
    final Offset center = Offset(size.width / 2, size.height / 2);

    final Path outer = Path()
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      outer,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _CropMaskPainter oldDelegate) => false;
}
