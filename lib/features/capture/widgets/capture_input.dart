import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';

/// 把识别片段画成黄底的 [TextEditingController]。
///
/// 设计稿的 token 是圆角 6 的黄色块；`TextSpan` 只能给 `backgroundColor`（直角），
/// 但换成 WidgetSpan 会打断光标与输入法，代价远大于这点视觉差。取舍：保住
/// 编辑能力，用 `highlightMarkerSoft` 平铺底色。
class CaptureTextController extends TextEditingController {
  CaptureTextController({super.text});

  List<CaptureToken> tokens = const <CaptureToken>[];
  Color highlight = const Color(0xFFFFF4BF);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final String text = this.text;
    if (tokens.isEmpty || text.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final List<InlineSpan> spans = <InlineSpan>[];
    int cursor = 0;
    for (final CaptureToken token in tokens) {
      final int start = token.start.clamp(0, text.length);
      final int end = token.end.clamp(start, text.length);
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      if (end > start) {
        spans.add(
          TextSpan(
            text: text.substring(start, end),
            style: TextStyle(backgroundColor: highlight),
          ),
        );
      }
      cursor = end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(style: style, children: spans);
  }
}

/// C01 的输入区（设计稿 336×52，两行 16/500）。
class CaptureInput extends StatelessWidget {
  const CaptureInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.strings,
    required this.onChanged,
    this.onSubmitted,
  });

  static const Key fieldKey = Key('capture_input');

  final CaptureTextController controller;
  final FocusNode focusNode;
  final AppStrings strings;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TextStyle style = AppTextStyles.bodyLargeMedium.copyWith(
      color: c.textPrimary,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: TextField(
        key: fieldKey,
        controller: controller,
        focusNode: focusNode,
        autofocus: true,
        maxLines: null,
        minLines: 2,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => onSubmitted?.call(),
        onChanged: onChanged,
        cursorColor: c.textPrimary,
        cursorWidth: 2,
        cursorRadius: const Radius.circular(1),
        style: style,
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          hintText: strings.capturePlaceholder,
          hintStyle: style.copyWith(color: c.textDisabled),
        ),
      ),
    );
  }
}
