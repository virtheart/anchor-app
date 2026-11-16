import 'dart:async';

import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/widgets/voice_waveform.dart';

/// C02 Voice capture（设计稿 402×470 的底部抽屉）。
///
/// 没有接入语音识别：转写用 [AppStrings.captureVoiceSample] 的分段示例逐段
/// 「说出来」，识别片段画成灰底胶囊。确认后把整段文字交回 C01 的输入框，
/// 后面的日期 / 项目识别仍走同一套解析 —— 语音和手打最终走同一条路。
class VoiceCaptureSheet extends StatefulWidget {
  const VoiceCaptureSheet({super.key, required this.strings});

  static const Key sheetKey = Key('voice_capture_sheet');
  static const Key stopKey = Key('voice_stop');
  static const Key cancelKey = Key('voice_cancel');
  static const Key confirmKey = Key('voice_confirm');
  static const Key timerKey = Key('voice_timer');

  static const double height = 470;

  final AppStrings strings;

  static Future<String?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x730D0D0F),
    builder: (BuildContext _) => VoiceCaptureSheet(strings: strings),
  );

  @override
  State<VoiceCaptureSheet> createState() => _VoiceCaptureSheetState();
}

class _VoiceCaptureSheetState extends State<VoiceCaptureSheet> {
  /// 已经「听到」的片段数，从 0 逐段涨到整句。
  int _revealed = 0;
  bool _listening = true;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;

  List<(String, bool)> get _parts => widget.strings.captureVoiceSample;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 900), (Timer timer) {
      if (!mounted) return;
      setState(() {
        if (_listening) _elapsed += const Duration(milliseconds: 900);
        if (_revealed < _parts.length) _revealed++;
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// 已经说出来的文字（交给 C01 填进输入框）。
  String get _transcript => <String>[
    for (int i = 0; i < _revealed && i < _parts.length; i++) _parts[i].$1,
  ].join();

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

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
          SizedBox(height: 24, child: _statusRow(s, c)),
          const SizedBox(height: 18),
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: _transcriptView(s, c),
            ),
          ),
          const SizedBox(height: 18),
          VoiceWaveform(active: _listening),
          const SizedBox(height: 18),
          SizedBox(height: 76, child: _actions(s, c)),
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

  Widget _statusRow(AppStrings s, AppSemanticColors c) => Row(
    children: <Widget>[
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: _listening ? c.accentRed : c.textTertiary,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        _listening ? s.captureListening : s.capturePaused,
        style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
      ),
      const Spacer(),
      Text(
        s.captureElapsed(_elapsed),
        key: VoiceCaptureSheet.timerKey,
        style: AppTextStyles.labelSmall.copyWith(color: c.textSecondary),
      ),
    ],
  );

  Widget _transcriptView(AppStrings s, AppSemanticColors c) {
    if (_revealed == 0) {
      return Text(
        '…',
        style: AppTextStyles.headingH3.copyWith(color: c.textDisabled),
      );
    }
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          for (int i = 0; i < _revealed && i < _parts.length; i++)
            if (_parts[i].$2)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: c.bgSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.xs + 2),
                  ),
                  child: Text(
                    _parts[i].$1,
                    style: AppTextStyles.headingH4.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              )
            else
              TextSpan(text: _parts[i].$1),
        ],
      ),
      style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
    );
  }

  Widget _actions(AppStrings s, AppSemanticColors c) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      _CircleAction(
        key: VoiceCaptureSheet.cancelKey,
        size: 52,
        label: s.closeLabel,
        onTap: () => Navigator.of(context).pop(),
        background: c.bgSurface,
        border: c.borderDefault,
        child: Icon(Icons.close, size: 20, color: c.textPrimary),
      ),
      _CircleAction(
        key: VoiceCaptureSheet.stopKey,
        size: 76,
        label: _listening ? s.captureStop : s.captureResume,
        onTap: () => setState(() => _listening = !_listening),
        background: c.bgSubtle,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: c.bgPrimary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: _listening
              ? Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: c.textOnPrimary,
                    borderRadius: BorderRadius.circular(5),
                  ),
                )
              : Icon(Icons.play_arrow, size: 26, color: c.textOnPrimary),
        ),
      ),
      _CircleAction(
        key: VoiceCaptureSheet.confirmKey,
        size: 52,
        label: s.captureUseText,
        onTap: _revealed == 0
            ? null
            : () => Navigator.of(context).pop(_transcript),
        background: c.bgPrimary,
        child: Icon(Icons.check, size: 20, color: c.textOnPrimary),
      ),
    ],
  );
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
