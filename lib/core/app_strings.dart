import 'package:flutter/material.dart';

import 'package:anchor_app/core/login_provider.dart';

/// 极简国际化：只支持英文（默认 / 兜底）与简体中文。
///
/// 直接读 Flutter 已经解析好的 [Localizations.maybeLocaleOf]，不引入 ARB、
/// intl 代码生成或额外依赖 —— 文案量很小，不值得为它们增加一套构建链。
/// MaterialApp 的 supportedLocales 决定系统语言落到 en / zh；
/// 测试里可用 MaterialApp(locale:) 直接指定。
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.maybeLocaleOf(context) ?? const Locale('en'));

  bool get _zh => locale.languageCode == 'zh';

  /// Welcome 词堆栈的 5 个状态。中文统一 2 字，保持窗口排布与设计稿一致。
  List<String> get words => _zh
      ? const <String>['记录', '规划', '专注', '复盘', '放松']
      : const <String>['Capture', 'Plan', 'Focus', 'Review', 'Unwind'];

  /// 黄色高亮块宽度，与 [words] 一一对应。
  /// 英文前 3 项来自设计稿 A02/A03/A04，其余按同字宽外推；中文 2 字统一 120。
  List<double> get markWidths => _zh
      ? const <double>[120, 120, 120, 120, 120]
      : const <double>[191, 110, 143, 170, 185];

  /// 下半部分标题，与 [words] 一一对应。
  /// 前 3 组逐字取自设计稿 A02/A03/A04；设计稿只画了 3 张，
  /// Review / Unwind 两组按相同句式补齐，产品名统一为「Anchor 待办」。
  List<String> get headlines => _zh
      ? const <String>[
          '随手记下一切。',
          '安排刚刚好的一天。',
          '专注，然后完成。',
          '复盘，然后改进。',
          '放松，然后重置。',
        ]
      : const <String>[
          'Capture anything.',
          'Plan a day that fits.',
          'Focus, then finish.',
          'Review, then learn.',
          'Unwind, then reset.',
        ];

  /// 下半部分副标题，与 [headlines] 一一对应（前 3 组来自设计稿）。
  List<String> get subtitles => _zh
      ? const <String>[
          '打字或说出来，Anchor 待办会自动识别日期、时间和项目。',
          '把最重要的三件事和会议，排进你真正拥有的时间里。',
          '深度工作、每日习惯，还有让你坚持下去的连续记录。',
          '看看完成了什么、遗漏了什么，以及值得再试一次的事。',
          '带着清醒的头脑收尾，明天要做的第一步也已就绪。',
        ]
      : const <String>[
          'Type or say it. Anchor 待办 picks out the date, time and project for you.',
          'Your top 3 and your meetings, laid out around the time you really have',
          'Deep work sessions, daily habits and a streak that keeps you going.',
          'See what got done, what slipped, and what deserves another shot.',
          'Close the day with a clear head, with tomorrow already mapped out.',
        ];

  String get continueWithEmail =>
      _zh ? '通过邮箱继续' : 'Continue with email';

  /// 第三方登录按钮文案。两个按钮左右各 175 宽，英文用短品牌名才放得下。
  String loginLabel(LoginProvider provider) => switch (provider) {
        LoginProvider.apple => _zh ? 'Apple 登录' : 'Apple',
        LoginProvider.wechat => _zh ? '微信登录' : 'WeChat',
        LoginProvider.xiaomi => _zh ? '小米登录' : 'Xiaomi',
        LoginProvider.alipay => _zh ? '支付宝登录' : 'Alipay',
      };

  String get brandLabel =>
      _zh ? 'Anchor 待办 品牌标志' : 'Anchor 待办 logo';

  String get loginPlaceholder => _zh ? '登录页占位' : 'Login page placeholder';

  // ── 主页面底部导航（B01 / D01 / E01 / G01 四个 Tab） ──────────────────────
  // 同一份标题同时用于胶囊文字、占位页标题和 Capture 抽屉，避免多处各写一份。

  /// 四个 Tab 的标题，顺序与 home_destinations.dart 的配置一一对应。
  List<String> get navTitles => _zh
      ? const <String>['今天', '收件箱', '日历', '习惯']
      : const <String>['Today', 'Inbox', 'Calendar', 'Habits'];

  String get todayTitle => navTitles[0];
  String get inboxTitle => navTitles[1];
  String get habitsTitle => navTitles[3];

  /// Capture（+）按钮的无障碍文案，也是占位抽屉的标题。
  String get captureTitle => _zh ? '记录' : 'Capture';

  /// 四个页面在真实设计实现前的统一占位文案。
  String placeholder(String title) =>
      _zh ? '$title页面占位' : '$title page placeholder';

  // ── A05 / A07：邮箱认证（同一个页面，Email ↔ Verify 靠事件切换） ────────────
  // 产品逻辑：邮箱不存在会自动注册，所以 A05 Sign up 同时也是登录页，
  // 不额外做 A06 Log in / 密码流程。

  String get flowCreateAccount => _zh ? '创建\n账号' : 'Create your\naccount';

  String get flowSetupDay => _zh ? '设置\n你的一天' : 'Set up\nyour day';

  String get closeLabel => _zh ? '关闭' : 'Close';

  String get skip => _zh ? '跳过' : 'Skip';

  String get continueLabel => _zh ? '继续' : 'Continue';

  /// 进度文案，例：Step 1 of 2 / 第 1 步，共 2 步。
  String step(int current, int total) => _zh
      ? '第 $current 步，共 $total 步'
      : 'Step $current of $total';

  /// A05 / A07 的两段 ribbon；A08–A11 的四段 ribbon 见 [setupTabs]。
  List<String> get authTabs =>
      _zh ? const <String>['邮箱', '验证'] : const <String>['Email', 'Verify'];

  /// A08–A11 的四个 Tab（与用户给的截图一致）。
  List<String> get setupTabs => _zh
      ? const <String>['专注', '时段', '日历', '提醒']
      : const <String>['Focus', 'Hours', 'Calendar', 'Reminders'];

  String get emailTitle => _zh ? '你的邮箱' : 'Your email';

  String get emailDescription => _zh
      ? '我们会给你发送 6 位验证码，不用记密码。'
      : 'We will send you a 6-digit code. No password to remember.';

  String get emailHint => 'name@example.com';

  String get emailRequired =>
      _zh ? '请输入邮箱地址' : 'Enter your email address';

  String get emailInvalid =>
      _zh ? '请输入有效的邮箱地址' : 'Enter a valid email address';

  String get emailSubmitLabel => _zh ? '提交邮箱' : 'Submit email';

  String get verifyTitle => _zh ? '验证码' : 'Verify code';

  String get verifyDescription => _zh
      ? '输入我们刚发给你的 6 位验证码。'
      : 'Enter the 6-digit code we just sent you.';

  String get resendIn => _zh ? '重新发送' : 'Resend in';

  String get verifyInvalid =>
      _zh ? '验证码不正确，请重试' : 'Incorrect code. Try again.';

  String get codeInputLabel => _zh ? '6 位验证码' : '6-digit code';

  // ── A08 Focus ──────────────────────────────────────────────────────────────

  String get focusTitle => _zh ? '专注领域' : 'Focus areas';

  String get focusDescription => _zh
      ? '选几个，我们会为每一个建立一个项目。'
      : 'Pick a few. We will set up a project for each.';

  List<String> get focusAreas => _zh
      ? const <String>['工作', '副业', '家庭', '健康', '学习', '家人', '财务', '创意']
      : const <String>[
          'Work', 'Side project', 'Home', 'Health',
          'Study', 'Family', 'Money', 'Creative',
        ];

  // ── A09 Hours ──────────────────────────────────────────────────────────────

  String get hoursTitle => _zh ? '工作时段' : 'Work hours';

  String get hoursDescription => _zh
      ? '困难任务会排到你最清醒的时段。'
      : 'Hard tasks go to your sharpest hours.';

  String get startLabel => _zh ? '开始' : 'Start';
  String get endLabel => _zh ? '结束' : 'End';
  String get focusBestLabel => _zh ? '我效率最高的时段' : 'I focus best in the';

  String get done => _zh ? '完成' : 'Done';

  /// 时间用 24 小时制还是 12 小时制。中文用 24 小时制，英文用 12 小时制 + AM/PM，
  /// [time] 的显示与时间抽屉的滚轮列数都以此为准，保证两处一致。
  bool get uses24Hour => _zh;

  /// 12 小时制的上午 / 下午标签，与 [uses24Hour] 配套。
  List<String> get dayPeriods =>
      _zh ? const <String>['上午', '下午'] : const <String>['AM', 'PM'];

  /// 时间显示：英文 9:00 AM / 6:30 PM，中文 09:00 / 18:30（24 小时制）。
  /// 设计稿卡片里是英文 12 小时制，中文沿用本地习惯，不硬套 AM/PM。
  String time(TimeOfDay value) {
    final String mm = value.minute.toString().padLeft(2, '0');
    if (_zh) return '${value.hour.toString().padLeft(2, '0')}:$mm';
    final int h12 = value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod;
    return '$h12:$mm ${value.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  List<String> get energyPeriods => _zh
      ? const <String>['上午', '下午', '晚上']
      : const <String>['Morning', 'Afternoon', 'Evening'];

  /// 设计稿里三个时间区间是数字，中英文保持一致。
  List<String> get energyRanges => const <String>[
        '8 AM - 12 PM',
        '12 - 5 PM',
        '5 - 10 PM',
      ];

  // ── A10 Calendar ───────────────────────────────────────────────────────────

  /// 与底部导航的第三个 Tab 共用同一份文案。
  String get calendarTitle => navTitles[2];

  String get calendarDescription => _zh
      ? 'Anchor 待办 会围绕你的会议安排计划。只读，不会修改日程。'
      : 'Anchor 待办 plans around your meetings. Read-only, it never edits events.';

  List<String> get calendarNames => const <String>[
        'Google Calendar',
        'Outlook',
        'iCloud Calendar',
      ];

  List<String> get calendarSubtitles => _zh
      ? const <String>['riley.carter@gmail.com', '工作或个人', 'iPhone 上的日历']
      : const <String>[
          'riley.carter@gmail.com',
          'Work or personal',
          'Calendars on your iPhone',
        ];

  String get connected => _zh ? '已连接' : 'Connected';
  String get connect => _zh ? '连接' : 'Connect';

  // ── A11 Reminders ──────────────────────────────────────────────────────────

  String get remindersTitle => _zh ? '提醒' : 'Reminders';

  String get remindersDescription => _zh
      ? '早间简报，以及每个任务开始前的轻提醒。'
      : 'A morning brief, then a nudge right before each task.';

  String get turnOnNotifications =>
      _zh ? '开启通知' : 'Turn on notifications';

  String get maybeLater => _zh ? '以后再说' : 'Maybe later';

  /// 预览卡：标题 / 时间 / 正文，三组。
  List<List<String>> get reminderPreviews => _zh
      ? const <List<String>>[
          <String>['早间简报', '7:45 AM', '9 个任务、2 个会议、3 小时 20 分空档。先从 Q4 简报开始。'],
          <String>['起草 Q4 发布简报', '12:50 PM', '10 分钟后开始，专注模式已就绪。'],
          <String>['晚间回顾', '6:30 PM', '今天完成 7 项。用 2 分钟收个尾？'],
        ]
      : const <List<String>>[
          <String>[
            'Morning brief',
            '7:45 AM',
            '9 tasks, 2 meetings, 3h 20m free. Start with the Q4 brief.',
          ],
          <String>[
            'Draft Q4 launch brief',
            '12:50 PM',
            'Starts in 10 minutes. Focus mode is ready.',
          ],
          <String>[
            'Evening review',
            '6:30 PM',
            '7 done today. Close the day in 2 minutes?',
          ],
        ];
}
