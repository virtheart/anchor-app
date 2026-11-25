import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/capture_parser.dart';
import 'package:anchor_app/features/capture/schedule_sheet.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/features/capture/voice/asr_warmup.dart';
import 'package:anchor_app/features/capture/voice_capture_sheet.dart';
import 'package:anchor_app/features/capture/widgets/capture_card.dart';
import 'package:anchor_app/features/capture/widgets/capture_input.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';

/// 记录卡提交回来的内容。
class CaptureResult {
  const CaptureResult({
    required this.draft,
    this.projectId,
    this.repeat = const RepeatSetting(),
    this.endDate,
    this.dailyReminderTime,
    this.durationMinutes = 60,
    this.reminder = ReminderOption.none,
    this.scheduleWasEdited = false,
  });

  final CaptureDraft draft;

  /// null = 收件箱。
  final String? projectId;

  final RepeatSetting repeat;

  final DateTime? endDate;
  final TimeOfDay? dailyReminderTime;
  final int durationMinutes;
  final ReminderOption reminder;
  final bool scheduleWasEdited;
}

/// C01 Smart Capture：浮在页面之上、贴着键盘的记录卡。
///
/// 设计稿里这张卡**不是**底部抽屉（没有 scrim、没有圆角顶盖），而是压在
/// 当前页面上方、底边正好贴着键盘顶边的一张小卡。所以这里用
/// `opaque: false` 的路由 + 透明 Scaffold，靠 `resizeToAvoidBottomInset`
/// 让卡片跟着键盘走 —— 打开时页面内容仍在背后可见。
class CapturePage extends StatefulWidget {
  const CapturePage({super.key, required this.projects, this.now});

  /// 目的地菜单里的项目（收件箱之外）。空列表时只剩收件箱。
  final List<InboxProject> projects;

  /// 测试注入「今天」，否则解析出来的日期跟着真实时间漂。
  final DateTime? now;

  static Future<CaptureResult?> show(
    BuildContext context, {
    required List<InboxProject> projects,
  }) => Navigator.of(context).push<CaptureResult>(
    PageRouteBuilder<CaptureResult>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) =>
          CapturePage(projects: projects),
      transitionsBuilder:
          (
            BuildContext _,
            Animation<double> animation,
            Animation<double> _,
            Widget child,
          ) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.06),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
          ),
    ),
  );

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage>
    with WidgetsBindingObserver, AsrWarmup<CapturePage> {
  final CaptureTextController _controller = CaptureTextController();
  final FocusNode _focus = FocusNode();

  CaptureDraft _draft = const CaptureDraft();
  String? _projectId;
  RepeatSetting _repeat = const RepeatSetting();
  int _durationMinutes = 60;
  ReminderOption _reminder = ReminderOption.none;
  bool _scheduleWasEdited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 高亮底色跟主题走：深色下是 #3A3418，不是固定的浅黄。
    _controller.highlight = AppSemanticColors.of(context).highlightMarkerSoft;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final CaptureDraft draft = CaptureParser.parse(value, now: widget.now);
    setState(() {
      _draft = draft;
      // tokens 只影响画法，不需要再通知一次 controller。
      _controller.tokens = draft.tokens;
    });
  }

  void _close() => Navigator.of(context).maybePop();

  void _send() {
    // 只有时间 / 优先级而没有标题时后端会拒绝（也存不出一条有意义的任务）。
    if (_draft.title.trim().isEmpty) return;
    Navigator.of(
      context,
    ).pop(
      CaptureResult(
        draft: _draft,
        projectId: _projectId,
        repeat: _repeat,
        endDate: _draft.endDate,
        dailyReminderTime: _draft.dailyReminderTime,
        durationMinutes: _durationMinutes,
        reminder: _reminder,
        scheduleWasEdited: _scheduleWasEdited,
      ),
    );
  }

  Future<void> _openVoice() async {
    final AppStrings s = AppStrings.of(context);
    final String? spoken = await VoiceCaptureSheet.show(context, strings: s);
    if (!mounted || spoken == null || spoken.isEmpty) {
      _focus.requestFocus();
      return;
    }
    _controller.text = spoken;
    _onChanged(spoken);
    _focus.requestFocus();
  }

  /// C03：手动挑日期 / 时间，结果并回当前 draft（不改进原文）。
  Future<void> _openSchedule() async {
    final ScheduleSelection? value = await ScheduleSheet.show(
      context,
      strings: AppStrings.of(context),
      now: widget.now,
      initial: ScheduleSelection(
        date: _draft.date,
        time: _draft.time,
        endDate: _draft.endDate,
        dailyReminderTime: _draft.dailyReminderTime,
        durationMinutes: _durationMinutes,
        reminder: _reminder,
        repeat: _repeat,
      ),
    );
    if (!mounted || value == null) return;
    setState(() {
      _draft = _draft.copyWith(
        date: value.date,
        replaceDate: true,
        time: value.time,
        replaceTime: true,
        endDate: value.endDate,
        replaceEndDate: true,
        dailyReminderTime: value.dailyReminderTime,
        clearSpan: value.endDate == null,
      );
      _repeat = value.repeat;
      _durationMinutes = value.durationMinutes;
      _reminder = value.reminder;
      _scheduleWasEdited = true;
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    // 设计稿里卡片底边与键盘顶边之间留了一段呼吸空间，收起键盘时再额外
    // 让出 Home Indicator。之前键盘弹起时 bottom 归零，卡片直接贴住键盘。
    final bool keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final double bottom = keyboard
        ? AppSpacing.s12
        : MediaQuery.viewPaddingOf(context).bottom + AppSpacing.s12;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.of(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: <Widget>[
            // 点卡片外面收起，和系统输入面板一致。
            Positioned.fill(
              child: GestureDetector(
                key: const Key('capture_scrim'),
                behavior: HitTestBehavior.opaque,
                onTap: _close,
              ),
            ),
            Positioned(
              left: AppSpacing.s16,
              right: AppSpacing.s16,
              bottom: bottom,
              child: CaptureCard(
                strings: s,
                draft: _draft,
                controller: _controller,
                focusNode: _focus,
                projects: widget.projects,
                projectId: _projectId,
                onChanged: _onChanged,
                onProject: (String? id) => setState(() => _projectId = id),
                onSend: _send,
                onVoice: _openVoice,
                onSchedule: _openSchedule,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
