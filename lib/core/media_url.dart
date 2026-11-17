import 'package:anchor_app/core/auth_api.dart';

/// 服务端返回的站内资源路径（如头像 `/api/app/avatars/...`）转成完整 URL。
String resolveApiMediaUrl(String path) {
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  final Uri base = Uri.parse(ApiConfig.baseUrl);
  final Uri relative = Uri.parse(path);
  return base
      .replace(
        path: relative.path,
        query: relative.hasQuery ? relative.query : null,
        fragment: null,
      )
      .toString();
}
