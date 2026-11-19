import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// App 在前台时收到服务端推送，在顶部滑入一条可点按的横幅。
///
/// 系统通知只负责 App 不在前台的情况，通知中心又是被动入口；用户正开着
/// App 时如果什么都不弹，实际感受就是「没有任何提示」。这里直接插到顶层
/// Overlay：不参与页面布局，也不会像 MaterialBanner 那样把内容顶下去。
class InAppBannerHost {
  InAppBannerHost({required this.overlay});

  static const Duration _visible = Duration(seconds: 4);

  /// 延迟取 overlay：横幅宿主在 initState 里创建，那时 Navigator 还没挂好。
  final OverlayState? Function() overlay;
  final GlobalKey<_BannerShellState> _key = GlobalKey<_BannerShellState>();

  OverlayEntry? _entry;
  Timer? _timer;
  bool _dismissing = false;

  /// 同一时刻只留一条：后来的通知直接顶掉上一条，避免叠成一摞。
  void show({
    required String title,
    required String body,
    required VoidCallback onTap,
  }) {
    final OverlayState? overlay = this.overlay();
    if (overlay == null) return;
    _removeEntry();
    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext context) => _BannerShell(
        key: _key,
        title: title,
        body: body,
        onTap: () {
          hide();
          onTap();
        },
        onDismissed: _removeEntry,
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(_visible, hide);
  }

  void hide() {
    _timer?.cancel();
    _timer = null;
    if (_entry == null || _dismissing) return;
    _dismissing = true;
    final _BannerShellState? state = _key.currentState;
    if (state == null) {
      // entry 还没挂到树上，直接摘掉即可。
      _removeEntry();
      return;
    }
    state.dismiss();
  }

  void _removeEntry() {
    _timer?.cancel();
    _timer = null;
    final OverlayEntry? entry = _entry;
    _entry = null;
    _dismissing = false;
    entry?.remove();
  }

  void dispose() => _removeEntry();
}

class _BannerShell extends StatefulWidget {
  const _BannerShell({
    super.key,
    required this.title,
    required this.body,
    required this.onTap,
    required this.onDismissed,
  });

  final String title;
  final String body;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  @override
  State<_BannerShell> createState() => _BannerShellState();
}

class _BannerShellState extends State<_BannerShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 160),
  )..forward();

  bool _closing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 先播退场动画，再让宿主摘掉 OverlayEntry。
  void dismiss() {
    if (_closing) return;
    _closing = true;
    _controller.reverse().whenComplete(widget.onDismissed);
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top;
    final Animation<double> curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Positioned(
      left: 16,
      right: 16,
      top: (top > 0 ? top : 24) + 8,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.25),
            end: Offset.zero,
          ).animate(curved),
          child: GestureDetector(
            onTap: widget.onTap,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: c.bgElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.borderSubtle),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 20,
                      color: c.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMediumMedium.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                          if (widget.body.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              widget.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmallRegular.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
