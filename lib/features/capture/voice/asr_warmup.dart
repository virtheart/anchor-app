import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:anchor_app/features/capture/voice/sherpa_voice_session.dart';

/// C01 记录卡、H01 Ask 这类「打开后随时可能点麦克风」的页面共用。
///
/// 入场结束后在后台把模型加载好，用户点语音即可直接开始；
/// 页面关闭或切到后台立刻释放，避免没在用的时候常驻一百多 MB。
mixin AsrWarmup<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  /// 模型初始化是同步的 FFI 调用，贴着入场动画做会掉帧，等转场结束再加载。
  static const Duration _delay = Duration(milliseconds: 300);

  Timer? _timer;
  AsrPrewarm? _warmup;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleWarmup();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _coolDown();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool away =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (away) {
      _coolDown();
    } else if (state == AppLifecycleState.resumed) {
      _scheduleWarmup();
    }
  }

  void _scheduleWarmup() {
    if (!mounted || _timer != null || _warmup != null) return;
    _timer = Timer(_delay, () {
      _timer = null;
      if (!mounted) return;
      _warmup ??= SherpaAsrModel.prewarm();
    });
  }

  void _coolDown() {
    _timer?.cancel();
    _timer = null;
    _warmup?.release();
    _warmup = null;
  }
}
