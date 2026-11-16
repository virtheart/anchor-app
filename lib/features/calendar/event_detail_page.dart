import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/calendar/calendar_data.dart';
import 'package:anchor_app/features/calendar/widgets/calendar_metrics.dart';
import 'package:anchor_app/widgets/anchor_controls.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';

/// E04 Event detail：一个日程的完整信息 + 会前动作。
///
/// 流程：
///   左上返回；右上铅笔 → 编辑弹层（标题 / 时长）；`…` → 删除二次确认
///   来源胶囊：说明这条日程来自哪个日历（本轮只有示例数据）
///   视频会议卡：点复制按钮把链接写进剪贴板
///   参与者：只读回执（组织者 / 参加 / 待定）
///   会前任务：点一下勾选，写回 store（E03 议程与日视图会同步）
///   底栏主按钮：有会议链接 → 加入会议；没有 → 编辑时间。右侧铃铛切提醒
class EventDetailPage extends StatelessWidget {
  const EventDetailPage({
    super.key,
    required this.store,
    required this.entryId,
  });

  final CalendarStore store;
  final String entryId;

  Future<void> _copyLink(BuildContext context, AppStrings s, String url) async {
    await Clipboard.setData(ClipboardData(text: 'https://$url'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.calendarLinkCopied)));
  }

  Future<void> _delete(BuildContext context, AppStrings s) async {
    final bool ok = await AnchorDialog.show(
      context,
      title: s.calendarDeleteEventTitle,
      description: s.calendarDeleteEventBody,
      primaryLabel: s.calendarDeleteEvent,
      secondaryLabel: s.cancelLabel,
      icon: Icons.delete_outline,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    store.deleteEntry(entryId);
    // 先取 messenger 再 pop：pop 之后详情页的 Scaffold 就没了，
    // 提示要落在下面那层日历页的 Scaffold 上。
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(s.calendarEventDeleted)),
    );
  }

  Future<void> _edit(BuildContext context, AppStrings s, CalendarEntry entry) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.4),
        builder: (_) => _EventEditSheet(
          store: store,
          entry: entry,
          strings: s,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;

    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, Widget? _) {
        final CalendarEntry? entry = store.byId(entryId);
        // 被删掉之后这一帧可能还在树上，直接给空白，避免空指针。
        if (entry == null) return Scaffold(backgroundColor: c.bgCanvas);

        final int yes = entry.guests
            .where((CalendarGuest g) => g.rsvp != CalendarRsvp.maybe)
            .length;
        final int maybe = entry.guests.length - yes;

        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(20, systemTop + 8, 20, 0),
                child: SizedBox(
                  height: 40,
                  child: Row(
                    children: <Widget>[
                      AnchorRoundIconButton(
                        icon: Icons.arrow_back,
                        label: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      AnchorRoundIconButton(
                        key: const Key('event_edit'),
                        icon: Icons.edit_outlined,
                        label: s.calendarEditEvent,
                        onTap: () => _edit(context, s, entry),
                      ),
                      const SizedBox(width: 8),
                      AnchorRoundIconButton(
                        key: const Key('event_more'),
                        icon: Icons.more_horiz,
                        label: s.calendarDeleteEvent,
                        onTap: () => _delete(context, s),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _SourcePill(entry: entry, strings: s, colors: c),
                      const SizedBox(height: 16),
                      _TitleBlock(entry: entry, strings: s, colors: c),
                      if (entry.meetUrl != null) ...<Widget>[
                        const SizedBox(height: 16),
                        _VideoCallCard(
                          url: entry.meetUrl!,
                          strings: s,
                          colors: c,
                          onCopy: () => _copyLink(context, s, entry.meetUrl!),
                        ),
                      ],
                      if (entry.guests.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        _GuestsCard(
                          guests: entry.guests,
                          yes: yes,
                          maybe: maybe,
                          strings: s,
                          colors: c,
                        ),
                      ],
                      if (entry.prep.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        _PrepCard(
                          entry: entry,
                          strings: s,
                          colors: c,
                          onToggle: (String key) =>
                              store.togglePrep(entry.id, key),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, systemBottom + 16),
                child: _ActionBar(
                  entry: entry,
                  strings: s,
                  colors: c,
                  onPrimary: () {
                    if (entry.meetUrl != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.calendarJoining)),
                      );
                    } else {
                      _edit(context, s, entry);
                    }
                  },
                  onReminder: () {
                    store.toggleReminder(entry.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          entry.reminder
                              ? s.calendarReminderOff
                              : s.calendarReminderOn,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 来源胶囊：`Google Calendar · Work`。
class _SourcePill extends StatelessWidget {
  const _SourcePill({
    required this.entry,
    required this.strings,
    required this.colors,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    if (entry.sourceKey == null) return const SizedBox.shrink();
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _GoogleTile(colors: colors),
          const SizedBox(width: 6),
          Text(
            strings.calendarSource(entry.sourceKey!),
            style: AppTextStyles.labelSmallSemiBold.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Google 日历的四色小方块（设计稿 16×16 的品牌图标，这里用圆形色块近似）。
class _GoogleTile extends StatelessWidget {
  const _GoogleTile({required this.colors});

  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 16,
      height: 16,
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF4280EF),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(3),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFFE54335),
                borderRadius: BorderRadius.only(topRight: Radius.circular(3)),
              ),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFFF6B704),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(3),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF34A353),
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 标题块：左侧 5 宽的色条 + 24/600 标题 + 日期时间行。
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({
    required this.entry,
    required this.strings,
    required this.colors,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 5,
          height: 56,
          decoration: BoxDecoration(
            color: entry.tone.colorOf(colors),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                strings.calendarEntryTitle(entry.titleKey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingH2.copyWith(
                  color: colors.textPrimary,
                  decoration: entry.done ? TextDecoration.lineThrough : null,
                  decorationColor: colors.textTertiary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${strings.calendarDateShort(entry.start)} · '
                '${strings.calendarTimeRange(entry.start, entry.minutes)}',
                style: AppTextStyles.bodyLargeRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 视频会议卡：平台图标 + 会议号 + 复制按钮。
class _VideoCallCard extends StatelessWidget {
  const _VideoCallCard({
    required this.url,
    required this.strings,
    required this.colors,
    required this.onCopy,
  });

  final String url;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.borderSubtle),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFF0B5CFF),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.videocam_rounded,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.calendarVideoCall,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmallMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            key: const Key('event_copy_link'),
            onTap: onCopy,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.borderDefault),
              ),
              child: Icon(
                Icons.copy_rounded,
                size: 16,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 参与者卡：头像 + 名字 + 回执。
class _GuestsCard extends StatelessWidget {
  const _GuestsCard({
    required this.guests,
    required this.yes,
    required this.maybe,
    required this.strings,
    required this.colors,
  });

  final List<CalendarGuest> guests;
  final int yes;
  final int maybe;
  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.calendarGuestCount(guests.length),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Text(
                strings.calendarGuestSummary(yes, maybe),
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final CalendarGuest guest in guests)
            SizedBox(
              height: 36,
              child: Row(
                children: <Widget>[
                  _Avatar(
                    name: strings.calendarGuestName(guest.nameKey),
                    colors: colors,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      strings.calendarGuestName(guest.nameKey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmallMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  // 已接受的人不写标签（设计稿只留对勾），所以空串就整块跳过。
                  if (strings.calendarRsvp(guest.rsvp.name).isNotEmpty)
                    Text(
                      strings.calendarRsvp(guest.rsvp.name),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    guest.rsvp == CalendarRsvp.maybe
                        ? Icons.help_outline
                        : Icons.check_circle_outline,
                    size: 18,
                    color: colors.textPrimary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 头像：示例数据没有照片，用名字首字母的圆形底代替。
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.colors});

  final String name;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final String initial = name.isEmpty ? '?' : name.characters.first;
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.bgSubtle,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial.toUpperCase(),
        style: AppTextStyles.labelSmallSemiBold.copyWith(
          color: colors.textSecondary,
        ),
      ),
    );
  }
}

/// 会前任务卡：勾选写回 store。
class _PrepCard extends StatelessWidget {
  const _PrepCard({
    required this.entry,
    required this.strings,
    required this.colors,
    required this.onToggle,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.link_rounded,
                size: 16,
                color: colors.textTertiary,
              ),
              const SizedBox(width: 6),
              Text(
                strings.calendarPrepTasks,
                style: AppTextStyles.labelMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final PrepTask task in entry.prep)
            GestureDetector(
              key: Key('event_prep_${task.key}'),
              onTap: () => onToggle(task.key),
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                height: 34,
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: task.done ? colors.bgPrimary : null,
                        shape: BoxShape.circle,
                        border: task.done
                            ? null
                            : Border.all(
                                color: colors.borderStrong,
                                width: 1.5,
                              ),
                      ),
                      child: task.done
                          ? Icon(
                              Icons.check,
                              size: 12,
                              color: colors.textOnPrimary,
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        strings.calendarPrepName(task.key),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmallMedium.copyWith(
                          color: task.done
                              ? colors.textTertiary
                              : colors.textPrimary,
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: colors.textTertiary,
                        ),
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

/// 底栏：主按钮 + 提醒铃铛（设计稿 370×72 的胶囊外壳）。
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.entry,
    required this.strings,
    required this.colors,
    required this.onPrimary,
    required this.onReminder,
  });

  final CalendarEntry entry;
  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onPrimary;
  final VoidCallback onReminder;

  @override
  Widget build(BuildContext context) {
    final bool join = entry.meetUrl != null;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: GestureDetector(
              key: const Key('event_primary'),
              onTap: onPrimary,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  color: colors.bgPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      join ? Icons.videocam_rounded : Icons.edit_outlined,
                      size: 20,
                      color: colors.textOnPrimary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        join ? strings.calendarJoinZoom : strings.calendarEditEvent,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: colors.textOnPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            key: const Key('event_reminder'),
            onTap: onReminder,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: entry.reminder ? colors.bgPrimary : colors.bgSurface,
                shape: BoxShape.circle,
                border: entry.reminder
                    ? null
                    : Border.all(color: colors.borderDefault),
              ),
              child: Icon(
                entry.reminder
                    ? Icons.notifications_active
                    : Icons.notifications_none,
                size: 20,
                color: entry.reminder
                    ? colors.textOnPrimary
                    : colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 编辑弹层：改标题与时长（改完写回 store，页面自动刷新）。
class _EventEditSheet extends StatefulWidget {
  const _EventEditSheet({
    required this.store,
    required this.entry,
    required this.strings,
  });

  final CalendarStore store;
  final CalendarEntry entry;
  final AppStrings strings;

  @override
  State<_EventEditSheet> createState() => _EventEditSheetState();
}

class _EventEditSheetState extends State<_EventEditSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.strings.calendarEntryTitle(widget.entry.titleKey),
  );
  late int _minutes = widget.entry.minutes;

  static const List<int> _durations = <int>[15, 30, 45, 60, 90];

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final String text = _title.text.trim();
    if (text.isEmpty) return;
    widget.store.updateEntry(
      widget.entry.id,
      // 标题是用户输入的自由文本，直接当 key 用：`calendarEntryTitle`
      // 不认识就原样返回，正好等于用户写的内容。
      titleKey: text,
      minutes: _minutes,
    );
    // 同 `_delete`：弹层收起后自己的 Scaffold 上下文就失效了，先取 messenger。
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(widget.strings.calendarEventSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppCalendarSheet.radius),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(height: 16),
            Text(
              s.calendarEditEvent,
              style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('event_title_input'),
              controller: _title,
              style: AppTextStyles.bodyLargeMedium.copyWith(
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                labelText: s.calendarEventTitleLabel,
                labelStyle: AppTextStyles.bodySmallMedium.copyWith(
                  color: c.textSecondary,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide(color: c.borderDefault),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide(color: c.textPrimary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.calendarEventDuration,
              style: AppTextStyles.bodySmallMedium.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final int m in _durations)
                  AnchorChip(
                    label: s.calendarDuration(m),
                    selected: m == _minutes,
                    onTap: () => setState(() => _minutes = m),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            GestureDetector(
              key: const Key('event_save'),
              onTap: _save,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  s.saveLabel,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textOnPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
