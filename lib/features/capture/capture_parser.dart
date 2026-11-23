import 'package:flutter/material.dart';

/// C01 Smart Capture 的自然语言解析。
///
/// 只做「识别 + 抹掉」这一件事：把 `明天下午4点给妈妈打电话 !1 #工作室` 拆成
/// 标题 + 四个字段，并记录每段被识别文字在原串里的位置 —— 输入框据此画黄色
/// 高亮、chip 行据此展示、点 chip 又能把那段文字从输入里删掉。
///
/// 刻意不做的事：不猜时长、不解析 `nov 12` 这类月日、不做时区换算。设计稿
/// 的提示只承诺 `tmrw / !1 / #project` 三类写法，多识别反而更容易误判。
enum CaptureField { date, time, priority, project }

/// 一段被识别出来的原文。
class CaptureToken {
  const CaptureToken({
    required this.start,
    required this.end,
    required this.field,
  });

  final int start;
  final int end;
  final CaptureField field;
}

/// 解析结果。[raw] 是原文，[title] 是抹掉识别片段后的标题。
class CaptureDraft {
  const CaptureDraft({
    this.raw = '',
    this.title = '',
    this.tokens = const <CaptureToken>[],
    this.date,
    this.time,
    this.endDate,
    this.dailyReminderTime,
    this.priority,
    this.project,
  });

  final String raw;
  final String title;
  final List<CaptureToken> tokens;
  final DateTime? date;
  final TimeOfDay? time;
  final DateTime? endDate;
  final TimeOfDay? dailyReminderTime;

  /// 1–4。设计稿 C06 里 P4 就是 `None`，所以 4 等于「没有优先级」。
  final int? priority;

  /// `#Studio` 去掉井号后的名字。
  final String? project;

  /// 右上角 `3 details found` 的数字。
  ///
  /// 日期和时间算**一项**：设计稿里 `tmrw 4pm` 是一个 token、一条 chip，
  /// 拆成两项会让计数比稿上多一个。
  int get detailCount =>
      (date != null || time != null ? 1 : 0) +
      (priority != null ? 1 : 0) +
      (project != null ? 1 : 0);

  bool get isEmpty => title.isEmpty && detailCount == 0;

  /// C03 手动安排后回写日期 / 时间；[replaceDate] / [replaceTime] 允许清空。
  CaptureDraft copyWith({
    DateTime? date,
    bool replaceDate = false,
    TimeOfDay? time,
    bool replaceTime = false,
    DateTime? endDate,
    bool replaceEndDate = false,
    TimeOfDay? dailyReminderTime,
    bool clearSpan = false,
  }) => CaptureDraft(
    raw: raw,
    title: title,
    tokens: tokens,
    date: replaceDate ? date : (date ?? this.date),
    time: replaceTime ? time : (time ?? this.time),
    endDate: clearSpan
        ? null
        : (replaceEndDate ? endDate : (endDate ?? this.endDate)),
    dailyReminderTime: clearSpan
        ? null
        : (dailyReminderTime ?? this.dailyReminderTime),
    priority: priority,
    project: project,
  );
}

abstract final class CaptureParser {
  /// `#Studio` / `#工作室`。允许中文，所以不用 `\w`（ASCII-only）。
  static final RegExp _project = RegExp(r'#([^\s#]+)');

  /// `!1` 或 `p2`；前后都不能挨着字母数字，避免把 `sp4`、`p10` 当成优先级。
  static final RegExp _priority = RegExp(
    r'(?<![\w])(?:!([1-4])|[pP]([1-4]))(?![\d])',
  );

  /// `4pm` / `4:30 pm`。
  static final RegExp _timeEn = RegExp(
    r'(?<![\d:])(\d{1,2})(?::(\d{2}))?\s*([ap])\.?m\.?(?!\w)',
    caseSensitive: false,
  );

  /// `16:00`。
  static final RegExp _time24 = RegExp(r'(?<![\d:])(\d{1,2}):(\d{2})(?![\d])');

  /// `下午4点` / `4点半` / `上午 9 点 30 分`。
  static final RegExp _timeZh = RegExp(
    r'(上午|早上|中午|下午|晚上|傍晚)?\s*(\d{1,2})\s*[点时](半|\d{1,2}\s*分?)?',
  );

  /// `tmrw` / `tomorrow` / `next week` / `fri` / `friday`。
  static final RegExp _dateEn = RegExp(
    r'(?<!\w)(today|tmrw|tomorrow|tonight|next week|this weekend|monday|tuesday|wednesday|thursday|friday|saturday|sunday|mon|tue|tues|wed|thu|thur|thurs|fri|sat|sun)(?!\w)',
    caseSensitive: false,
  );

  /// `明天` / `后天` / `下周三` / `周五`。长的写在前面，先匹配「下周一」再匹配「周一」。
  static final RegExp _dateZh = RegExp(
    r'(今天|明天|后天|大后天|今晚|明晚|下周[一二三四五六日天]?|这周末|周末|周[一二三四五六日天])',
  );

  /// 标题首尾残留的标点（`叫上 Maya，` 抹掉 `明天` 后还剩一个逗号）。
  static final RegExp _edgePunctuation = RegExp(
    r'^[\s,，.。;；:：、]+|[\s,，.。;；:：、]+$',
  );
  static final RegExp _spaces = RegExp(r'\s+');

  static const Map<String, int> _weekdayZh = <String, int>{
    '一': 1,
    '二': 2,
    '三': 3,
    '四': 4,
    '五': 5,
    '六': 6,
    '日': 7,
    '天': 7,
  };

  static const Map<String, int> _weekdayEn = <String, int>{
    'mon': 1,
    'monday': 1,
    'tue': 2,
    'tues': 2,
    'tuesday': 2,
    'wed': 3,
    'wednesday': 3,
    'thu': 4,
    'thur': 4,
    'thurs': 4,
    'thursday': 4,
    'fri': 5,
    'friday': 5,
    'sat': 6,
    'saturday': 6,
    'sun': 7,
    'sunday': 7,
  };

  /// [now] 可注入，测试里固定「今天」才能断言解析出来的日期。
  static CaptureDraft parse(String raw, {DateTime? now}) {
    final DateTime base = now ?? DateTime.now();
    final List<bool> taken = List<bool>.filled(raw.length, false);
    final List<CaptureToken> tokens = <CaptureToken>[];

    void take(int start, int end, CaptureField field) {
      for (int i = start; i < end; i++) {
        taken[i] = true;
      }
      tokens.add(CaptureToken(start: start, end: end, field: field));
    }

    bool free(int start, int end) {
      for (int i = start; i < end; i++) {
        if (taken[i]) return false;
      }
      return true;
    }

    // 1. 项目。先扫：`#` 后面的内容不该再被别的规则切碎。
    String? project;
    for (final RegExpMatch m in _project.allMatches(raw)) {
      final String name = m.group(1)!.replaceAll(_edgePunctuation, '');
      if (name.isEmpty) continue;
      final int end = m.start + 1 + name.length;
      if (!free(m.start, end)) continue;
      project ??= name;
      take(m.start, end, CaptureField.project);
    }

    // 2. 优先级。
    int? priority;
    for (final RegExpMatch m in _priority.allMatches(raw)) {
      if (!free(m.start, m.end)) continue;
      priority ??= int.parse(m.group(1) ?? m.group(2)!);
      take(m.start, m.end, CaptureField.priority);
    }

    // 3. 时间：12 小时制 → 24 小时制 → 中文时段。先长后短，避免 `4:30pm`
    //    被 `_time24` 抢先切成 `4:30` 而丢掉 pm。
    TimeOfDay? time;
    for (final RegExpMatch m in _timeEn.allMatches(raw)) {
      if (!free(m.start, m.end)) continue;
      final int hour = _to24(int.parse(m.group(1)!), m.group(3)!.toLowerCase());
      final int minute = int.parse(m.group(2) ?? '0');
      if (hour > 23 || minute > 59) continue;
      time ??= TimeOfDay(hour: hour, minute: minute);
      take(m.start, m.end, CaptureField.time);
    }
    for (final RegExpMatch m in _timeZh.allMatches(raw)) {
      if (!free(m.start, m.end)) continue;
      final int hour = _zhHour(int.parse(m.group(2)!), m.group(1));
      final String? tail = m.group(3)?.trim();
      final int minute = tail == null || tail.isEmpty
          ? 0
          : tail.startsWith('半')
          ? 30
          : int.parse(RegExp(r'\d+').firstMatch(tail)!.group(0)!);
      if (hour > 23 || minute > 59) continue;
      time ??= TimeOfDay(hour: hour, minute: minute);
      take(m.start, m.end, CaptureField.time);
    }
    for (final RegExpMatch m in _time24.allMatches(raw)) {
      if (!free(m.start, m.end)) continue;
      final int hour = int.parse(m.group(1)!);
      final int minute = int.parse(m.group(2)!);
      if (hour > 23 || minute > 59) continue;
      time ??= TimeOfDay(hour: hour, minute: minute);
      take(m.start, m.end, CaptureField.time);
    }

    // 4. 日期。
    DateTime? date;
    for (final RegExpMatch m in _dateEn.allMatches(raw)) {
      if (!free(m.start, m.end)) continue;
      date ??= _resolveDate(m.group(1)!.toLowerCase(), base);
      take(m.start, m.end, CaptureField.date);
    }
    for (final RegExpMatch m in _dateZh.allMatches(raw)) {
      if (!free(m.start, m.end)) continue;
      date ??= _resolveDate(m.group(1)!, base);
      take(m.start, m.end, CaptureField.date);
    }

    tokens.sort((CaptureToken a, CaptureToken b) => a.start.compareTo(b.start));

    final StringBuffer title = StringBuffer();
    int cursor = 0;
    for (final CaptureToken t in tokens) {
      title.write(raw.substring(cursor, t.start));
      cursor = t.end;
    }
    title.write(raw.substring(cursor));

    return CaptureDraft(
      raw: raw,
      title: title
          .toString()
          .replaceAll(_spaces, ' ')
          .replaceAll(_edgePunctuation, '')
          .trim(),
      tokens: tokens,
      date: date,
      time: time,
      priority: priority,
      project: project,
    );
  }

  static int _to24(int hour, String meridiem) {
    final int h = hour % 12;
    return meridiem == 'p' ? h + 12 : h;
  }

  /// 中文时段前缀换算：`下午4点` → 16，`晚上11点` → 23。
  static int _zhHour(int hour, String? period) {
    if (period == null) return hour;
    final bool pm = period == '下午' || period == '晚上' || period == '傍晚';
    if (!pm) return hour % 12;
    return hour == 12 ? 12 : hour % 12 + 12;
  }

  static DateTime? _resolveDate(String word, DateTime base) {
    switch (word) {
      case 'today':
      case 'tonight':
      case '今天':
      case '今晚':
        return _day(base, 0);
      case 'tmrw':
      case 'tomorrow':
      case '明天':
      case '明晚':
        return _day(base, 1);
      case '后天':
        return _day(base, 2);
      case '大后天':
        return _day(base, 3);
      case 'next week':
      case '下周':
        return _upcoming(base, DateTime.monday);
      case 'this weekend':
      case '这周末':
      case '周末':
        return _upcoming(base, DateTime.saturday);
    }

    if (word.startsWith('下周')) {
      return _upcoming(base, _weekdayZh[word.substring(2)]!);
    }
    if (word.startsWith('周')) {
      return _upcoming(base, _weekdayZh[word.substring(1)]!);
    }
    final int? weekday = _weekdayEn[word];
    return weekday == null ? null : _upcoming(base, weekday);
  }

  static DateTime _day(DateTime base, int offset) =>
      DateTime(base.year, base.month, base.day + offset);

  /// 下一个 [weekday]（今天就是周三、说「周三」时算下周，和日历 App 一致）。
  static DateTime _upcoming(DateTime base, int weekday) {
    final int delta = (weekday - base.weekday + 7) % 7;
    return _day(base, delta == 0 ? 7 : delta);
  }
}
