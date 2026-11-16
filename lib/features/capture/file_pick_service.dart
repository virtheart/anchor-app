import 'package:flutter/services.dart';

/// 用户在系统文件选择器里挑的本地文件。
class PickedLocalFile {
  const PickedLocalFile({required this.name, this.size});

  final String name;

  /// 系统没有返回大小时为 null。
  final int? size;
}

/// 文件选择的平台桥：Android 端走 `ACTION_OPEN_DOCUMENT`。
///
/// 工程目前没有文件选择插件，这里用一个最小的 MethodChannel 实现；其他平台
/// 或测试环境没有注册实现时返回 null，由调用方提示「无法打开选择器」。
class FilePickService {
  const FilePickService._();

  static const MethodChannel channel = MethodChannel('anchor_app/files');

  static Future<PickedLocalFile?> pick() async {
    try {
      final Map<Object?, Object?>? result = await channel
          .invokeMethod<Map<Object?, Object?>>('pickFile');
      if (result == null) return null;
      final Object? name = result['name'];
      if (name is! String || name.isEmpty) return null;
      final Object? size = result['size'];
      return PickedLocalFile(name: name, size: size is int ? size : null);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
