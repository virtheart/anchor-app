import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

enum LegalDocument { privacy, terms }

/// 隐私政策 / 用户协议。
///
/// 正文不再随包内置，而是直接加载官网同一份页面：小米开放平台填写的隐私
/// 政策链接、首启弹窗里的链接、以及这里的「我的 - 隐私政策」指向同一个
/// URL，从根上避免三处文案不一致。
class LegalPage extends StatefulWidget {
  const LegalPage.privacy({super.key}) : document = LegalDocument.privacy;

  const LegalPage.terms({super.key}) : document = LegalDocument.terms;

  final LegalDocument document;

  static const String site = 'https://hostbox.virtheart.com';

  static String urlFor(LegalDocument document) =>
      '$site${document == LegalDocument.privacy ? '/privacy/embed' : '/terms/embed'}';

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;

  /// 当前环境是否真的能创建内嵌 WebView；测试环境没有平台实现时为 false。
  bool _inlineAvailable = true;

  /// 桌面端没有可用的内嵌 WebView，退回系统浏览器打开同一个地址。
  static bool get _supportsInlineWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (_supportsInlineWebView) {
      _load();
    }
  }

  void _load() {
    _loading = true;
    _failed = false;
    try {
      final AppSemanticColors c = AppSemanticColors.light;
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.disabled)
        ..setBackgroundColor(c.bgCanvas)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
            },
            onWebResourceError: (WebResourceError error) {
              if (!mounted || error.isForMainFrame == false) return;
              setState(() {
                _loading = false;
                _failed = true;
              });
            },
          ),
        )
        ..loadRequest(Uri.parse(LegalPage.urlFor(widget.document)));
      _inlineAvailable = true;
    } catch (_) {
      // 没有可用的 WebView 实现（如无网络组的测试环境）时退回浏览器入口。
      _inlineAvailable = false;
    }
  }

  void _retry() {
    setState(_load);
  }

  Future<void> _openInBrowser() async {
    await launchUrl(
      Uri.parse(LegalPage.urlFor(widget.document)),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final String title = widget.document == LegalDocument.privacy
        ? s.privacyPolicyLabel
        : s.termsLabel;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            AnchorPageTopBar(
              title: title,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: _supportsInlineWebView && _inlineAvailable
                  ? _buildWebView(c)
                  : _buildBrowserFallback(c),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebView(AppSemanticColors c) {
    if (_failed) return _buildError(c);
    final WebViewController? controller = _controller;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: <Widget>[
        WebViewWidget(controller: controller),
        if (_loading)
          const LinearProgressIndicator(minHeight: 2),
      ],
    );
  }

  Widget _buildBrowserFallback(AppSemanticColors c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              LegalPage.urlFor(widget.document),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _openInBrowser,
              style: FilledButton.styleFrom(
                backgroundColor: c.bgPrimary,
                foregroundColor: c.textOnPrimary,
                shape: const StadiumBorder(),
              ),
              child: Text(
                '在浏览器中打开',
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(AppSemanticColors c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '页面加载失败，请检查网络后重试',
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _retry,
              style: FilledButton.styleFrom(
                backgroundColor: c.bgPrimary,
                foregroundColor: c.textOnPrimary,
                shape: const StadiumBorder(),
              ),
              child: Text(
                '重试',
                style: AppTextStyles.bodyMediumMedium.copyWith(
                  color: c.textOnPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
