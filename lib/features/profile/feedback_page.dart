import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart' show ApiException;
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/feedback_api.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// 意见反馈：分类 + 内容必填 + 联系方式可选。
///
/// 有登录会话时提交到 `/app/feedback` 并刷新“最近反馈”，能直接看到后台
/// 的处理状态与回复；没有会话（设计稿/组件测试）时保持本地确认提示。
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key, this.api});

  final FeedbackApi? api;

  static const Key messageKey = Key('feedback_message');
  static const Key contactKey = Key('feedback_contact');
  static const Key errorKey = Key('feedback_error');
  static const Key submitKey = Key('feedback_submit');
  static const Key categoryBugKey = Key('feedback_category_bug');
  static const Key categoryIdeaKey = Key('feedback_category_idea');
  static const Key categoryOtherKey = Key('feedback_category_other');
  static const Key recentKey = Key('feedback_recent');

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final TextEditingController _message = TextEditingController();
  final TextEditingController _contact = TextEditingController();
  bool _showError = false;
  bool _sending = false;
  String _category = 'other';
  FeedbackApi? _api;
  bool _initialized = false;
  String? _appVersion;
  List<FeedbackData> _recent = const <FeedbackData>[];

  @override
  void dispose() {
    _message.dispose();
    _contact.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AuthRepository? auth = AuthScope.maybeOf(context);
    _api = widget.api ?? (auth == null ? null : DioFeedbackApi(auth));
    if (_api != null) {
      _loadRecent();
      _loadAppVersion();
    }
  }

  Future<void> _loadAppVersion() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (mounted) _appVersion = info.version;
    } catch (_) {
      // 插件缺失时不上报版本号，不影响反馈提交。
    }
  }

  Future<void> _loadRecent() async {
    final FeedbackApi? api = _api;
    if (api == null) return;
    try {
      final List<FeedbackData> items = await api.listMine();
      if (!mounted) return;
      setState(() => _recent = items);
    } on ApiException {
      // 历史列表拉取失败不影响提交，下次进入页面会重试。
    }
  }

  Future<void> _submit() async {
    final AppStrings s = AppStrings.of(context);
    if (_message.text.trim().isEmpty) {
      setState(() => _showError = true);
      return;
    }
    if (_sending) return;

    final FeedbackApi? api = _api;
    if (api == null) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _showError = false;
        _message.clear();
        _contact.clear();
      });
      _showSnack(s.feedbackSent);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _showError = false;
      _sending = true;
    });
    try {
      final FeedbackData created = await api.submit(
        category: _category,
        content: _message.text.trim(),
        contact: _contact.text.trim().isEmpty ? null : _contact.text.trim(),
        page: 'settings_feedback',
        appVersion: _appVersion,
        platform: Platform.operatingSystem,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _message.clear();
        _contact.clear();
        _recent = <FeedbackData>[created, ..._recent];
      });
      _showSnack(s.feedbackSent);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showSnack(error.detail ?? '网络连接失败，请稍后重试');
    }
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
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
                    Row(
                      children: <Widget>[
                        AnchorChoiceChip(
                          key: FeedbackPage.categoryBugKey,
                          label: s.feedbackCategoryBug,
                          selected: _category == 'bug',
                          onTap: () => setState(() => _category = 'bug'),
                        ),
                        const SizedBox(width: 8),
                        AnchorChoiceChip(
                          key: FeedbackPage.categoryIdeaKey,
                          label: s.feedbackCategoryIdea,
                          selected: _category == 'idea',
                          onTap: () => setState(() => _category = 'idea'),
                        ),
                        const SizedBox(width: 8),
                        AnchorChoiceChip(
                          key: FeedbackPage.categoryOtherKey,
                          label: s.feedbackCategoryOther,
                          selected: _category == 'other',
                          onTap: () => setState(() => _category = 'other'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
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
                    if (_recent.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 28),
                      Text(
                        s.feedbackRecent,
                        style: AppTextStyles.captionMedium.copyWith(
                          color: c.textTertiary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final FeedbackData item in _recent)
                        Padding(
                          key: item.id == _recent.first.id
                              ? FeedbackPage.recentKey
                              : null,
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RecentFeedbackCard(strings: s, item: item),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnchorActionButton(
              key: FeedbackPage.submitKey,
              label: _sending ? '${s.feedbackSubmit}…' : s.feedbackSubmit,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentFeedbackCard extends StatelessWidget {
  const _RecentFeedbackCard({required this.strings, required this.item});

  final AppStrings strings;
  final FeedbackData item;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final (Color fg, Color bg) = switch (item.status) {
      'in_progress' => (c.textBrand, c.bgPrimarySubtle),
      'resolved' => (c.textSuccess, c.bgSuccessSubtle),
      'closed' => (c.textTertiary, c.bgMuted),
      _ => (c.textWarning, c.bgWarningSubtle),
    };
    final DateTime created = item.createdAt;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  strings.feedbackCategoryLabel(item.category),
                  style: AppTextStyles.bodySmallMedium.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    strings.feedbackStatusLabel(item.status),
                    style: AppTextStyles.captionMedium.copyWith(color: fg),
                  ),
                ),
                const Spacer(),
                Text(
                  '${created.year}/${created.month}/${created.day}',
                  style: AppTextStyles.captionRegular.copyWith(
                    color: c.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textPrimary,
              ),
            ),
            if (item.adminNote != null &&
                item.adminNote!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      strings.feedbackReply,
                      style: AppTextStyles.captionMedium.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.adminNote!,
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
