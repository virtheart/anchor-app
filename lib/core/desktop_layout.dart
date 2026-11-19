import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 桌面布局断点：窗口宽度达到这个值就走「左侧导航 + 右侧内容」的桌面壳层。
const double kDesktopBreakpoint = 900;

/// 当前平台是否是桌面（macOS / Windows / Linux）。
bool get isDesktopPlatform =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux);

/// 是否使用桌面壳层。
///
/// 只在桌面平台且窗口够宽时生效：手机（含平板横屏）继续走底部胶囊导航，
/// 移动端的视觉与交互完全不变。
bool useDesktopLayout(BuildContext context) =>
    isDesktopPlatform && MediaQuery.sizeOf(context).width >= kDesktopBreakpoint;

/// 桌面内容区最大宽度：固定 px 的卡片布局在更宽时会被拉长，限宽居中。
const double kDesktopContentMaxWidth = 760;

/// 桌面双栏的「详情栏」宿主：由 HomePage 在桌面壳层里提供。
///
/// 任务详情这类原本 `Navigator.push` 整页覆盖的页面，在桌面端改成显示到右侧详情栏，
/// 左边的列表保持不动。没有宿主（手机、测试、单页预览）时调用方照旧走整页 push。
class DesktopDetailHost extends InheritedWidget {
  const DesktopDetailHost({
    super.key,
    required this.controller,
    required super.child,
  });

  final DesktopDetailController controller;

  /// 只在桌面壳层内返回非空。
  static DesktopDetailController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<DesktopDetailHost>()?.controller;

  @override
  bool updateShouldNotify(DesktopDetailHost oldWidget) =>
      controller != oldWidget.controller;
}

class DesktopDetailController extends ChangeNotifier {
  Widget? _page;
  Object _token = Object();
  Completer<void>? _closed;

  Widget? get page => _page;
  Object get token => _token;

  /// 把 [page] 显示到详情栏；返回的 Future 在被关闭或被另一个详情替换时完成，
  /// 与整页 push 的「返回后」语义一致（调用方常在这之后同步状态）。
  Future<void> show(Widget page) {
    _closed?.complete();
    final Completer<void> done = Completer<void>();
    _closed = done;
    _page = page;
    _token = Object();
    notifyListeners();
    return done.future;
  }

  void close() {
    if (_page == null) return;
    _page = null;
    _closed?.complete();
    _closed = null;
    notifyListeners();
  }
}

/// Inbox / Calendar 这类需要横向空间的页面在桌面内容区里的最大宽度。
const double kDesktopWideContentMaxWidth = 1100;
