import 'package:flutter/services.dart';

/// 用户在系统文件选择器里挑的本地文件。
class PickedLocalFile {
  const PickedLocalFile({
    required this.name,
    required this.bytes,
    this.mimeType = 'application/octet-stream',
  });

  final String name;
  final Uint8List bytes;
  final String mimeType;

  int get size => bytes.length;
}

/// 文件选择的平台桥：Android 端走 `ACTION_OPEN_DOCUMENT`，直接读回字节，
/// 由 CollaborationApi 上传。其他平台或测试环境没有注册实现时返回 null。
class FilePickService {
  const FilePickService._();

  static const MethodChannel channel = MethodChannel('anchor_app/files');

  static Future<PickedLocalFile?> pick() async {
    try {
      final Map<Object?, Object?>? result = await channel
          .invokeMethod<Map<Object?, Object?>>('pickFile');
      if (result == null) return null;
      final Object? name = result['name'];
      final Object? bytes = result['bytes'];
      if (name is! String || name.isEmpty || bytes is! Uint8List) return null;
      return PickedLocalFile(
        name: name,
        bytes: bytes,
        mimeType: result['mime'] as String? ?? 'application/octet-stream',
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
