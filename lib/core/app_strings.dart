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

  String get continueWithEmail => _zh ? '通过邮箱继续' : 'Continue with email';

  /// 第三方登录按钮文案。两个按钮左右各 175 宽，英文用短品牌名才放得下。
  String loginLabel(LoginProvider provider) => switch (provider) {
    LoginProvider.apple => _zh ? 'Apple 登录' : 'Apple',
    LoginProvider.wechat => _zh ? '微信登录' : 'WeChat',
    LoginProvider.xiaomi => _zh ? '小米登录' : 'Xiaomi',
    LoginProvider.alipay => _zh ? '支付宝登录' : 'Alipay',
  };

  String get brandLabel => _zh ? 'Anchor 待办 品牌标志' : 'Anchor 待办 logo';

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
  String step(int current, int total) =>
      _zh ? '第 $current 步，共 $total 步' : 'Step $current of $total';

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

  String get emailRequired => _zh ? '请输入邮箱地址' : 'Enter your email address';

  String get emailInvalid => _zh ? '请输入有效的邮箱地址' : 'Enter a valid email address';

  String get emailSubmitLabel => _zh ? '提交邮箱' : 'Submit email';

  String get verifyTitle => _zh ? '验证码' : 'Verify code';

  String get verifyDescription =>
      _zh ? '输入我们刚发给你的 6 位验证码。' : 'Enter the 6-digit code we just sent you.';

  String get resendIn => _zh ? '重新发送' : 'Resend in';

  String get verifyInvalid => _zh ? '验证码不正确，请重试' : 'Incorrect code. Try again.';

  String get codeInputLabel => _zh ? '6 位验证码' : '6-digit code';

  // ── A08 Focus ──────────────────────────────────────────────────────────────

  String get focusTitle => _zh ? '专注领域' : 'Focus areas';

  String get focusDescription => _zh
      ? '选几个，我们会为每一个建立一个项目。'
      : 'Pick a few. We will set up a project for each.';

  List<String> get focusAreas => _zh
      ? const <String>['工作', '副业', '家庭', '健康', '学习', '家人', '财务', '创意']
      : const <String>[
          'Work',
          'Side project',
          'Home',
          'Health',
          'Study',
          'Family',
          'Money',
          'Creative',
        ];

  // ── A09 Hours ──────────────────────────────────────────────────────────────

  String get hoursTitle => _zh ? '工作时段' : 'Work hours';

  String get hoursDescription =>
      _zh ? '困难任务会排到你最清醒的时段。' : 'Hard tasks go to your sharpest hours.';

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

  /// L02 工作时间这种「9 AM - 6 PM」的短格式：整点不带分钟。
  /// 中文仍用 24 小时制，和 [time] 保持一致。
  String timeShort(TimeOfDay value) {
    if (_zh) return time(value);
    final int h12 = value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod;
    final String mm = value.minute == 0
        ? ''
        : ':${value.minute.toString().padLeft(2, '0')}';
    return '$h12$mm ${value.period == DayPeriod.am ? 'AM' : 'PM'}';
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

  String get turnOnNotifications => _zh ? '开启通知' : 'Turn on notifications';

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

  // ── B · Today（B01 单视图 + B04 手势 + B06 首次运行空态） ──────────────────
  // 产品决策：只保留 B01 一种视图，不做 B02 List view。因此没有 Plan | List
  // 切换、没有 Morning / Afternoon 分组、没有 `Just show my list` 次要按钮；
  // 筛选 / 更多菜单（filter-lines、dots-horizontal）只画在 B02 上，不补到 B01。
  // B03 早间简报在删掉次要按钮后只剩一个主按钮，文案由设计稿的
  // `Plan my day` 改为中性的 `Start my day`（本轮只登记文案，页面后续实现）。

  String get todayDate => _zh ? '11 月 12 日，星期三' : 'Wednesday, Nov 12';
  String get todayGreeting => _zh ? '早上好，Riley' : 'Good morning, Riley';
  String get firstRunDate => _zh ? '11 月 10 日，星期一' : 'Monday, Nov 10';
  String get firstRunGreeting => _zh ? '欢迎，Riley' : 'Welcome, Riley';

  /// Ask 是 AI 入口的产品术语（同 `Top 3`），中文界面也保留英文，不做意译。
  String get askLabel => 'Ask';
  String get notificationsLabel => _zh ? '通知' : 'Notifications';
  String get addTaskLabel => _zh ? '添加任务' : 'Add task';

  String get yourDay => _zh ? '你的一天' : 'Your day';
  String get freeTimeValue => _zh ? '3 小时 20 分' : '3h 20m';
  String get freeTimeSuffix => _zh ? '空档' : 'free';
  List<String> get dayLegend => _zh
      ? const <String>['2 个会议', '1 小时 30 分专注', '3 项任务']
      : const <String>['2 meetings', '1h 30m focus', '3 tasks'];

  String get topThreeLabel => 'Top 3';
  String get topThreeHint => _zh ? '决定今天走向的三件事' : 'that move the day';
  String get editLabel => _zh ? '编辑' : 'Edit';
  String get laterToday => _zh ? '今天稍后' : 'Later today';

  /// Today 唯一的核心状态：已完成 / 总数。设计稿初始 3/9。
  String progressFraction(int done, int total) => '$done/$total';
  String get doneSuffix => _zh ? '完成' : 'done';

  /// Later today 右侧计数只算未完成项，设计稿初始 4 tasks。
  String taskCount(int n) => _zh ? '$n 项' : (n == 1 ? '1 task' : '$n tasks');

  String get firstTaskPlaceholder => _zh ? '你的第一个任务' : 'Your first task';
  String get todayTag => _zh ? '今天' : 'Today';
  String get monthly => _zh ? '每月' : 'Monthly';

  String get emptyTitle => _zh ? '从一张白纸开始' : 'A clear page to start';
  String get emptyDescription => _zh
      ? '把想到的事都记下来。Anchor 待办会挑出最重要的三件，排进你的日历空档。'
      : 'Add what is on your mind. Anchor picks the top 3 and fits them around your calendar.';
  List<String> get emptySuggestions => _zh
      ? const <String>['规划这一周', '买日用品', '给妈妈打电话']
      : const <String>['Plan the week', 'Buy groceries', 'Call mom'];

  // B04：手势从 List 视图平移到 B01 的任务卡上。
  String get swipeHint =>
      _zh ? '左滑改期，右滑完成' : 'Swipe left to reschedule, right to finish';
  String get actionTomorrow => _zh ? '明天' : 'Tomorrow';
  String get actionDelete => _zh ? '删除' : 'Delete';

  /// B03 早间简报的单按钮文案（去掉 `Just show my list` 后的决定）。
  String get morningBriefPrimary => _zh ? '开始我的一天' : 'Start my day';

  /// 任务标题：数据层只存 key，语言切换时由这里重新解析，State 不用重建。
  String taskTitle(String key) => switch (key) {
    'draft_q4' => _zh ? '起草 Q4 发布简报' : 'Draft Q4 launch brief',
    'review_homepage' => _zh ? '检查首页文案' : 'Review homepage copy',
    'book_dentist' => _zh ? '预约牙医检查' : 'Book dentist checkup',
    'send_invoice' => _zh ? '给 Northwind 发发票' : 'Send invoice to Northwind',
    'pay_electricity' => _zh ? '交电费' : 'Pay electricity bill',
    'renew_parking' => _zh ? '续办停车证' : 'Renew parking permit',
    'reply_maya' => _zh ? '回复 Maya 关于场地的事' : 'Reply to Maya about venue',
    'reply_jonah' => _zh ? '回复 Jonah 关于周五的事' : 'Reply to Jonah about Friday',
    'stretch' => _zh ? '拉伸 10 分钟' : 'Stretch for 10 minutes',
    'first_task' => firstTaskPlaceholder,
    'suggestion_week' => _zh ? '规划这一周' : 'Plan the week',
    'suggestion_groceries' => _zh ? '买日用品' : 'Buy groceries',
    'suggestion_call_mom' => _zh ? '给妈妈打电话' : 'Call mom',
    _ => key,
  };

  /// 项目名：与 TodayProject 枚举的色点一一对应。
  String projectName(String key) => switch (key) {
    'q4_launch' => _zh ? 'Q4 发布' : 'Q4 Launch',
    'studio' => _zh ? '工作室' : 'Studio',
    'personal' => _zh ? '个人' : 'Personal',
    'home' => _zh ? '家' : 'Home',
    'health' => _zh ? '健康' : 'Health',
    'inbox' => _zh ? '收件箱' : 'Inbox',
    _ => key,
  };

  // ── 删除二次确认（沿用 M02 Sync error 的对话框规格） ────────────────────────
  // 危险色只取 B04 Delete 已有的 bgDanger，不引入新风格。

  String get deleteConfirmTitle => _zh ? '删除这个任务？' : 'Delete this task?';
  String deleteConfirmDescription(String title) => _zh
      ? '「$title」会从今天移除，且无法撤销。'
      : '"$title" will be removed from today. This cannot be undone.';
  String get deleteConfirmPrimary => _zh ? '删除任务' : 'Delete task';
  String get cancelLabel => _zh ? '取消' : 'Cancel';

  // ── B03 早间简报（node 2009:574） ──────────────────────────────────────────

  String get briefTitle => _zh ? '早间简报' : 'Morning brief';
  String get briefDateTime =>
      _zh ? '11 月 12 日，星期三 · 7:45' : 'Wednesday, Nov 12 · 7:45 AM';
  String get briefHeadline => _zh
      ? '今天有 9 个任务、2 个会议和 3 小时 20 分空档。'
      : '9 tasks, 2 meetings and 3h 20m of free time today.';
  String get briefStartWith => _zh ? '先从这里开始' : 'Start with';
  String get briefWhy => _zh
      ? '它周五到期，还挡住了设计评审。你最清醒的时段是 10:30 到 12:00。'
      : 'It is due Friday and blocks the design review. Your sharpest window is 10:30 to 12:00.';
  String get briefOverdue => _zh ? '逾期' : 'Overdue';
  String get briefOverdueDetail =>
      _zh ? '都来自昨天，两项都不超过 15 分钟' : 'From yesterday, both under 15 min';
  String get briefMeetings => _zh ? '会议' : 'Meetings';
  String get briefMeetingsDetail =>
      _zh ? '站会 9:00，评审 3:30' : 'Standup 9:00, Review 3:30';
  String get briefStreak => _zh ? '晨跑连续记录' : 'Morning run streak';
  String get briefStreakDetail =>
      _zh ? '11 天。8:30 前继续保持。' : '11 days. Keep it going before 8:30.';

  // ── B05 逾期重排 sheet（node 2010:551） ───────────────────────────────────

  String overdueTitle(int n) =>
      _zh ? '$n 项任务从昨天顺延' : '$n tasks slipped from yesterday';
  String get overdueSubtitle =>
      _zh ? '两项都很短。要把它们排进今天吗？' : 'Both are short. Want to fit them into today?';
  String get overdueYesterday => _zh ? '昨天' : 'Yesterday';
  String get overdueMoveTo => _zh ? '移到' : 'Move to';
  String get overdueWeekend => _zh ? '本周末' : 'This weekend';
  String get overduePickDate => _zh ? '选择日期' : 'Pick a date';
  String get overdueNotNow => _zh ? '暂不' : 'Not now';
  String overdueMove(int n) => _zh ? '把 $n 项移到今天' : 'Move $n to today';
  String minutes(int n) => _zh ? '$n 分钟' : '$n min';

  // ── B07 全部完成（node 2010:913） ─────────────────────────────────────────

  String allDoneTitle(int n) => _zh ? '全部 $n 项完成。' : 'All $n done.';
  String get allDoneSubtitle => _zh
      ? '这是星期三的一张干净清单。可以收尾，也可以安排明天。'
      : 'That is a clean sheet for Wednesday. Close the day or line up tomorrow.';
  String get focusLabel => _zh ? '专注' : 'Focus';
  String get streakDays => _zh ? '连续 · 天' : 'Streak · days';
  String tomorrowHas(int n) => _zh ? '明天有 $n 个任务' : 'Tomorrow has $n tasks';
  String get tomorrowFirst =>
      _zh ? '第一项：10:00 团队复盘' : 'First up: Team retro at 10:00 AM';
  String get startEveningReview => _zh ? '开始晚间回顾' : 'Start evening review';
  String get planTomorrow => _zh ? '安排明天' : 'Plan tomorrow';

  // ── B08 晚间回顾（node 2010:1059） ────────────────────────────────────────
  // 设计稿只画了 3 段进度条里的第 1 步；Step 2 / 3 是同一套 token 的延展，
  // 文案集中在下面，方便产品随时替换。

  String get eveningReviewTitle => _zh ? '晚间回顾' : 'Evening review';
  String get eveningTime => '6:40 PM';
  String get feelTitle => _zh ? '今天感觉怎么样？' : 'How did today feel?';
  List<String> get feelOptions => _zh
      ? const <String>['糟糕', '还行', '不错', '很棒']
      : const <String>['Rough', 'Okay', 'Good', 'Great'];
  String get winsLabel => _zh ? '成果' : 'Wins';
  String doneCount(int n) => _zh ? '$n 项完成' : '$n done';
  String get carryLabel => _zh ? '顺延到明天' : 'Carry to tomorrow';
  String leftCount(int n) => _zh ? '还剩 $n 项' : '$n left';
  String get backLabel => _zh ? '返回' : 'Back';
  String get nextTomorrowLabel => _zh ? '下一步：明天' : 'Next: tomorrow';

  // Step 2 / 3：设计稿缺页，按同一设计语言补全。
  String get tomorrowTitle => _zh ? '明天先做什么？' : 'What comes first tomorrow?';
  String get tomorrowHint =>
      _zh ? '挑出最想先完成的三件。' : 'Pick the three you want to start with.';
  String get nextWrapUpLabel => _zh ? '下一步：收尾' : 'Next: wrap up';
  String get wrapTitle => _zh ? '今天就到这里。' : "That's a wrap for today.";
  String get wrapSubtitle => _zh
      ? '明天已有 6 个任务，第一项是 10:00 的团队复盘。'
      : 'Tomorrow has 6 tasks. First up: Team retro at 10:00 AM.';
  String get closeDayLabel => _zh ? '收尾今天' : 'Close the day';
  String get carrySwitchLabel =>
      _zh ? '把 2 项带到明天' : 'Carry 2 tasks to tomorrow';
  List<String> get carryDetails => _zh
      ? const <String>['工作室 · P2', '家 · 11 月 15 日到期']
      : const <String>['Studio · P2', 'Home · Due Nov 15'];

  /// 明天预览里的三条任务（B07 的 Tomorrow 卡与 B08 Step 2 共用）。
  List<List<String>> get tomorrowTasks => _zh
      ? const <List<String>>[
          <String>['团队复盘', '10:00 · 工作室'],
          <String>['起草发布说明', '11:30 · Q4 发布'],
          <String>['和 Sam 一对一', '2:00 · 工作室'],
        ]
      : const <List<String>>[
          <String>['Team retro', '10:00 AM · Studio'],
          <String>['Draft release notes', '11:30 AM · Q4 Launch'],
          <String>['1:1 with Sam', '2:00 PM · Studio'],
        ];

  // ── M · States（M01 / M02 / M03，node 2008:14） ───────────────────────────

  String get offlineTitle => _zh ? '当前离线' : 'You are offline';
  String get offlineDescription => _zh
      ? '改动会先保存在本机，重新连上后自动同步。'
      : 'Changes are saved here and sync when you reconnect.';
  String get syncErrorTitle =>
      _zh ? 'Google 日历同步失败' : 'Google Calendar did not sync';
  String get syncErrorDescription => _zh
      ? '登录已过期。重新连接前，下午 3 点之后的日程可能不是最新的。'
      : 'Your sign-in expired. Events after 3 PM may be out of date until you reconnect.';
  String get reconnectLabel => _zh ? '重新连接' : 'Reconnect';
  String get syncingLabel => _zh ? '正在同步你的一天' : 'Syncing your day';

  /// 开发预览入口的标题与条目，不属于设计稿内容。
  String get flowPreviewTitle => _zh ? '流程预览' : 'Flow preview';
  String get flowPreviewNote => _zh
      ? '长按底部「今天」打开 · 仅用于预览，不属于设计稿'
      : 'Long-press Today to open · Preview only, not in the design spec';
  List<String> get flowPreviewItems => _zh
      ? const <String>['早间简报', '逾期重排', '全部完成', '晚间回顾', '离线', '同步失败', '加载中']
      : const <String>[
          'Morning brief',
          'Overdue reschedule',
          'All done',
          'Evening review',
          'Offline',
          'Sync error',
          'Loading',
        ];

  // ── L · Profile, Settings & Pro（node 2008:13 / 2044:14273） ───────────────
  // 设计稿里的品牌名写作 Docket / Docket Pro；按产品约定统一改为
  // Anchor / Anchor Pro（与之前 Docket→Anchor 的全局命名统一一致）。
  // 价格、人名、邮箱、日期属于示例数据，不翻译；UI 文案全部中英双语。

  /// 设置抽屉选项的规范 key → 当前语言显示值。
  /// AppSettings 里存的是 key，切换语言时显示会跟着变，不会把中文写进存储。
  String optionLabel(String key) => switch (key) {
    'Monday' => _zh ? '周一' : 'Monday',
    'Sunday' => _zh ? '周日' : 'Sunday',
    'Saturday' => _zh ? '周六' : 'Saturday',
    'Inbox' => _zh ? '收件箱' : 'Inbox',
    'Today' => _zh ? '今天' : 'Today',
    'Pacific Time' => _zh ? '太平洋时间' : 'Pacific Time',
    'Mountain Time' => _zh ? '山地时间' : 'Mountain Time',
    'Central Time' => _zh ? '中部时间' : 'Central Time',
    'Eastern Time' => _zh ? '东部时间' : 'Eastern Time',
    'GMT' => 'GMT',
    'Central European Time' => _zh ? '中欧时间' : 'Central European Time',
    'India Standard Time' => _zh ? '印度时间' : 'India Standard Time',
    'China Standard Time' => _zh ? '北京时间' : 'China Standard Time',
    'Japan Standard Time' => _zh ? '日本时间' : 'Japan Standard Time',
    'Australian Eastern Time' => _zh ? '澳东时间' : 'Australian Eastern Time',
    // 语言：只有「自动」跟着界面翻译，具体语言永远用它自己的写法。
    'Auto' => _zh ? '自动' : 'Auto',
    'English' => 'English',
    '简体中文' => '简体中文',
    'System' => _zh ? '跟随系统' : 'System',
    'Light' => _zh ? '浅色' : 'Light',
    'Dark' => _zh ? '深色' : 'Dark',
    'Highlighter' => _zh ? '高亮' : 'Highlighter',
    'Ink' => _zh ? '墨黑' : 'Ink',
    'Paper' => _zh ? '纸白' : 'Paper',
    'Graphite' => _zh ? '石墨' : 'Graphite',
    _ => key,
  };

  List<String> get weekDayKeys => const <String>[
    'Monday',
    'Sunday',
    'Saturday',
  ];
  List<String> get taskDestinationKeys => const <String>['Inbox', 'Today'];

  /// 顺序与 appTimeZoneOffsets 一致（有测试守着，别只改一边）。
  List<String> get timeZoneKeys => const <String>[
    'Pacific Time',
    'Mountain Time',
    'Central Time',
    'Eastern Time',
    'GMT',
    'Central European Time',
    'India Standard Time',
    'China Standard Time',
    'Japan Standard Time',
    'Australian Eastern Time',
  ];
  List<String> get iconStyleKeys => const <String>[
    'Highlighter',
    'Ink',
    'Paper',
    'Graphite',
  ];

  // ── L01 Profile ────────────────────────────────────────────────────────────
  String get avatarLabel => _zh ? '个人资料' : 'Profile';
  String get profileName => 'Riley Carter';
  String get profileEmail => 'riley.carter@gmail.com · Portland, OR';
  String get profileTasksDone => _zh ? '完成任务' : 'Tasks done';
  String get profileDayStreak => _zh ? '连续天数' : 'Day streak';
  String get profileFocus => _zh ? '专注' : 'Focus';
  String get proPlanName => 'Anchor Pro';
  String get proBenefits =>
      _zh ? '不限次 AI 规划、专注统计与主题' : 'Unlimited AI plans, focus stats and themes';
  String get proTryFree => _zh ? '免费试用' : 'Try free';
  String get proManage => _zh ? '管理' : 'Manage';
  String get profilePlanning => _zh ? '规划' : 'Planning';
  String get profilePlanningSub =>
      _zh ? '工作时间、早间简报' : 'Work hours, morning brief';
  String get profileGoals => _zh ? '目标' : 'Goals';
  String get profileGoalsSub => _zh ? '今日三件事、每周目标' : 'Top 3, weekly goals';
  String get profileInsights => _zh ? '洞察' : 'Insights';
  String get profileSharedProjects => _zh ? '共享项目' : 'Shared projects';
  String get profileHelp => _zh ? '帮助与反馈' : 'Help and feedback';
  String get profileSettingsGear => _zh ? '设置' : 'Settings';

  // ── L02 Settings ───────────────────────────────────────────────────────────
  String get settingsTitle => _zh ? '设置' : 'Settings';
  String get settingsGeneral => _zh ? '通用' : 'GENERAL';
  String get settingsPlanning => _zh ? '规划' : 'PLANNING';
  String get settingsApp => _zh ? '应用' : 'APP';
  String get settingStartOfWeek => _zh ? '每周开始于' : 'Start of week';
  String get settingNewTasksGoTo => _zh ? '新任务默认进入' : 'New tasks go to';
  String get settingTimeZone => _zh ? '时区' : 'Time zone';
  String get settingMorningBrief => _zh ? '早间简报' : 'Morning brief';
  String get settingEveningReview => _zh ? '晚间回顾' : 'Evening review';
  String get settingWorkHours => _zh ? '工作时间' : 'Work hours';
  String get settingAppearance => _zh ? '外观' : 'Appearance';
  String get settingNotifications => notificationsLabel;
  String get settingIntegrations => _zh ? '集成' : 'Integrations';

  /// L02 的「语言」行 + 底部抽屉（iOS 风格：第一项是自动跟随系统）。
  String get settingLanguage => _zh ? '语言' : 'Language';
  String get languageAuto => _zh ? '自动' : 'Auto';
  String get languageAutoSub => _zh ? '跟随系统语言' : 'Match your system language';
  String get settingThemeSystem => _zh ? '跟随系统' : 'System';
  String get settingThemeLight => _zh ? '浅色' : 'Light';
  String get settingThemeDark => _zh ? '深色' : 'Dark';

  /// L02 的 Appearance 右侧当前值（System / Light / Dark）。
  String themeValueLabel(String key) => optionLabel(key);
  String integrationCount(int n) => _zh ? '$n 项已开启' : '$n on';
  String get workHoursStartTitle => _zh ? '开始时间' : 'Work hours · Start';
  String get workHoursEndTitle => _zh ? '结束时间' : 'Work hours · End';

  // ── L03 Appearance ─────────────────────────────────────────────────────────
  String get appearanceTheme => _zh ? '主题' : 'Theme';
  String get appearanceLight => _zh ? '浅色' : 'Light';
  String get appearanceDark => _zh ? '深色' : 'Dark';
  String get appearanceAuto => _zh ? '自动' : 'Auto';
  String get appearanceAppIcon => _zh ? '应用图标' : 'App icon';
  String get appearanceAnchorIcon => 'Anchor';
  String get appearanceShowCompleted =>
      _zh ? '显示已完成任务' : 'Show completed tasks';

  // ── L04 Notification settings ─────────────────────────────────────────────
  String get notificationsReminders => _zh ? '提醒' : 'REMINDERS';
  String get notificationsPeople => _zh ? '协作' : 'PEOPLE';
  String get notificationsQuiet => _zh ? '免打扰' : 'QUIET HOURS';
  String get notifTaskReminders => _zh ? '任务提醒' : 'Task reminders';
  String get notifTaskRemindersSub =>
      _zh ? '默认提前 10 分钟' : '10 min before by default';
  String notifMorningBriefSub(TimeOfDay value) =>
      _zh ? '工作日 ${time(value)}' : '${time(value)} on weekdays';
  String get notifMentions => _zh ? '提及我' : 'Mentions';
  String get notifAssignedToMe => _zh ? '分配给我' : 'Assigned to me';
  String get notifComments => _zh ? '我任务的评论' : 'Comments on my tasks';
  String get notifQuietHours => _zh ? '免打扰时段' : 'Quiet hours';
  String get notifQuietHoursRange => _zh ? '22:00 - 7:00' : '10 PM - 7 AM';

  // ── L05 Integrations（只做 UI，不接 OAuth / 日历） ──────────────────────────
  String get integrationsTitle => settingIntegrations;
  String get integrationsCalendars => _zh ? '日历' : 'CALENDARS';
  String get integrationsWork => _zh ? '工作' : 'WORK';
  String get integrationGoogle => 'Google Calendar';
  String get integrationGoogleAccount => 'riley.carter@gmail.com';
  String get integrationOutlook => 'Outlook';
  String get integrationOutlookSub => _zh ? '工作日历' : 'Work calendar';
  String get integrationSlack => 'Slack';
  String get integrationSlackSub =>
      _zh ? '把消息变成任务' : 'Turn messages into tasks';
  String get integrationNotion => 'Notion';
  String get integrationNotionSub => _zh ? '把页面链接到任务' : 'Link pages to tasks';
  String get integrationZoom => 'Zoom';
  String get integrationZoomSub => _zh ? '从日程加入会议' : 'Join calls from events';
  String get integrationLinear => 'Linear';
  String get integrationLinearSub =>
      _zh ? '同步分配给我的 issue' : 'Sync assigned issues';
  String get integrationOn => _zh ? '已开启' : 'On';

  // ── L06 Anchor Pro paywall（只做 UI，不接支付） ─────────────────────────────
  String get paywallRestore => _zh ? '恢复购买' : 'Restore';
  String get paywallPlanLess => _zh ? '少规划。' : 'Plan less.';
  String get paywallDoMore => _zh ? '多完成。' : 'Do more.';
  String get paywallTagline => _zh
      ? 'Anchor Pro 每天为你安排好一天。'
      : 'Anchor Pro plans your day for you, every day.';
  List<List<String>> get paywallFeatures => _zh
      ? const <List<String>>[
          <String>['不限次 AI 规划', '安排我的一天、重新平衡、清空大脑'],
          <String>['专注统计与音效', '深度工作记录与 6 种环境音'],
          <String>['全部日历', 'Google、Outlook 与 iCloud'],
          <String>['主题与应用图标', '按你的喜好来'],
        ]
      : const <List<String>>[
          <String>['Unlimited AI plans', 'Plan my day, rebalance, brain dump'],
          <String>[
            'Focus stats and sounds',
            'Deep work history and 6 soundscapes',
          ],
          <String>['All your calendars', 'Google, Outlook and iCloud'],
          <String>['Themes and app icons', 'Make it yours'],
        ];
  String get paywallBestValue => _zh ? '超值 · 省 33%' : 'BEST VALUE · SAVE 33%';
  String get paywallAnnual => _zh ? '年付' : 'Annual';
  String get paywallAnnualDetail =>
      _zh ? '7 天免费试用，之后 \$39.99/年' : r'7-day free trial, then $39.99/year';
  String get paywallAnnualPrice => r'$3.33';
  String get paywallMonthly => _zh ? '月付' : 'Monthly';
  String get paywallCancelAnytime => _zh ? '随时取消' : 'Cancel anytime';
  String get paywallMonthlyPrice => r'$4.99';
  String get paywallPerMonth => _zh ? '/月' : '/month';
  String get paywallStartTrial => _zh ? '开始 7 天免费试用' : 'Start 7-day free trial';
  String get paywallFreeNote => _zh
      ? '免费版永久免费：每周 3 次 AI 规划、5 个项目。'
      : 'Free plan stays free: 3 AI plans a week, 5 projects.';

  // ── L07 Pro welcome ────────────────────────────────────────────────────────
  String get proChip => 'PRO';
  String get proWelcomeTitle =>
      _zh ? '欢迎加入 Pro，Riley' : 'Welcome to Pro, Riley';
  String get proWelcomeBody => _zh
      ? '试用期至 11 月 19 日，我们会提前 2 天提醒你。'
      : 'Your trial runs until Nov 19. We will remind you 2 days before.';
  String get proWelcomePlanTomorrow =>
      _zh ? '用 AI 安排明天' : 'Plan tomorrow with AI';
  String get proWelcomeFocusSound => _zh ? '挑一个专注音效' : 'Pick a focus sound';
  String get proWelcomeAppIcon => _zh ? '选择应用图标' : 'Choose an app icon';

  // ── L08 Manage plan ────────────────────────────────────────────────────────
  String get planYourPlan => _zh ? '你的方案' : 'Your plan';
  String get planTrial => _zh ? '试用中' : 'Trial';
  String get planPriceYear => r'$39.99';
  String get planPriceMonth => r'$4.99';
  String get planPerYear => _zh ? '试用后每年' : '/year after trial';
  String get planPerMonthAfter => _zh ? '每月' : '/month';
  String get planTrialEnds => _zh ? '试用 11 月 19 日结束' : 'Trial ends Nov 19';
  String get planDaysLeft => _zh ? '剩余 7 天' : '7 days left';
  String get planThisMonth => _zh ? '本月' : 'THIS MONTH';
  String get planAiPlans => _zh ? 'AI 规划' : 'AI plans';
  String get planNowUnlimited => _zh ? '现已不限次' : 'Now unlimited';
  String get planFocus => _zh ? '专注' : 'Focus';
  String get planTracked => _zh ? '已记录' : 'Tracked';
  String get planPayment => _zh ? '付款方式' : 'Payment';
  String get planApplePay => 'Apple Pay';
  String get planBillingHistory => _zh ? '账单记录' : 'Billing history';
  String get planSwitchToMonthly => _zh ? '改为月付' : 'Switch to monthly';
  String get planSwitchToAnnual => _zh ? '改为年付' : 'Switch to annual';
  String get planMonthlyPrice => _zh ? '\$4.99/月' : r'$4.99/month';
  String get planAnnualPrice => _zh ? '\$39.99/年' : r'$39.99/year';
  String get planCancelTrial => _zh ? '取消试用' : 'Cancel trial';
  String get planCancelConfirmTitle => _zh ? '要取消试用吗？' : 'Cancel your trial?';
  String get planCancelConfirmDescription => _zh
      ? '试用结束前仍可继续使用 Pro 功能，之后回到免费方案：每周 3 次 AI 规划、5 个项目。'
      : 'Pro stays on until the trial ends, then you drop to the free plan: '
            '3 AI plans a week, 5 projects.';
  String get planCancelConfirmPrimary => _zh ? '取消试用' : 'Cancel trial';
  String get planKeepPro => _zh ? '继续使用 Pro' : 'Keep Pro';
  String get planSwitchedToMonthly =>
      _zh ? '已改为按月付费，下次续费 \$4.99' : r'Now billed monthly at $4.99';
  String get planSwitchedToAnnual =>
      _zh ? '已改为按年付费，下次续费 \$39.99' : r'Now billed yearly at $39.99';
}
