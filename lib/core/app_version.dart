import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 设置页 / 关于页显示的版本号统一从这里读，不要在 UI 里写死。
class AppVersion {
  AppVersion._();

  /// 测试里替换成假的 PackageInfo，避免依赖平台通道。
  @visibleForTesting
  static Future<PackageInfo> Function() load = PackageInfo.fromPlatform;

  /// 形如 `1.3.0 (2026111902)`；构建号为空时只显示版本号。
  static Future<String> label() async {
    try {
      final PackageInfo info = await load();
      final String version = info.version.trim();
      final String build = info.buildNumber.trim();
      if (version.isEmpty) return '—';
      return build.isEmpty ? version : '$version ($build)';
    } catch (_) {
      return '—';
    }
  }
}

/// 给需要展示版本号的 StatefulWidget 用：进页面时读一次即可。
mixin AppVersionState<T extends StatefulWidget> on State<T> {
  String appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final String label = await AppVersion.label();
    if (!mounted) return;
    setState(() => appVersion = label);
  }
}
