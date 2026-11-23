import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/assistant_api.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/assistant/assistant_breakdown_page.dart';
import 'package:anchor_app/features/assistant/assistant_brain_dump_page.dart';
import 'package:anchor_app/features/assistant/assistant_chat_page.dart';
import 'package:anchor_app/features/assistant/assistant_data.dart';
import 'package:anchor_app/features/assistant/assistant_plan_flow_page.dart';
import 'package:anchor_app/features/assistant/assistant_rebalance_page.dart';
import 'package:anchor_app/features/assistant/widgets/assistant_bits.dart';
import 'package:anchor_app/features/capture/voice/asr_warmup.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/profile/manage_plan_page.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';

/// H01：Ask Anchor 首页（node 2015:3339）。
///
/// 四张动作卡分别进入 H02/H03（规划）、H04（拆解）、H05（Brain dump）、
/// H06（Rebalance）；最近对话与底部输入条进入 H07。任何子流程产生的
/// [AssistantOutcome] 都会原样冒泡给 Today，由它决定怎么写回任务列表。
class AssistantHomePage extends StatefulWidget {
  const AssistantHomePage({
    super.key,
    required this.strings,
    required this.day,
    this.inboxStore,
    this.assistantApi,
    this.recent,
  });

  final AppStrings strings;

  /// H03 规划的目标日期；Today 传当前日期。
  final DateTime day;

  /// H05 的「Add tasks to Inbox」要落到主页面持有的同一份 store。
  final InboxStore? inboxStore;

  /// 测试注入；真机上 H02 从 AuthScope 构造 Dio 实现。
  final AssistantApi? assistantApi;

  /// 测试注入；真机从 AppSettings 读取本地对话历史。
  final List<AssistantRecentEntry>? recent;

  static const Key planKey = Key('assistant_action_plan');
  static const Key breakdownKey = Key('assistant_action_breakdown');
  static const Key brainDumpKey = Key('assistant_action_brain_dump');
  static const Key rebalanceKey = Key('assistant_action_rebalance');
  static const Key seeAllKey = Key('assistant_see_all');
  static const Key quotaBuyKey = Key('assistant_quota_buy');

  static Future<AssistantOutcome?> show(
    BuildContext context, {
    required AppStrings strings,
    required DateTime day,
    InboxStore? inboxStore,
    AssistantApi? assistantApi,
    List<AssistantRecentEntry>? recent,
  }) => Navigator.of(context).push<AssistantOutcome>(
    MaterialPageRoute<AssistantOutcome>(
      builder: (BuildContext _) => AssistantHomePage(
        strings: strings,
        day: day,
        inboxStore: inboxStore,
        assistantApi: assistantApi,
        recent: recent,
      ),
    ),
  );

  @override
  State<AssistantHomePage> createState() => _AssistantHomePageState();
}

class _AssistantHomePageState extends State<AssistantHomePage>
    with WidgetsBindingObserver, AsrWarmup<AssistantHomePage> {
  bool _showAllRecents = false;
  bool _quotaRequested = false;
  AssistantApi? _api;
  AssistantQuotaData? _quota;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _api = widget.assistantApi ?? AuthScope.maybeOf(context)?.assistantApi;
    if (!_quotaRequested && _api != null) {
      _quotaRequested = true;
      _loadQuota();
    }
  }

  Future<void> _loadQuota() async {
    final AssistantApi? api = _api;
    if (api == null) return;
    try {
      final AssistantQuotaData quota = await api.fetchQuota();
      if (!mounted) return;
      setState(() => _quota = quota);
    } on ApiException {
      // 额度展示失败不影响主流程。
    }
  }

  Future<void> _openPlans() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ManagePlanPage()),
    );
    if (!mounted) return;
    await _loadQuota();
  }

  /// 点数不足时先引导购买，避免用户点进流程后只看到 402 报错。
  Future<bool> _ensureQuota(AppStrings s) async {
    final AssistantQuotaData? quota = _quota;
    if (quota == null || !quota.exhausted) return true;
    final bool? buy = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(s.assistantQuotaEmptyTitle),
        content: Text(s.assistantQuotaEmptyBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.assistantQuotaGoBuy),
          ),
        ],
      ),
    );
    if (buy == true) await _openPlans();
    return false;
  }

  Future<AssistantOutcome?> _run(AssistantActionType type) {
    final AppStrings s = widget.strings;
    return switch (type) {
      AssistantActionType.planDay => AssistantPlanFlowPage.show(
        context,
        strings: s,
        day: widget.day,
        api: widget.assistantApi,
      ),
      AssistantActionType.breakDown => AssistantBreakdownPage.show(
        context,
        strings: s,
        inboxStore: widget.inboxStore,
        api: widget.assistantApi,
      ),
      AssistantActionType.brainDump => AssistantBrainDumpPage.show(
        context,
        strings: s,
        inboxStore: widget.inboxStore,
        api: widget.assistantApi,
      ),
      AssistantActionType.rebalance => AssistantRebalancePage.show(
        context,
        strings: s,
        inboxStore: widget.inboxStore,
        api: widget.assistantApi,
      ),
    };
  }

  Future<void> _start(AssistantActionType type) async {
    if (!await _ensureQuota(widget.strings)) return;
    final AssistantOutcome? outcome = await _run(type);
    if (!mounted) return;
    await _loadQuota();
    if (!mounted || outcome == null) return;
    Navigator.of(context).pop(outcome);
  }

  Future<void> _openChat(String question, {bool rich = false}) async {
    if (!await _ensureQuota(widget.strings)) return;
    if (!mounted) return;
    AppSettingsScope.maybeOf(context)
        ?.recordAssistantRecent(question, rich: rich);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => AssistantChatPage(
          strings: widget.strings,
          question: question,
          rich: rich,
          inboxStore: widget.inboxStore,
          api: widget.assistantApi,
        ),
      ),
    );
    if (mounted) await _loadQuota();
  }

  void _openOverview() {
    _openChat(widget.strings.assistantText('overview_question'));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<AssistantRecentEntry> recents =
        widget.recent ??
        AppSettingsScope.maybeOf(context)?.assistantRecents ??
        const <AssistantRecentEntry>[];
    final List<AssistantRecentEntry> visibleRecents = _showAllRecents
        ? recents
        : recents.take(2).toList(growable: false);

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            AssistantTopBar(
              trailing: AnchorRoundIconButton(
                icon: Icons.schedule_rounded,
                label: s.focusToday,
                size: 40,
                iconSize: 20,
                onTap: _openOverview,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: <Widget>[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: DocketMark(size: 56, radius: 16),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.assistantHomeTitle,
                    style: AppTextStyles.headingH1.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.assistantHomeSubtitle,
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_quota != null) ...<Widget>[
                    _quotaBanner(_quota!, s, c),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _actionCard(AssistantActionType.planDay, s, c),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _actionCard(AssistantActionType.breakDown, s, c),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _actionCard(AssistantActionType.brainDump, s, c),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _actionCard(AssistantActionType.rebalance, s, c),
                      ),
                    ],
                  ),
                  if (recents.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 20,
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              s.assistantText('recent'),
                              style: AppTextStyles.headingH5.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                          if (recents.length > 2)
                            GestureDetector(
                              key: AssistantHomePage.seeAllKey,
                              onTap: () => setState(
                                () => _showAllRecents = !_showAllRecents,
                              ),
                              child: Text(
                                _showAllRecents
                                    ? s.assistantShowLess
                                    : s.assistantSeeAll,
                                style: AppTextStyles.bodyMediumMedium.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (final AssistantRecentEntry recent in visibleRecents)
                      _recentRow(recent, s, c),
                  ],
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              child: AssistantComposer(
                strings: s,
                hint: s.assistantAskHint,
                onSend: (String text) => _openChat(text),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quotaBanner(
    AssistantQuotaData quota,
    AppStrings s,
    AppSemanticColors c,
  ) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: c.borderSubtle),
    ),
    child: Row(
      children: <Widget>[
        Icon(
          quota.exhausted ? Icons.error_outline : Icons.bolt_outlined,
          size: 18,
          color: quota.exhausted ? c.textDanger : c.textPrimary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            s.assistantQuotaLine(
              quota.freePointsRemaining,
              quota.freeDailyPoints,
              quota.aiCredits,
            ),
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: quota.exhausted ? c.textDanger : c.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          key: AssistantHomePage.quotaBuyKey,
          onTap: _openPlans,
          behavior: HitTestBehavior.opaque,
          child: Text(
            quota.exhausted ? s.assistantQuotaGoBuy : s.assistantQuotaBuy,
            style: AppTextStyles.bodyMediumMedium.copyWith(
              color: c.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _actionCard(
    AssistantActionType type,
    AppStrings s,
    AppSemanticColors c,
  ) {
    final Key key = switch (type) {
      AssistantActionType.planDay => AssistantHomePage.planKey,
      AssistantActionType.breakDown => AssistantHomePage.breakdownKey,
      AssistantActionType.brainDump => AssistantHomePage.brainDumpKey,
      AssistantActionType.rebalance => AssistantHomePage.rebalanceKey,
    };
    return Semantics(
      button: true,
      label: assistantTitleOf(s, type),
      child: GestureDetector(
        key: key,
        onTap: () => _start(type),
        child: Container(
          height: 118,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.bgSurface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Icon(type.icon, size: 18, color: c.textPrimary),
              ),
              const Spacer(),
              Text(
                assistantTitleOf(s, type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                assistantSubtitleOf(s, type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recentRow(
    AssistantRecentEntry recent,
    AppStrings s,
    AppSemanticColors c,
  ) {
    return SizedBox(
      height: 40,
      child: Row(
        children: <Widget>[
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 20,
            color: c.textTertiary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () => _openChat(recent.question, rich: recent.rich),
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      recent.question,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    s.recentTimeLabel(recent.at),
                    style: AppTextStyles.bodyMediumRegular.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
