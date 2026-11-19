import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/voice_capture_sheet.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// H 分区共用的小部件：品牌方块、顶栏、输入条、方形勾选框。
///
/// 顶栏与输入条在 H01–H07 里反复出现，集中在这里可以保证 48 的圆钮、
/// 64 高的输入胶囊在每一页都一致。

/// 黄色圆角方 + ink 品牌符号（H 设计稿里的 Docket 头像）。
class DocketMark extends StatelessWidget {
  const DocketMark({super.key, required this.size, this.radius});

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        color: c.highlightMarker,
        borderRadius: BorderRadius.circular(radius ?? size * 0.27),
      ),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(c.highlightOnMarker, BlendMode.srcIn),
        child: Image.asset(
          'assets/images/anchor_symbol.png',
          fit: BoxFit.contain,
          semanticLabel: AppStrings.of(context).assistantTitle,
        ),
      ),
    );
  }
}

/// H 分区的流程顶栏：48 圆钮 + 居中标题 + 右侧动作。
class AssistantTopBar extends StatelessWidget {
  const AssistantTopBar({
    super.key,
    this.title = '',
    this.onBack,
    this.leadingIcon = Icons.arrow_back_rounded,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final IconData leadingIcon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 8,
        20,
        0,
      ),
      child: SizedBox(
        height: 52,
        child: Row(
          children: <Widget>[
            AnchorRoundIconButton(
              icon: leadingIcon,
              size: 40,
              iconSize: 20,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Center(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

/// 底部输入胶囊（H01 的 Ask / H07 的 Reply 共用）。
///
/// 发出去之后自己清空；麦克风复用 C02 的语音抽屉，识别结果回填到输入框，
/// 用户确认后再自己按发送。
class AssistantComposer extends StatefulWidget {
  const AssistantComposer({
    super.key,
    required this.strings,
    required this.hint,
    required this.onSend,
    this.initialText,
  });

  final AppStrings strings;
  final String hint;
  final ValueChanged<String> onSend;
  final String? initialText;

  @override
  State<AssistantComposer> createState() => _AssistantComposerState();
}

class _AssistantComposerState extends State<AssistantComposer> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send() {
    final String text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.onSend(text);
  }

  Future<void> _voice() async {
    final String? spoken = await VoiceCaptureSheet.show(
      context,
      strings: widget.strings,
    );
    if (!mounted) return;
    if (spoken != null && spoken.isNotEmpty) {
      _controller.text = spoken;
      _controller.selection = TextSelection.collapsed(offset: spoken.length);
    }
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: c.borderSubtle),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
              cursorColor: c.textPrimary,
              decoration: InputDecoration.collapsed(
                hintText: widget.hint,
                hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: s.assistantMicLabel,
            child: GestureDetector(
              onTap: _voice,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.mic_none_rounded,
                  size: 20,
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: s.assistantSend,
            child: GestureDetector(
              onTap: _send,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 20,
                  color: c.textOnPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// H04 / H05 的方形勾选框：选中态实心 `bg/primary` + 白勾。
class AssistantCheck extends StatelessWidget {
  const AssistantCheck({
    super.key,
    required this.done,
    required this.onTap,
    this.size = 26,
  });

  final bool done;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      checked: done,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: done ? c.bgPrimary : c.bgSurface,
            borderRadius: BorderRadius.circular(size * 0.3),
            border: done ? null : Border.all(color: c.borderStrong, width: 1.5),
          ),
          alignment: Alignment.center,
          child: done
              ? Icon(
                  Icons.check_rounded,
                  size: size * 0.64,
                  color: c.textOnPrimary,
                )
              : null,
        ),
      ),
    );
  }
}

/// AI 生成内容的显式标识：紧贴内容持续展示「AI生成」。
class AiGeneratedBadge extends StatelessWidget {
  const AiGeneratedBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String label = AppStrings.of(context).assistantText('ai_generated');
    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 3,
        ),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.auto_awesome,
              size: compact ? 11 : 12,
              color: c.textTertiary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textTertiary,
                fontSize: compact ? 11 : 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// H04 / H07 的胶囊按钮（带图标，实心或描边）。
class AssistantPillButton extends StatelessWidget {
  const AssistantPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final Color fg = filled ? c.textOnPrimary : c.textPrimary;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: filled ? c.bgPrimary : c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: filled ? null : Border.all(color: c.borderStrong),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppTextStyles.bodySmallMedium.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
