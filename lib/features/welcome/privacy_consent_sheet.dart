import 'dart:io' show exit;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/legal_page.dart';

/// 首次进入登录页时的隐私政策同意：从底部弹出的 sheet。
///
/// 与国内主流 App 一致的交互——进入欢迎/登录页后升起隐私说明，
/// 用户点「同意并继续」才允许登录；点「暂不使用」直接退出应用。
class PrivacyConsentSheet extends StatelessWidget {
  const PrivacyConsentSheet({super.key});

  void _openPolicy(BuildContext context, LegalDocument document) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => document == LegalDocument.privacy
            ? const LegalPage.privacy()
            : const LegalPage.terms(),
      ),
    );
  }

  /// 暂不使用：安卓按商店要求直接退出；桌面端同样退出进程。
  /// iOS 不允许应用自杀，保留 sheet 等待用户重新选择。
  void _decline() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        exit(0);
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final bool zh =
        (Localizations.maybeLocaleOf(context)?.languageCode ?? 'en') == 'zh';
    final TextStyle body = AppTextStyles.bodyMediumRegular.copyWith(
      color: c.textSecondary,
      height: 1.7,
    );
    final TextStyle strong = body.copyWith(
      color: c.textPrimary,
      fontWeight: FontWeight.w600,
    );
    final TapGestureRecognizer termsTap = TapGestureRecognizer()
      ..onTap = () => _openPolicy(context, LegalDocument.terms);
    final TapGestureRecognizer privacyTap = TapGestureRecognizer()
      ..onTap = () => _openPolicy(context, LegalDocument.privacy);

    final String intro = zh
        ? '欢迎你信任并使用 HostBox！我们依据相关法律法规制定了《用户协议》和《隐私政策》，帮助你了解我们收集、使用、存储和共享个人信息的情况，请你在点击之前仔细阅读并充分理解相关条款。'
        : 'Welcome to HostBox! To comply with applicable laws, we have prepared the Terms of Service and the Privacy Policy so you can understand how we collect, use, store and share personal information. Please read them carefully before continuing.';

    final List<String> points = zh
        ? const <String>[
            '你在使用产品（创建提醒与任务、习惯打卡、多端同步、会员购买）时，将会提供与具体功能相关的个人信息（可能涉及账号信息、设备信息、操作日志等）；',
            '你可以在个人中心页面访问你的个人信息并管理你的授权；',
            '我们会采用业界领先的安全技术保护好你的个人信息。未经你的授权同意，我们不会将上述信息共享给第三方。',
          ]
        : const <String>[
            'When using features such as reminders, tasks, habit check-ins, multi-device sync and purchases, you provide information related to those features (account, device and operation logs);',
            'You can access your personal information and manage your authorizations in your profile;',
            'We protect your information with industry-standard security technology and will not share it with third parties without your consent.',
          ];

    return PopScope(
      // 未同意前不允许返回键关掉说明。
      canPop: false,
      child: Container(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 20),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          zh ? '欢迎使用 HostBox' : 'Welcome to HostBox',
                          style: AppTextStyles.headingH3.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text.rich(
                          TextSpan(
                            style: body,
                            children: _linkify(
                              intro,
                              zh ? '《用户协议》' : 'Terms of Service',
                              zh ? '《隐私政策》' : 'Privacy Policy',
                              termsTap,
                              privacyTap,
                              c.textBrand,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text.rich(
                          TextSpan(
                            style: body,
                            children: <InlineSpan>[
                              TextSpan(
                                text: zh
                                    ? '【请你留意】我们将通过《隐私政策》向你说明：'
                                    : 'Please note that the Privacy Policy explains:',
                                style: strong,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (int i = 0; i < points.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '${i + 1}.${points[i]}',
                              style: body,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: _decline,
                            style: FilledButton.styleFrom(
                              backgroundColor: c.bgSubtle,
                              foregroundColor: c.textPrimary,
                              shape: const StadiumBorder(),
                              elevation: 0,
                            ),
                            child: Text(
                              zh ? '暂不使用' : 'Not now',
                              maxLines: 1,
                              style: AppTextStyles.bodyMediumMedium.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: c.bgPrimary,
                              foregroundColor: c.textOnPrimary,
                              shape: const StadiumBorder(),
                              elevation: 0,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                zh ? '同意并继续' : 'Agree and continue',
                                maxLines: 1,
                                style: AppTextStyles.bodyMediumMedium.copyWith(
                                  color: c.textOnPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 把欢迎语里的两份文档名渲染成可点击的蓝色链接。
  static List<InlineSpan> _linkify(
    String text,
    String termsLabel,
    String privacyLabel,
    TapGestureRecognizer termsTap,
    TapGestureRecognizer privacyTap,
    Color linkColor,
  ) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp pattern = RegExp(
      '${RegExp.escape(termsLabel)}|${RegExp.escape(privacyLabel)}',
    );
    int start = 0;
    for (final RegExpMatch match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      final String word = match.group(0)!;
      spans.add(
        TextSpan(
          text: word,
          style: TextStyle(
            color: linkColor,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: linkColor,
          ),
          recognizer: word == termsLabel ? termsTap : privacyTap,
        ),
      );
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }
    return spans;
  }
}
