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

  // ── D · Inbox & Projects ───────────────────────────────────────────────────
  // 任务标题按 key 翻译；项目名是用户数据，示例项目名恰好就是英文原名，
  // 所以 [inboxProjectName] 命中表就翻译、不命中（用户新建的项目）原样返回。

  String get inboxThisWeek => _zh ? '本周' : 'THIS WEEK';
  String get inboxSomeday => _zh ? '以后再说' : 'SOMEDAY';
  String triageTip(int count) => _zh ? '$count 项待整理' : '$count tasks to sort';
  String get triageTipBody =>
      _zh ? '用整理功能，大约一分钟' : 'Takes about a minute with triage';
  String get triageAction => _zh ? '整理' : 'Triage';

  /// D01 右上角「更多」菜单：把 D/G/K 里没有独立 Tab 的入口都收在这里。
  String get inboxMenuTitle => _zh ? '更多' : 'More';
  String get inboxMenuBrowse => _zh ? '浏览项目' : 'Browse projects';
  String get inboxMenuTriage => _zh ? '整理收件箱' : 'Triage inbox';
  String get inboxMenuPriority => _zh ? '优先级矩阵' : 'Priority matrix';
  String get inboxMenuNotifications => _zh ? '通知' : 'Notifications';
  String get inboxMenuSearch => _zh ? '搜索' : 'Search';

  String inboxTaskTitle(String key) => switch (key) {
    'call_landlord' => _zh ? '联系房东修水槽' : 'Call landlord about the sink',
    'book_vet' => _zh ? '给 Ollie 约兽医' : 'Book vet appointment for Ollie',
    'expense_report' => _zh ? '完成报销单' : 'Finish expense report',
    'watercolor' => _zh ? '学水彩基础' : 'Learn the basics of watercolor',
    'coffee_filters' => _zh ? '买咖啡滤纸' : 'Buy coffee filters',
    'renew_passport' => _zh ? '续办护照' : 'Renew passport',
    'draft_q4_brief' => _zh ? '起草 Q4 发布简报' : 'Draft Q4 launch brief',
    'legal_review' => _zh ? '定价的法律审核' : 'Legal review of pricing',
    'hero_image' => _zh ? '主视觉图方案' : 'Hero image options',
    'collect_logos' => _zh ? '收集 logo 文件' : 'Collect logo files',
    'press_list' => _zh ? '发布日媒体名单' : 'Press list for launch day',
    'landing_wireframe' => _zh ? '落地页线框图' : 'Landing page wireframe',
    'share_brief_legal' => _zh ? '把简报同步给法务' : 'Share the brief with legal',
    'creative_brief' => _zh ? '主视觉创意简报' : 'Creative brief for hero image',
    'sink_note' => _zh ? '厨房水槽又下水变慢了，这周问问水管工。' : 'Kitchen sink is draining slow again. Ask about a plumber this week.',
    'comment_goals_doc' =>
      _zh
          ? '目标都写在文档里了，简报控制在一页可以吗？'
          : 'Goals are in the doc. Keep the brief to one page?',
    _ => key,
  };

  String inboxProjectName(String name) => switch (name) {
    'Q4 Launch' => _zh ? 'Q4 发布' : 'Q4 Launch',
    'Studio' => _zh ? '工作室' : 'Studio',
    'Personal' => _zh ? '个人' : 'Personal',
    'Home' => _zh ? '家居' : 'Home',
    'Health' => _zh ? '健康' : 'Health',
    _ => name,
  };

  /// D01 任务第三列的日期（`Fri` / `Nov 18`）。
  String inboxDue(String key) => switch (key) {
    'today' => _zh ? '今天' : 'Today',
    'tomorrow' => _zh ? '明天' : 'Tomorrow',
    'fri' => _zh ? '周五' : 'Fri',
    'nov10' => _zh ? '11 月 10 日' : 'Nov 10',
    'nov17' => _zh ? '11 月 17 日' : 'Nov 17',
    'nov18' => _zh ? '11 月 18 日' : 'Nov 18',
    'nov19' => _zh ? '11 月 19 日' : 'Nov 19',
    'nov20' => _zh ? '11 月 20 日' : 'Nov 20',
    'nov21' => _zh ? '11 月 21 日' : 'Nov 21',
    _ => key,
  };

  /// 没有日期的任务用「收件箱图标 + 相对时间」。
  String inboxSource(String key) => switch (key) {
    'addedToday' => _zh ? '今天加入' : 'Added today',
    'twoWeeksAgo' => _zh ? '两周前' : '2 weeks ago',
    'addedToday812' => _zh ? '今天加入，8:12' : 'Added today, 8:12 AM',
    _ => key,
  };

  /// D02 六个动作格。
  String get triageToday => _zh ? '今天' : 'Today';
  String get triageTomorrow => _zh ? '明天' : 'Tomorrow';
  String get triagePickDate => _zh ? '选日期' : 'Pick date';
  String get triageProject => _zh ? '项目' : 'Project';
  String get triageSomeday => _zh ? '以后' : 'Someday';
  String get triageDelete => _zh ? '删除' : 'Delete';
  String triageStep(int index, int total) =>
      _zh ? '$index / $total' : '$index of $total';
  String get triageSwipeUp => _zh ? '上滑跳过' : 'Swipe up to skip';
  String get triageDoneTitle => _zh ? '整理完了' : 'All sorted';
  String get triageDoneBody =>
      _zh ? '收件箱已经没有待整理的任务。' : 'Nothing left to sort in your inbox.';
  String get triagePickProjectTitle => _zh ? '放到哪个项目' : 'Move to project';
  /// D02 卡片底部的建议条。设计稿写死成 `Suggest: Home, tomorrow 9 AM, 10 min`，
  /// 这里改成用当前任务的项目 / 日期拼出来，免得每条任务都写「去家里」。
  String triageSuggestion(String place, String due, int minutes) => _zh
      ? '建议：$place，$due，$minutes 分钟'
      : 'Suggest: $place, $due, $minutes min';
  String get triagePersonal => _zh ? '个人' : 'Personal';

  // D03 Browse
  String get browseTitle => _zh ? '浏览' : 'Browse';
  String get browseToday => _zh ? '今天' : 'Today';
  String get browseUpcoming => _zh ? '待安排' : 'Upcoming';
  String get browsePriorityOne => _zh ? '优先级 1' : 'Priority 1';
  String get browseAssigned => _zh ? '分配给我' : 'Assigned to me';
  String get browseProjects => _zh ? '项目' : 'Projects';
  String get browseEdit => _zh ? '编辑' : 'Edit';

  // D04 / D05 项目页
  String projectMeta(int members, String due) =>
      _zh ? '截止 $due · $members 名成员' : 'Due $due · $members members';
  String get projectViewList => _zh ? '列表' : 'List';
  String get projectViewBoard => _zh ? '看板' : 'Board';
  String get projectViewTimeline => _zh ? '时间线' : 'Timeline';
  String projectCount(int n) => '$n';
  String get projectAddMember => _zh ? '添加成员' : 'Add member';
  String get projectMore => _zh ? '更多' : 'More';
  String get boardToDo => _zh ? '待办' : 'To do';
  String get boardDoing => _zh ? '进行中' : 'Doing';
  String get projectProgress => _zh ? '完成进度' : 'Progress';

  String memberName(String key) => switch (key) {
    'jonah' => 'Jonah',
    'maya' => 'Maya',
    _ => key,
  };

  // D06 New project sheet
  String get newProjectTitle => _zh ? '新建项目' : 'New project';
  String get newProjectNameHint => _zh ? '项目名称' : 'Project name';
  String get newProjectColor => _zh ? '颜色' : 'Color';
  String get newProjectIcon => _zh ? '图标' : 'Icon';
  String get newProjectDefaultView => _zh ? '默认视图' : 'Default view';
  String get newProjectShareWith => _zh ? '共享给' : 'Share with';
  String get newProjectJustMe => _zh ? '仅自己' : 'Just me';
  String get newProjectCreate => _zh ? '创建项目' : 'Create project';
  String get newProjectCancel => _zh ? '取消' : 'Cancel';

  // D07 Priority matrix
  String get priorityMatrixTitle => _zh ? '优先级矩阵' : 'Priority matrix';
  String get priorityDoFirst => _zh ? '先做' : 'Do first';
  String get prioritySchedule => _zh ? '安排' : 'Schedule';
  String get priorityDelegate => _zh ? '委派' : 'Delegate';
  String get priorityLater => _zh ? '稍后' : 'Later';
  String get priorityDoFirstHint => _zh ? '紧急且重要' : 'Urgent and important';
  String get priorityScheduleHint => _zh ? '重要，不紧急' : 'Important, not urgent';
  String get priorityDelegateHint => _zh ? '紧急，不重要' : 'Urgent, less important';
  String get priorityLaterHint => _zh ? '都不算' : 'Neither';
  String get priorityDragHint =>
      _zh ? '拖动任务到别的象限即可改优先级' : 'Drag tasks between boxes to change priority';

  // ── G · Habits ─────────────────────────────────────────────────────────────

  String habitSummary(int done, int total) =>
      _zh ? '$done / $total' : '$done of $total';
  String habitSummaryLine(int done, int total) => _zh
      ? '今天完成 $done 项，还差 ${total - done} 项'
      : 'habits done today. ${total - done} to go.';
  String dayStreak(int n) => _zh ? '连续 $n 天' : '$n day streak';

  String get habitsMorning => _zh ? '早上' : 'MORNING';
  String get habitsEvening => _zh ? '晚上' : 'EVENING';

  String habitName(String key) => switch (key) {
    'morning_run' => _zh ? '晨跑' : 'Morning run',
    'read_20' => _zh ? '读 20 页' : 'Read 20 pages',
    'drink_water' => _zh ? '喝水' : 'Drink water',
    'no_screens' => _zh ? '十点后不看屏幕' : 'No screens after 10',
    'stretch' => _zh ? '拉伸' : 'Stretch',
    'meditate' => _zh ? '冥想' : 'Meditate',
    'walk_8k' => _zh ? '走 8000 步' : 'Walk 8k steps',
    'strength_training' => _zh ? '力量训练' : 'Strength training',
    'learn_language' => _zh ? '学外语' : 'Learn a language',
    'write_journal' => _zh ? '写日记' : 'Write journal',
    'take_vitamins' => _zh ? '吃维生素' : 'Take vitamins',
    'tidy_room' => _zh ? '整理房间' : 'Tidy up',
    'call_family' => _zh ? '给家人打电话' : 'Call family',
    'no_sugar' => _zh ? '不吃甜食' : 'No sugar',
    _ => key,
  };

  /// 名字里带数量的模板（`走 8000 步`、`读 20 页`）：目标一改，名字要跟着改，
  /// 否则卡片上会出现「走 8000 步 / 目标：每天 9878 步」这种自相矛盾的组合。
  /// 用户自己改过名字之后就不再走了（调用方判断）。
  String habitNameForGoal(String key, int goal) => switch (key) {
    'walk_8k' => _zh ? '走 $goal 步' : 'Walk $goal steps',
    'read_20' => _zh ? '读 $goal 页' : 'Read $goal pages',
    _ => habitName(key),
  };

  String habitUnit(String key) => switch (key) {
    'glasses' => _zh ? '杯' : 'glasses',
    'pages' => _zh ? '页' : 'pages',
    'mi' => _zh ? '英里' : 'mi',
    'minutes' => _zh ? '分钟' : 'minutes',
    'reps' => _zh ? '次' : 'reps',
    'steps' => _zh ? '步' : 'steps',
    'kcal' => _zh ? '千卡' : 'kcal',
    'servings' => _zh ? '份' : 'servings',
    _ => key,
  };

  /// G01 习惯卡第二行。三种形态对应设计稿四条习惯：
  /// 计数型（`5 of 8 glasses`）/ 带连续天数的布尔型（`3 mi · 12 day streak`）/
  /// 纯频率（`Every day`）。
  String habitSubtitle({
    required int progress,
    required int goal,
    required String unit,
    required String cadence,
    String? goalText,
    int streak = 0,
    bool usesStreak = false,
  }) {
    if (goal > 0) {
      // 达标了就不再写 20 / 20，直接说「20 页」——设计稿里读 20 页就是这样。
      if (progress >= goal) return '$goal $unit';
      return _zh ? '$progress / $goal $unit' : '$progress of $goal $unit';
    }
    if (usesStreak) {
      return _zh
          ? '$goalText · 连续 $streak 天'
          : '$goalText · $streak day streak';
    }
    return cadence;
  }

  String get cadenceEveryDay => _zh ? '每天' : 'Every day';
  String get cadenceWeekdays => _zh ? '工作日' : 'Weekdays';
  String get cadenceThreePerWeek => _zh ? '每周三次' : '3x a week';

  /// 按 [HabitCadenceX.key] 取频率文案，避免每个页面各写一套 switch。
  String habitCadence(String key) => switch (key) {
    'weekdays' => cadenceWeekdays,
    'three_per_week' => cadenceThreePerWeek,
    _ => cadenceEveryDay,
  };

  /// 布尔型习惯的副标题前半段（设计稿里的 `3 mi`）。
  String habitGoalText(String key) => switch (key) {
    '3 mi' => _zh ? '3 英里' : '3 mi',
    _ => key,
  };

  /// G02 保存后的轻提示。
  String get newHabitStarted => _zh ? '已加入今天的习惯' : 'Added to today';

  /// 星期一 = 一 / M，星期二 = 二 / T…
  String weekdayLetter(int weekday) => _zh
      ? const <String>['一', '二', '三', '四', '五', '六', '日'][(weekday - 1) % 7]
      : const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'][(weekday - 1) % 7];

  String weekdayShort(DateTime date) => _zh
      ? const <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'][date.weekday -
            1]
      : const <String>[
          'Mon',
          'Tue',
          'Wed',
          'Thu',
          'Fri',
          'Sat',
          'Sun',
        ][date.weekday - 1];

  // G02 New habit
  String get newHabitTitle => _zh ? '新习惯' : 'New habit';
  String get newHabitHowOften => _zh ? '频率' : 'How often';
  String get newHabitDailyGoal => _zh ? '每日目标' : 'Daily goal';
  String get newHabitReminder => _zh ? '提醒' : 'Reminder';
  String get newHabitShowOnCalendar => _zh ? '显示在日历' : 'Show on calendar';
  String get newHabitStart => _zh ? '开始习惯' : 'Start habit';
  String get newHabitNameHint => _zh ? '给习惯起个名字' : 'Name your habit';

  /// 快捷模板的短标签（设计稿里的 `Water / Stretch / Read / Sleep`）。
  String habitTemplate(String key) => switch (key) {
    'water' => _zh ? '喝水' : 'Water',
    'run' => _zh ? '晨跑' : 'Run',
    'steps' => _zh ? '走路' : 'Steps',
    'workout' => _zh ? '健身' : 'Workout',
    'meditate' => _zh ? '冥想' : 'Meditate',
    'stretch' => _zh ? '拉伸' : 'Stretch',
    'sleep' => _zh ? '睡眠' : 'Sleep',
    'vitamins' => _zh ? '维生素' : 'Vitamins',
    'read' => _zh ? '阅读' : 'Read',
    'language' => _zh ? '外语' : 'Language',
    'journal' => _zh ? '日记' : 'Journal',
    'tidy' => _zh ? '整理' : 'Tidy',
    'call' => _zh ? '联系' : 'Call',
    'sugar' => _zh ? '戒糖' : 'Sugar',
    _ => key,
  };

  /// 加减器的无障碍标签（图标按钮没有可见文字）。
  String get habitDecrease => _zh ? '减少' : 'Decrease';
  String get habitIncrease => _zh ? '增加' : 'Increase';

  // G03 Habit detail
  String get habitStreakLabel => _zh ? '连续' : 'Streak';
  String get habitBestLabel => _zh ? '最佳' : 'Best';
  String get habitRateLabel => _zh ? '达成率' : 'Rate';
  String get habitLast5Weeks => _zh ? '最近 5 周' : 'Last 5 weeks';
  String get habitLegendDone => _zh ? '完成' : 'Done';
  String get habitLegendMissed => _zh ? '错过' : 'Missed';
  String get habitEdit => _zh ? '编辑' : 'Edit';

  /// G03 头部第二行：`3 mi · Every day before 8:30 AM`。
  String habitDetailSubtitle({
    String? goalText,
    required String cadence,
    String? time,
  }) {
    final String when = time == null
        ? cadence
        : (_zh ? '$cadence $time 之前' : '$cadence before $time');
    if (goalText == null || goalText.isEmpty) return when;
    return '$goalText · $when';
  }

  /// G03 打卡记录右侧：`3.1 mi · 26:40`。
  String habitLogValue(String distance, String duration) =>
      _zh ? '$distance 英里 · $duration' : '$distance mi · $duration';

  String get editHabitTitle => _zh ? '编辑习惯' : 'Edit habit';
  String get saveLabel => _zh ? '保存' : 'Save';
  String get habitDelete => _zh ? '删除习惯' : 'Delete habit';
  String get habitDeleteTitle => _zh ? '删除这个习惯？' : 'Delete this habit?';
  String get habitDeleteBody => _zh
      ? '打卡记录会一起消失，这个操作无法撤销。'
      : 'Its check-in history goes with it. This cannot be undone.';

  // G04 Check-in sheet
  String habitGoalLine(int goal, String unit) =>
      _zh ? '目标：每天 $goal $unit' : 'Goal: $goal $unit a day';
  String get habitAddNote => _zh ? '添加备注' : 'Add a note';
  String get habitSaveCheckIn => _zh ? '保存打卡' : 'Save check-in';

  // G05 Habit stats
  String get habitStatsTitle => _zh ? '习惯统计' : 'Habit stats';
  String get habitRangeWeek => _zh ? '周' : 'Week';
  String get habitRangeMonth => _zh ? '月' : 'Month';
  String get habitRangeYear => _zh ? '年' : 'Year';
  String habitCompletionIn(String month) =>
      _zh ? '$month完成率' : 'Completion in $month';
  String habitDelta(int delta, String prev) =>
      _zh ? '比 $prev +$delta%' : '+$delta% vs $prev';
  String get habitByHabit => _zh ? '按习惯' : 'By habit';
  String get habitShare => _zh ? '分享' : 'Share';

  /// 分享按钮复制摘要后的轻提示（设计稿没有分享弹层）。
  String get habitStatsCopied => _zh ? '统计摘要已复制' : 'Summary copied';

  String monthName(int month) => _zh
      ? const <String>[
          '1 月',
          '2 月',
          '3 月',
          '4 月',
          '5 月',
          '6 月',
          '7 月',
          '8 月',
          '9 月',
          '10 月',
          '11 月',
          '12 月',
        ][(month - 1) % 12]
      : const <String>[
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ][(month - 1) % 12];

  String monthShort(int month) => _zh
      ? '${(month - 1) % 12 + 1} 月'
      : const <String>[
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ][(month - 1) % 12];

  // G06 Streak milestone
  String get milestoneHeadline => _zh ? '连续三周阅读' : 'Three weeks of reading';
  String get milestoneBody => _zh
      ? '自 10 月 22 日起读了 420 页，已经超过你的最佳记录。'
      : '420 pages since Oct 22. That is longer than your best streak ever.';
  String get milestoneBadgeTitle => _zh ? '新徽章：书虫' : 'New badge: Bookworm';
  String get milestoneBadgeBody => _zh ? '连续 21 天阅读' : 'Read 21 days in a row';
  String get milestoneKeepGoing => _zh ? '继续坚持' : 'Keep going';

  // ── K · Search & Notifications ─────────────────────────────────────────────

  String get searchHint => _zh ? '搜索任务、项目、笔记' : 'Search tasks, projects, notes';
  String get searchChipDueWeek => _zh ? '本周到期' : 'Due this week';
  String get searchChipPriorityOne => 'P1';
  String get searchChipAssigned => _zh ? '分配给我' : 'Assigned to me';
  String get searchRecent => _zh ? '最近' : 'Recent';
  String get searchClear => _zh ? '清空' : 'Clear';

  /// 「最近搜索」是示例历史，保存时存的是当时输入的词，所以按当前语言给默认值。
  String get searchRecentExpense => _zh ? '报销单' : 'expense report';
  String get searchRecentPerson => 'Maya';
  String get searchJumpTo => _zh ? '跳转到' : 'Jump to';
  String searchAll(int n) => _zh ? '全部 $n' : 'All $n';
  String searchTasks(int n) => _zh ? '任务 $n' : 'Tasks $n';
  String searchProjects(int n) => _zh ? '项目 $n' : 'Projects $n';
  String get searchGroupTasks => _zh ? '任务' : 'Tasks';
  String get searchGroupProjects => _zh ? '项目' : 'Projects';
  String get searchGroupComments => _zh ? '评论' : 'Comments';
  String get searchEmpty => _zh ? '没有匹配的结果' : 'No matches';
  String searchCommentHeader(String author, String taskTitle) =>
      _zh ? '$author 评论了「$taskTitle」' : '$author on $taskTitle';

  String get notificationsTitle => _zh ? '通知' : 'Notifications';
  String get notificationsAll => _zh ? '全部' : 'All';
  String notificationsMentions(int n) => _zh ? '提到我 $n' : 'Mentions $n';
  String get notificationsAssigned => _zh ? '分配' : 'Assigned';
  String get notificationsToday => _zh ? '今天' : 'Today';
  String get notificationsEarlier => _zh ? '更早' : 'Earlier';
  String get notificationsEmptyTitle => _zh ? '没有新通知' : 'Nothing new';
  String get notificationsEmptyBody => _zh
      ? '提到、分配与提醒都会出现在这里。'
      : 'Mentions, assignments and reminders will land here.';
  String get notificationsSettings => _zh ? '通知设置' : 'Notification settings';

  /// 通知列表里的时间戳：`9:12 AM` 这类原样显示，相对时间要翻译。
  String notificationTime(String raw) => switch (raw) {
    'Yesterday' => _zh ? '昨天' : 'Yesterday',
    _ => raw,
  };

  String notificationTitle(String key) => switch (key) {
    'mention_title' => _zh ? 'Jonah 提到了你' : 'Jonah mentioned you',
    'assign_title' =>
      _zh ? 'Maya 给你分配了主视觉图方案' : 'Maya assigned you Hero image options',
    'brief_title' => _zh ? '你的早间简报已就绪' : 'Your morning brief is ready',
    'reminder_title' => _zh ? '提醒：交电费' : 'Reminder: Pay electricity bill',
    'streak_title' => _zh ? '连续 11 天' : '11 day streak',
    _ => key,
  };

  String notificationBody(String key) => switch (key) {
    'mention_body' =>
      _zh ? '“@Riley 能控制在一页以内吗？”' : '"@Riley can we keep it to one page?"',
    'assign_body' => _zh ? 'Q4 发布 · 11 月 19 日截止' : 'Q4 Launch · Due Nov 19',
    'brief_body' =>
      _zh ? '9 项任务、2 个会议、3 小时 20 分空档' : '9 tasks, 2 meetings, 3h 20m free',
    'reminder_body' => _zh ? '11 月 15 日到期' : 'Due Nov 15',
    'streak_body' => _zh ? '晨跑正连着' : 'Morning run is on a roll',
    _ => key,
  };

  // ── E · Calendar ──────────────────────────────────────────────────────────
  //
  // 日期一律由格式化函数生成：英文走 12 小时制（`9:00 AM`），中文走 24 小时制
  // （`09:00`）；月份、星期、日期范围都不写死，跨月 / 跨年自动换文案。

  static const List<String> _monthsEn = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _monthsEnShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// 12 小时制的小时数：0 点与 12 点都显示 12。
  static int _hour12(int hour) => hour % 12 == 0 ? 12 : hour % 12;

  String get calendarToday => _zh ? '今天' : 'Today';
  String get calendarSearch => _zh ? '搜索日历' : 'Search calendar';

  /// 视图切换的三个名字（`day` / `week` / `month`）。
  String calendarViewName(String key) => switch (key) {
    'day' => _zh ? '日' : 'Day',
    'week' => _zh ? '周' : 'Week',
    'month' => _zh ? '月' : 'Month',
    _ => key,
  };

  /// 月份标题旁的下拉菜单。
  String get calendarMenuTitle => _zh ? '切换视图' : 'Switch view';
  String get calendarJumpToday => _zh ? '回到今天' : 'Jump to today';
  String get calendarPlanMenu => _zh ? '规划这一周' : 'Plan the week';

  /// `November` / `11月`；不是今年时带上年份，避免跨年翻页看不出年份。
  String calendarMonthTitle(DateTime date, DateTime today) {
    final bool sameYear = date.year == today.year;
    if (_zh) {
      final String month = '${date.month} 月';
      return sameYear ? month : '${date.year} 年 $month';
    }
    final String name = _monthsEn[date.month - 1];
    return sameYear ? name : '$name ${date.year}';
  }

  /// `Nov 10 - 16` / `11月10 - 16日`，跨月时两边都写月份。
  String calendarWeekRange(DateTime start) {
    final DateTime end = DateTime(start.year, start.month, start.day + 6);
    if (_zh) {
      final String left = '${start.month} 月 ${start.day}';
      final String right = end.month == start.month
          ? '${end.day} 日'
          : '${end.month} 月 ${end.day} 日';
      return start.year == end.year
          ? '$left - $right'
          : '${start.year} 年 $left - ${end.year} 年 $right';
    }
    final String left = '${_monthsEnShort[start.month - 1]} ${start.day}';
    final String right = end.month == start.month
        ? '${end.day}'
        : '${_monthsEnShort[end.month - 1]} ${end.day}';
    return start.year == end.year
        ? '$left - $right'
        : '$left, ${start.year} - $right, ${end.year}';
  }

  /// `Wednesday, Nov 12` / `11月12日 周三`。
  String calendarDayTitle(DateTime date) => _zh
      ? '${date.month} 月 ${date.day} 日 ${weekdayShort(date)}'
      : '${_weekdayLongEn(date.weekday)}, ${_monthsEnShort[date.month - 1]} ${date.day}';

  /// `Wed, Nov 12` / `11月12日 周三`（E04 的日期行前半段）。
  String calendarDateShort(DateTime date) => _zh
      ? '${date.month} 月 ${date.day} 日 ${weekdayShort(date)}'
      : '${weekdayShort(date)}, ${_monthsEnShort[date.month - 1]} ${date.day}';

  /// `Nov 12` / `11月12日`。
  String calendarDateNumeric(DateTime date) => _zh
      ? '${date.month} 月 ${date.day} 日'
      : '${_monthsEnShort[date.month - 1]} ${date.day}';

  /// 标题右侧的一周范围：`Nov 17 - 21` / `11/17 - 11/21`。
  ///
  /// 英文同月只写一次月份（设计稿 `Nov 17 - 21`）；中文用 `11/17` 这种短写法，
  /// 否则「11 月 17 日 - 11 月 21 日」在标题栏里放不下会被截断。
  String calendarDateRangeShort(DateTime start, DateTime end) {
    if (_zh) {
      return '${start.month}/${start.day} - ${end.month}/${end.day}';
    }
    final String head = '${_monthsEnShort[start.month - 1]} ${start.day}';
    final String tail = start.month == end.month
        ? '${end.day}'
        : '${_monthsEnShort[end.month - 1]} ${end.day}';
    return '$head - $tail';
  }

  static const List<String> _weekdaysEn = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  String _weekdayLongEn(int weekday) => _weekdaysEn[(weekday - 1) % 7];

  /// 负载洞察里用到的「周四 / Thursday」。
  String calendarWeekdayName(DateTime date) => _zh
      ? const <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'][date.weekday -
            1]
      : _weekdayLongEn(date.weekday);

  /// `9:00 AM` / `09:00`。
  String calendarTime(DateTime time) {
    if (_zh) return '${_two(time.hour)}:${_two(time.minute)}';
    return '${_hour12(time.hour)}:${_two(time.minute)} '
        '${time.hour < 12 ? 'AM' : 'PM'}';
  }

  /// `9:00 - 9:30 AM`（同一半天只写一次 AM/PM）/ `09:00 - 09:30`。
  String calendarTimeRange(DateTime start, int minutes) {
    final DateTime end = start.add(Duration(minutes: minutes));
    if (_zh) return '${calendarTime(start)} - ${calendarTime(end)}';
    final bool sameHalf = (start.hour < 12) == (end.hour < 12);
    if (sameHalf) {
      final String suffix = start.hour < 12 ? 'AM' : 'PM';
      return '${_hour12(start.hour)}:${_two(start.minute)} - '
          '${_hour12(end.hour)}:${_two(end.minute)} $suffix';
    }
    return '${calendarTime(start)} - ${calendarTime(end)}';
  }

  /// 时间轴左侧的小时刻度：`8 AM` / `08:00`。
  String calendarHourLabel(int hour) => _zh
      ? '${_two(hour % 24)}:00'
      : '${_hour12(hour % 24)} ${hour % 24 < 12 ? 'AM' : 'PM'}';

  /// 周视图那种更窄的刻度：`8a` / `8p` / `08`。
  String calendarHourShort(int hour) {
    final int h = hour % 24;
    if (_zh) return _two(h);
    return '$h${h < 12 ? 'a' : 'p'}';
  }

  /// `90 min` / `90 分钟`。
  String calendarDuration(int minutes) {
    if (_zh) return '$minutes 分钟';
    if (minutes < 60) return '$minutes min';
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  /// 待安排卡片上的时长：`10m` / `10 分`。
  String calendarDurationShort(int minutes) => _zh ? '$minutes 分' : '${minutes}m';

  /// 小时数（E06 的柱顶与总计）：`6.5h` / `6.5 小时`。
  String calendarHours(int minutes) {
    final double hours = minutes / 60;
    final String value = hours == hours.roundToDouble()
        ? hours.toStringAsFixed(0)
        : hours.toStringAsFixed(1);
    return _zh ? '$value 小时' : '${value}h';
  }

  /// `4 events · 9 tasks` / `4 个日程 · 9 个任务`。
  String calendarCounts(int events, int tasks) => _zh
      ? '$events 个日程 · $tasks 个任务'
      : '$events events · $tasks tasks';

  // 块标题
  String calendarEntryTitle(String key) => switch (key) {
    'standup' => _zh ? '站会' : 'Standup',
    'deep_work' => _zh ? '深度工作：Q4 发布简报' : 'Deep work: Q4 launch brief',
    'lunch_sam' => _zh ? '和 Sam 午餐' : 'Lunch with Sam',
    'review_copy' => _zh ? '审阅首页文案' : 'Review homepage copy',
    'weekly_planning' => _zh ? '每周规划' : 'Weekly planning',
    'send_invoice' => _zh ? '给 Northwind 寄发票' : 'Send invoice to Northwind',
    'wiki_sync' => _zh ? 'Wiki 同步' : 'Wiki sync',
    'one_on_one' => _zh ? '和 Maya 一对一' : '1:1 with Maya',
    'focus_copy' => _zh ? '专注：首页文案' : 'Focus: homepage copy',
    'retro' => _zh ? '复盘会' : 'Retro',
    'client_call' => _zh ? '客户通话' : 'Client call',
    'focus_brief' => _zh ? '专注：发布简报' : 'Focus: launch brief',
    'team_lunch' => _zh ? '团队午餐' : 'Team lunch',
    'design_review' => _zh ? '设计评审' : 'Design review',
    'client_workshop' => _zh ? '客户工作坊' : 'Client workshop',
    'prep_brief' => _zh ? '准备发布简报' : 'Prep launch brief',
    'sync_jonah' => _zh ? '和 Jonah 对齐' : 'Sync with Jonah',
    'one_on_one_riley' => _zh ? '和 Riley 一对一' : '1:1 with Riley',
    'weekly_review' => _zh ? '周回顾' : 'Weekly review',
    'focus_admin' => _zh ? '专注：杂事清理' : 'Focus: admin',
    'call_landlord' => _zh ? '联系房东' : 'Call landlord',
    'book_vet' => _zh ? '预约兽医' : 'Book vet',
    'buy_filters' => _zh ? '买滤芯' : 'Buy filters',
    'finish_expense' => _zh ? '填完报销单' : 'Finish expense report',
    'ship_brief' => _zh ? '把 Q4 发布简报交给管理层' : 'Ship Q4 launch brief to leadership',
    'finish_copy' => _zh ? '写完首页文案' : 'Finish homepage copy',
    'run_three' => _zh ? '跑三次' : 'Run 3 times',
    _ => key,
  };

  /// 地点 / 平台。
  String calendarPlace(String key) => switch (key) {
    'zoom' => _zh ? 'Zoom 会议' : 'Zoom',
    'zoom_people' => _zh ? 'Zoom · 5 人' : 'Zoom · 5 people',
    'tusk' => _zh ? 'Tusk，SE Belmont' : 'Tusk, SE Belmont',
    'office' => _zh ? '办公室' : 'Office',
    'cafe' => _zh ? '街角咖啡' : 'Corner cafe',
    _ => key,
  };

  /// 关联项目（任务块副标题里 `Studio · P2` 的前半段）。
  String calendarProject(String key) => switch (key) {
    'studio' => _zh ? '工作室' : 'Studio',
    'launch' => _zh ? 'Q4 发布' : 'Q4 Launch',
    _ => key,
  };

  /// 日程来源（E04 顶部的胶囊）。
  String calendarSource(String key) => switch (key) {
    'google_work' => _zh ? 'Google 日历 · 工作' : 'Google Calendar · Work',
    'outlook_work' => _zh ? 'Outlook · 工作' : 'Outlook · Work',
    _ => key,
  };

  /// 视频会议卡的标题。
  String get calendarVideoCall => _zh ? 'Zoom 会议' : 'Zoom meeting';

  /// 会前任务的名字。
  String calendarPrepName(String key) => switch (key) {
    'review_copy' => _zh ? '审阅首页文案' : 'Review homepage copy',
    'send_slide' => _zh ? '把时间轴那页发给 Maya' : 'Send timeline slide to Maya',
    _ => key,
  };

  /// 专注块的副标题：`Focus · 90 min` / `专注 · 90 分钟`。
  String calendarFocusMeta(int minutes) =>
      _zh ? '专注 · ${calendarDuration(minutes)}' : 'Focus · ${calendarDuration(minutes)}';

  /// 参与者。
  String calendarGuestName(String key) => switch (key) {
    'maya' => 'Maya Lin',
    'riley' => 'Riley Carter',
    'jonah' => 'Jonah Price',
    'diego' => 'Diego Ruiz',
    'ana' => 'Ana Costa',
    _ => key,
  };

  /// 回执标签。`yes` 不给文字（设计稿里已接受的人只留一个对勾，不写 Going）。
  String calendarRsvp(String key) => switch (key) {
    'organizer' => _zh ? '组织者' : 'Organizer',
    'you' => _zh ? '你' : 'You',
    'maybe' => _zh ? '待定' : 'Maybe',
    'no' => _zh ? '不参加' : 'No',
    _ => '',
  };

  /// `5 guests` / `5 位参与者`。
  String calendarGuestCount(int count) =>
      _zh ? '$count 位参与者' : '$count guests';

  /// `3 yes · 2 maybe` / `3 人参加 · 2 人待定`。
  String calendarGuestSummary(int yes, int maybe) => _zh
      ? '$yes 人参加 · $maybe 人待定'
      : '$yes yes · $maybe maybe';

  String get calendarPrepTasks => _zh ? '会前任务' : 'Prep tasks';
  String get calendarPrepReview => _zh ? '审阅首页文案' : 'Review homepage copy';
  String get calendarPrepSlide => _zh ? '把时间轴那页发给 Maya' : 'Send timeline slide to Maya';

  // 事件详情
  String get calendarJoinZoom => _zh ? '加入 Zoom 会议' : 'Join with Zoom';
  String get calendarJoining => _zh ? '正在打开 Zoom…' : 'Opening Zoom…';
  String get calendarCopyLink => _zh ? '复制会议链接' : 'Copy meeting link';
  String get calendarLinkCopied => _zh ? '会议链接已复制' : 'Meeting link copied';
  String get calendarReminderOn => _zh ? '已开启提醒' : 'Reminder on';
  String get calendarReminderOff => _zh ? '已关闭提醒' : 'Reminder off';
  String get calendarEditEvent => _zh ? '编辑事件' : 'Edit event';
  String get calendarEventTitleLabel => _zh ? '标题' : 'Title';
  String get calendarEventDuration => _zh ? '时长' : 'Duration';
  String get calendarDeleteEvent => _zh ? '删除事件' : 'Delete event';
  String get calendarDeleteEventTitle => _zh ? '删除这个事件？' : 'Delete this event?';
  String get calendarDeleteEventBody => _zh
      ? '删除后无法恢复，会前任务与参与者也会一并移除。'
      : 'This cannot be undone. Prep tasks and guests will be removed too.';
  String get calendarEventDeleted => _zh ? '事件已删除' : 'Event deleted';
  String get calendarEventSaved => _zh ? '事件已更新' : 'Event updated';
  String get calendarNothingScheduled => _zh ? '这天还没有安排' : 'Nothing scheduled';

  // 待安排（E05）
  String get calendarUnscheduled => _zh ? '待安排' : 'Unscheduled';
  String get calendarDragHint => _zh ? '拖到空闲时段' : 'Drag onto a free slot';
  String get calendarDropHere => _zh ? '放这里' : 'Drop here';
  String get calendarSlotTaken => _zh ? '这个时段已被占用' : 'That slot is taken';
  String calendarScheduledAt(String time) =>
      _zh ? '已排到 $time' : 'Scheduled at $time';

  /// `2 quick tasks from yesterday` / `昨天遗留的 2 个快任务`。
  String calendarQuickTasks(int count) => _zh
      ? '昨天遗留的 $count 个快任务'
      : '$count quick tasks from yesterday';

  // 规划这一周（E06）
  String get calendarPlanTitle => _zh ? '规划下周' : 'Plan next week';
  String get calendarPlanThisWeek => _zh ? '规划这一周' : 'Plan this week';
  String get calendarWeekGlance => _zh ? '这一周的负载' : 'Your week at a glance';
  String calendarHoursPlanned(int minutes) => _zh
      ? '计划 ${calendarHours(minutes)}'
      : '${calendarHours(minutes)} planned';
  String calendarUsualPerDay(int minutes) => _zh
      ? '你通常每天 ${calendarHours(minutes)}'
      : '${calendarHours(minutes)} a day is your usual';
  String calendarHeavyInsight(DateTime day, int count, DateTime target) => _zh
      ? '${calendarWeekdayName(day)}偏重，把 $count 项任务挪到${calendarWeekdayName(target)}？'
      : '${calendarWeekdayName(day)} is heavy. Move $count tasks to '
            '${calendarWeekdayName(target)}?';
  String get calendarFix => _zh ? '调整' : 'Fix';
  String get calendarTopThree => _zh ? '本周前三' : 'Top 3 of the week';
  String get calendarLockIn => _zh ? '确定这周安排' : 'Lock in the week';
  String get calendarWeekLocked => _zh ? '本周安排已锁定' : 'Week locked in';
  String calendarTasksMoved(int count) =>
      _zh ? '已挪走 $count 项任务' : 'Moved $count tasks';
  String get calendarBalanced => _zh ? '这周的负载已经很均衡' : 'This week is already balanced';
}
