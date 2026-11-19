import 'package:anchor_app/widgets/anchor_sheet.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/capture/voice/sherpa_voice_session.dart';
import 'package:anchor_app/features/capture/voice/voice_session.dart';
import 'package:anchor_app/features/capture/widgets/voice_waveform.dart';

/// C02 Voice capture（设计稿 402×470 的底部抽屉）。
///
/// 识别走端侧 sherpa-onnx 流式模型：说话时逐字出稿，停顿断句后已识别的内容
/// 留在上方继续累积。确认后整段文字交回 C01，日期 / 项目仍走同一套解析。
class VoiceCaptureSheet extends StatefulWidget {
  const VoiceCaptureSheet({
    super.key,
    required this.strings,
    this.sessionFactory,
  });

  static const Key sheetKey = Key('voice_capture_sheet');
  static const Key stopKey = Key('voice_stop');
  static const Key cancelKey = Key('voice_cancel');
  static const Key confirmKey = Key('voice_confirm');
  static const Key timerKey = Key('voice_timer');

  static const double height = 470;

  final AppStrings strings;

  /// 测试注入假会话；正常打开时用真机端侧识别。
  final VoiceSession Function()? sessionFactory;

  @visibleForTesting
  static VoiceSession Function()? debugSessionFactory;

  static Future<String?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => AnchorSheet.showAdaptive<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x730D0D0F),
    builder: (BuildContext _) => VoiceCaptureSheet(strings: strings),
  );

  @override
  State<VoiceCaptureSheet> createState() => _VoiceCaptureSheetState();
}

class _VoiceCaptureSheetState extends State<VoiceCaptureSheet>
    with WidgetsBindingObserver {
  late final VoiceSession _session =
      (widget.sessionFactory ??
      VoiceCaptureSheet.debugSessionFactory ??
      SherpaVoiceSession.new)();
  final ScrollController _scroll = ScrollController();
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onChanged);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) unawaited(_session.start());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 真正切走才卸载模型；inactive 可能只是拉下通知栏，别打断用户。
    final bool away =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (away && _session.phase == VoicePhase.listening) {
      unawaited(_session.suspend());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onChanged);
    unawaited(_session.close());
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  void _finish([String? result]) {
    if (_closing) return;
    _closing = true;
    _session.removeListener(_onChanged);
    unawaited(_session.close());
    Navigator.of(context).pop(result);
  }

  void _toggleOrRetry() {
    if (_session.phase == VoicePhase.error) {
      unawaited(_session.start());
    } else {
      unawaited(_session.togglePause());
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final VoicePhase phase = _session.phase;
    final bool canUse = _session.text.trim().isNotEmpty;

    return Container(
      key: VoiceCaptureSheet.sheetKey,
      width: double.infinity,
      height: VoiceCaptureSheet.height,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s20,
        10,
        AppSpacing.s20,
        AppSpacing.s40,
      ),
      decoration: BoxDecoration(
        color: c.bgElevated,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: c.borderStrong,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(height: 24, child: _statusRow(s, c, phase)),
          const SizedBox(height: 18),
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: _transcriptView(s, c),
            ),
          ),
          const SizedBox(height: 18),
          VoiceWaveform(
            active: phase == VoicePhase.listening,
            level: _session.level,
          ),
          const SizedBox(height: 18),
          SizedBox(height: 76, child: _actions(s, c, phase, canUse)),
          const SizedBox(height: 18),
          Text(
            s.captureVoiceHint,
            maxLines: 2,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusRow(AppStrings s, AppSemanticColors c, VoicePhase phase) {
    final String label = switch (phase) {
      VoicePhase.preparing => s.captureVoicePreparing,
      VoicePhase.listening => s.captureListening,
      VoicePhase.paused => s.capturePaused,
      VoicePhase.error => s.captureVoiceErrorLabel,
    };
    final Color dot = switch (phase) {
      VoicePhase.listening => c.accentRed,
      VoicePhase.preparing => c.accentOrange,
      VoicePhase.paused => c.textTertiary,
      VoicePhase.error => c.textDanger,
    };

    return Row(
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
        ),
        const Spacer(),
        Text(
          s.captureElapsed(_session.elapsed),
          key: VoiceCaptureSheet.timerKey,
          style: AppTextStyles.labelSmall.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }

  Widget _transcriptView(AppStrings s, AppSemanticColors c) {
    final VoiceError? error = _session.error;
    if (error != null) {
      return Text(
        error == VoiceError.permissionDenied
            ? s.captureVoicePermission
            : s.captureVoiceFailed,
        style: AppTextStyles.bodyLargeRegular.copyWith(color: c.textSecondary),
      );
    }

    final String text = _session.text;
    if (text.isEmpty) {
      return Text(
        '…',
        style: AppTextStyles.headingH3.copyWith(color: c.textDisabled),
      );
    }

    final CaptureDraft draft = CaptureParser.parse(text);
    final List<CaptureToken> tokens = <CaptureToken>[...draft.tokens]
      ..sort((CaptureToken a, CaptureToken b) => a.start.compareTo(b.start));
    final List<InlineSpan> spans = <InlineSpan>[];
    int cursor = 0;
    for (final CaptureToken token in tokens) {
      if (token.start < cursor || token.end > text.length) continue;
      if (token.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, token.start)));
      }
      spans.add(_pill(text.substring(token.start, token.end), c));
      cursor = token.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return SingleChildScrollView(
      controller: _scroll,
      child: Text.rich(
        TextSpan(children: spans),
        style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
      ),
    );
  }

  InlineSpan _pill(String text, AppSemanticColors c) => WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.xs + 2),
      ),
      child: Text(
        text,
        style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
      ),
    ),
  );

  Widget _actions(
    AppStrings s,
    AppSemanticColors c,
    VoicePhase phase,
    bool canUse,
  ) {
    final bool preparing = phase == VoicePhase.preparing;
    final bool paused = phase == VoicePhase.paused;
    final bool failed = phase == VoicePhase.error;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        _CircleAction(
          key: VoiceCaptureSheet.cancelKey,
          size: 52,
          label: s.closeLabel,
          onTap: () => _finish(),
          background: c.bgSurface,
          border: c.borderDefault,
          child: Icon(Icons.close, size: 20, color: c.textPrimary),
        ),
        _CircleAction(
          key: VoiceCaptureSheet.stopKey,
          size: 76,
          label: failed
              ? s.captureResume
              : paused
              ? s.captureResume
              : s.captureStop,
          onTap: preparing ? null : _toggleOrRetry,
          background: c.bgSubtle,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: c.bgPrimary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: preparing
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        c.textOnPrimary,
                      ),
                    ),
                  )
                : paused || failed
                ? Icon(
                    failed ? Icons.refresh : Icons.play_arrow,
                    size: 26,
                    color: c.textOnPrimary,
                  )
                : Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: c.textOnPrimary,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
          ),
        ),
        _CircleAction(
          key: VoiceCaptureSheet.confirmKey,
          size: 52,
          label: s.captureUseText,
          onTap: canUse && !preparing ? () => _finish(_session.text) : null,
          background: c.bgPrimary,
          child: Icon(Icons.check, size: 20, color: c.textOnPrimary),
        ),
      ],
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    super.key,
    required this.size,
    required this.label,
    required this.onTap,
    required this.background,
    required this.child,
    this.border,
  });

  final double size;
  final String label;
  final VoidCallback? onTap;
  final Color background;
  final Color? border;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            border: border == null ? null : Border.all(color: border!),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}
