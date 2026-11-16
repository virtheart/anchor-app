import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// 意见反馈：内容必填、联系方式可选。
///
/// 没有后端，提交后清空输入并给一句确认提示；真正接入时把 [_submit] 换成
/// 接口调用即可，页面不需要改。
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  static const Key messageKey = Key('feedback_message');
  static const Key contactKey = Key('feedback_contact');
  static const Key errorKey = Key('feedback_error');
  static const Key submitKey = Key('feedback_submit');

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final TextEditingController _message = TextEditingController();
  final TextEditingController _contact = TextEditingController();
  bool _showError = false;

  @override
  void dispose() {
    _message.dispose();
    _contact.dispose();
    super.dispose();
  }

  void _submit() {
    final AppStrings s = AppStrings.of(context);
    if (_message.text.trim().isEmpty) {
      setState(() => _showError = true);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _showError = false;
      _message.clear();
      _contact.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.feedbackSent),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double top = MediaQuery.viewPaddingOf(context).top > 0
        ? MediaQuery.viewPaddingOf(context).top + 6
        : AppSplashMetrics.statusBarHeight.toDouble();

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          top,
          AppSpacing.screenMargin,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SettingsTopBar(title: s.feedbackLabel),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: 160,
                      child: _Field(
                        key: FeedbackPage.messageKey,
                        controller: _message,
                        hint: s.feedbackHint,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        onChanged: () {
                          if (_showError) setState(() => _showError = false);
                        },
                      ),
                    ),
                    if (_showError)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          s.feedbackRequired,
                          key: FeedbackPage.errorKey,
                          style: AppTextStyles.bodySmallRegular.copyWith(
                            color: c.textDanger,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 56,
                      child: _Field(
                        key: FeedbackPage.contactKey,
                        controller: _contact,
                        hint: s.feedbackContactHint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnchorActionButton(
              key: FeedbackPage.submitKey,
              label: s.feedbackSubmit,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.expands = false,
    this.textAlignVertical = TextAlignVertical.center,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final int? maxLines;
  final bool expands;
  final TextAlignVertical textAlignVertical;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: TextField(
          controller: controller,
          maxLines: maxLines,
          expands: expands,
          textAlignVertical: textAlignVertical,
          onChanged: onChanged == null ? null : (_) => onChanged!(),
          style: AppTextStyles.bodyMediumRegular.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodyMediumRegular.copyWith(
              color: c.textDisabled,
            ),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    );
  }
}
