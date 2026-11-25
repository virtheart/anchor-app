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
          '打字或说出来，HostBox 会自动识别日期、时间和项目。',
          '把今天的重点和会议，排进你真正拥有的时间里。',
          '深度工作、每日习惯，还有让你坚持下去的连续记录。',
          '看看完成了什么、遗漏了什么，以及值得再试一次的事。',
          '带着清醒的头脑收尾，明天要做的第一步也已就绪。',
        ]
      : const <String>[
          'Type or say it. HostBox picks out the date, time and project for you.',
          'Your top 3 and your meetings, laid out around the time you really have',
          'Deep work sessions, daily habits and a streak that keeps you going.',
          'See what got done, what slipped, and what deserves another shot.',
          'Close the day with a clear head, with tomorrow already mapped out.',
        ];

  String get continueWithEmail =>
      _zh ? '通过邮箱或手机号继续' : 'Continue with email or phone';

  String get loginComingSoon => _zh
      ? '该登录方式即将开放，请先使用邮箱或手机号'
      : 'This sign-in method is coming soon. Use email or phone for now.';

  /// 品牌名：用于登录按钮、未关联提示和绑定说明。
  String providerName(LoginProvider provider) => switch (provider) {
    LoginProvider.apple => 'Apple',
    LoginProvider.wechat => _zh ? '微信' : 'WeChat',
    LoginProvider.xiaomi => _zh ? '小米' : 'Xiaomi',
    LoginProvider.alipay => _zh ? '支付宝' : 'Alipay',
    LoginProvider.douyin => _zh ? '抖音' : 'Douyin',
  };

  String oauthNotInstalled(LoginProvider provider) => _zh
      ? '请先安装${providerName(provider)} App 后再登录'
      : 'Install ${providerName(provider)} first to sign in.';

  String oauthCancelled(LoginProvider provider) => _zh
      ? '已取消${providerName(provider)}登录'
      : '${providerName(provider)} sign-in was cancelled.';

  String oauthUnsupported(LoginProvider provider) => _zh
      ? '当前设备或${providerName(provider)}账号版本不支持此登录方式'
      : '${providerName(provider)} sign-in is not supported on this device or account version.';

  String oauthFailed(LoginProvider provider) => _zh
      ? '${providerName(provider)}登录失败，请稍后再试'
      : '${providerName(provider)} sign-in failed. Please try again.';

  /// 第三方登录按钮文案。两个按钮左右各 175 宽，英文用短品牌名才放得下。
  String loginLabel(LoginProvider provider) => switch (provider) {
    LoginProvider.apple => _zh ? 'Apple 登录' : 'Apple',
    LoginProvider.wechat => _zh ? '微信登录' : 'WeChat',
    LoginProvider.xiaomi => _zh ? '小米登录' : 'Xiaomi',
    LoginProvider.alipay => _zh ? '支付宝登录' : 'Alipay',
    LoginProvider.douyin => _zh ? '抖音登录' : 'Douyin',
  };

  /// 三个入口并排时每个只有约 113 宽，只保留品牌名。
  String shortLoginLabel(LoginProvider provider) => switch (provider) {
    LoginProvider.apple => 'Apple',
    LoginProvider.wechat => _zh ? '微信' : 'WeChat',
    LoginProvider.xiaomi => _zh ? '小米' : 'Xiaomi',
    LoginProvider.alipay => _zh ? '支付宝' : 'Alipay',
    LoginProvider.douyin => _zh ? '抖音' : 'Douyin',
  };

  // ── 第三方账号未关联：底部选择 + 绑定现有账号 ─────────────────────────────

  String oauthAccountRequiredTitle(LoginProvider provider) => _zh
      ? '该${providerName(provider)}账号还未关联 HostBox'
      : 'This ${providerName(provider)} account is new to HostBox';

  String get oauthAccountRequiredBody => _zh
      ? '绑定已有账号，或直接注册一个新账号。'
      : 'Link it to an existing account, or create a new one.';

  String get oauthBindExisting => _zh ? '绑定现有账号' : 'Link existing account';

  String get oauthRegisterNew => _zh ? '注册新账号' : 'Create new account';

  String get oauthBindTitle => _zh ? '绑定账号' : 'Link account';

  /// 必须控制在一行内：内容区按 A05 的固定坐标排版，换行会压到输入框。
  String oauthBindDescription(LoginProvider provider) => _zh
      ? '验证后即可绑定该${providerName(provider)}账号。'
      : 'Verify to link this ${providerName(provider)} account.';

  String get brandLabel => _zh ? 'HostBox 品牌标志' : 'HostBox logo';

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
  // 产品逻辑：邮箱不存在会自动注册，所以 A05 Sign up 同时也是登录页；
  // A06 Log in（邮箱 / 手机号 + 密码）从 A05 的入口进入。

  String get flowCreateAccount => _zh ? '创建\n账号' : 'Create your\naccount';

  String get flowSetupDay => _zh ? '设置\n你的一天' : 'Set up\nyour day';

  String get closeLabel => _zh ? '关闭' : 'Close';

  String get skip => _zh ? '跳过' : 'Skip';
  String get taskDetailSkipOccurrence => _zh ? '跳过今天' : 'Skip today';

  String get continueLabel => _zh ? '继续' : 'Continue';

  /// 进度文案，例：Step 1 of 2 / 第 1 步，共 2 步。
  String step(int current, int total) =>
      _zh ? '第 $current 步，共 $total 步' : 'Step $current of $total';

  /// A05 / A07 的两段 ribbon；A08–A11 的五段 ribbon 见 [setupTabs]。
  List<String> get authTabs =>
      _zh ? const <String>['账号', '验证'] : const <String>['Account', 'Verify'];

  /// 引导流程：身份信息 + A08–A11 四个 Tab。
  List<String> get setupTabs => _zh
      ? const <String>['你', '专注', '时段', '日历', '提醒']
      : const <String>['You', 'Focus', 'Hours', 'Calendar', 'Reminders'];

  String get accountTitle => _zh ? '你的账号' : 'Your account';

  String get accountDescription => _zh
      ? '输入邮箱或手机号，我们会发送 6 位验证码。'
      : 'Enter your email or phone and we will send a 6-digit code.';

  String get accountHint => _zh ? '邮箱或手机号' : 'Email or phone';

  String get accountRequired => _zh ? '请输入邮箱或手机号' : 'Enter your email or phone';

  String get accountInvalid =>
      _zh ? '请输入有效的邮箱或手机号' : 'Enter a valid email or phone number';

  String get accountSubmitLabel => _zh ? '提交账号' : 'Submit';

  /// 登录标识输入阶段下方的切换入口：进 A06 用密码登录（老用户）。
  String get usePasswordInstead => _zh ? '改用密码登录' : 'Use password instead';

  String get verifyTitle => _zh ? '验证码' : 'Verify code';

  String get verifyDescription =>
      _zh ? '输入我们刚发给你的 6 位验证码。' : 'Enter the 6-digit code we just sent you.';

  String verifySentTo(String target) =>
      _zh ? '验证码已发送到 $target' : 'Code sent to $target';

  String get resendIn => _zh ? '重新发送' : 'Resend in';

  String get resendCode => _zh ? '重新发送验证码' : 'Resend code';

  String get codeResent => _zh ? '验证码已重新发送' : 'Code sent again';

  String get verifyInvalid => _zh ? '验证码不正确，请重试' : 'Incorrect code. Try again.';

  String get codeInputLabel => _zh ? '6 位验证码' : '6-digit code';

  String get sendCode => _zh ? '发送验证码' : 'Send code';

  String get sendingCode => _zh ? '正在发送…' : 'Sending…';

  String get requestFailed => _zh ? '网络异常，请稍后重试' : 'Network error. Try again.';

  String get codeTooShort => _zh ? '请输入 6 位验证码' : 'Enter the 6-digit code';

  // ── A06 Log in：邮箱 / 手机号 + 密码（从 A05 的入口进入） ────────────────────

  String get loginFlowLabel => _zh ? '欢迎\n回来' : 'Welcome\nback';

  String get loginTitle => _zh ? '登录' : 'Log in';

  String get loginDescription =>
      _zh ? '用注册时的邮箱或手机号登录。' : 'Use the email or phone you signed up with.';

  String get identifierHint => _zh ? '邮箱或手机号' : 'Email or phone';

  String get identifierRequired =>
      _zh ? '请输入邮箱或手机号' : 'Enter your email or phone';

  String get identifierInvalid =>
      _zh ? '请输入有效的邮箱或手机号' : 'Enter a valid email or phone number';

  String get passwordHint => _zh ? '密码' : 'Password';

  String get passwordRequired => _zh ? '请输入密码' : 'Enter your password';

  String get loginSubmitLabel => _zh ? '登录' : 'Log in';

  String get showPassword => _zh ? '显示密码' : 'Show password';

  String get hidePassword => _zh ? '隐藏密码' : 'Hide password';

  String get forgotPassword => _zh ? '忘记密码？' : 'Forgot password?';

  /// 设计稿 A06 底部是 Use Face ID；本机没有生物识别，改成回验证码登录的入口。
  String get useCodeInstead =>
      _zh ? '改用验证码登录' : 'Use verification code instead';

  String get resetPasswordTitle => _zh ? '重置密码' : 'Reset password';

  String get resetPasswordDescription => _zh
      ? '输入注册时的邮箱或手机号，我们会发送重置验证码。'
      : 'Enter the email or phone you signed up with and we will send a reset code.';

  String get resetPasswordSend => _zh ? '发送验证码' : 'Send code';

  String get resetCodeLabel => _zh ? '验证码' : 'Code';

  String get newPassword => _zh ? '新密码' : 'New password';

  String get confirmPassword => _zh ? '确认新密码' : 'Confirm new password';

  String get passwordsDoNotMatch =>
      _zh ? '两次输入的密码不一致' : 'Passwords do not match';

  String get resetPasswordSubmit => _zh ? '重置密码' : 'Reset password';

  String get resetPasswordDone =>
      _zh ? '密码已重置，请用新密码登录' : 'Password reset. Log in with your new password.';

  String get emailCodeChannel => _zh ? '邮箱验证码' : 'Email code';

  String get smsCodeChannel => _zh ? '短信验证码' : 'SMS code';

  String resetPasswordSent(String target) =>
      _zh ? '重置验证码已发送到 $target' : 'Reset code sent to $target';

  String get invalidCurrentPassword =>
      _zh ? '请输入当前密码' : 'Enter your current password';

  String get setPassword => _zh ? '设置登录密码' : 'Set password';

  String get changePassword => _zh ? '修改登录密码' : 'Change password';

  String get passwordNotSet => _zh ? '未设置' : 'Not set';

  String get passwordSet => _zh ? '已设置' : 'Set';

  String get currentPassword => _zh ? '当前密码' : 'Current password';

  String get passwordUpdated => _zh ? '密码已更新' : 'Password updated';

  String get passwordPolicyHint => _zh
      ? '密码要求由服务端策略控制；通常需 12 位以上并同时包含字母和数字。'
      : 'Password rules follow the server policy: usually 12+ characters with letters and digits.';

  // ── A08 You：昵称 / 年龄 / 性别 ──────────────────────────────────────────

  String get identityTitle => _zh ? '关于你' : 'About you';

  String get identityDescription => _zh
      ? '让我们知道怎么称呼你，并据此调整建议。'
      : 'Tell us how to address you and what fits you.';

  String get nicknameLabel => _zh ? '昵称' : 'Nickname';

  String get nicknameHint => _zh ? '2–24 个字符' : '2–24 characters';

  String get nicknameInvalid =>
      _zh ? '昵称需为 2–24 个字符' : 'Nickname must be 2–24 characters';

  String get ageLabel => _zh ? '年龄' : 'Age';

  String get ageHint => _zh ? '14–100' : '14–100';

  String get ageInvalid =>
      _zh ? '请输入 14–100 之间的年龄' : 'Enter an age from 14 to 100';

  String get genderLabel => _zh ? '性别' : 'Gender';

  String get genderRequired => _zh ? '请选择性别' : 'Select a gender';

  String get focusRequired =>
      _zh ? '请至少选择一个专注领域' : 'Pick at least one focus area';

  String get calendarComingSoon => _zh
      ? '日历连接即将开放，可先继续完成引导'
      : 'Calendar connections are coming soon. You can continue for now.';

  String get setupSaving => _zh ? '正在保存…' : 'Saving…';

  String get workHoursInvalid =>
      _zh ? '结束时间需晚于开始时间' : 'End time must be after start time';

  List<String> get genderOptions => _zh
      ? const <String>['男', '女', '其他', '不便透露']
      : const <String>['Male', 'Female', 'Other', 'Prefer not to say'];

  List<String> get genderCodes => const <String>[
    'male',
    'female',
    'other',
    'undisclosed',
  ];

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
      ? 'HostBox 会围绕你的会议安排计划。只读，不会修改日程。'
      : 'HostBox plans around your meetings. Read-only, it never edits events.';

  List<String> get calendarNames => _zh
      ? const <String>['手机日历', '邮箱日历', '订阅日历']
      : const <String>[
          'Phone calendar',
          'Email calendar',
          'Subscribed calendars',
        ];

  List<String> get calendarSubtitles => _zh
      ? const <String>['读取设备上的日程', '工作或个人', '从链接订阅的日历']
      : const <String>[
          'Read events on this device',
          'Work or personal',
          'Calendars from links',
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

  String greetingByHour(int hour) {
    if (_zh) {
      if (hour < 12) return '早上好';
      if (hour < 18) return '下午好';
      return '晚上好';
    }
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String todayGreetingFor(String name, int hour) {
    final String greeting = greetingByHour(hour);
    if (name.trim().isEmpty) return greeting;
    return _zh ? '$greeting，$name' : '$greeting, $name';
  }

  /// Ask 是 AI 入口的产品术语（同 `Top 3`），中文界面也保留英文，不做意译。
  String get askLabel => 'Ask';
  String get notificationsLabel => _zh ? '通知' : 'Notifications';
  String get addTaskLabel => _zh ? '添加任务' : 'Add task';

  String get yourDay => _zh ? '你的一天' : 'Your day';
  String get freeTimeSuffix => _zh ? '空档' : 'free';

  /// 「你的一天」的空档时长：`3 小时 20 分` / `3h 20m`。
  String dayRibbonFree(int minutes) {
    if (_zh) {
      final int h = minutes ~/ 60;
      final int m = minutes % 60;
      if (h == 0) return '$m 分钟';
      return m == 0 ? '$h 小时' : '$h 小时 $m 分';
    }
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m';
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  String dayRibbonMeeting(int count) =>
      _zh ? '$count 个会议' : (count == 1 ? '1 meeting' : '$count meetings');

  String dayRibbonFocus(int minutes) {
    if (_zh) {
      final int h = minutes ~/ 60;
      final int m = minutes % 60;
      if (h == 0) return '$m 分钟专注';
      return m == 0 ? '$h 小时专注' : '$h 小时 $m 分专注';
    }
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m focus';
    return m == 0 ? '${h}h focus' : '${h}h ${m}m focus';
  }

  String dayRibbonTasks(int count) =>
      _zh ? '$count 项任务' : (count == 1 ? '1 task' : '$count tasks');

  /// 时间条刻度：中文用 24 小时制，英文保留设计稿的 8 / 10 / 12 / 2。
  String dayRibbonHour(int hour) {
    if (_zh) return hour.toString().padLeft(2, '0');
    final int value = hour % 12 == 0 ? 12 : hour % 12;
    return '$value';
  }

  /// 刻度文字：整点只显示小时，带分钟时补全 `HH:mm`。
  String dayRibbonClock(TimeOfDay at) {
    if (at.minute == 0) return dayRibbonHour(at.hour);
    return '${dayRibbonHour(at.hour)}:${at.minute.toString().padLeft(2, '0')}';
  }

  String get topThreeLabel => _zh ? '当前焦点' : 'Daily focus';
  String get topThreeHint => _zh ? '决定今天走向的三件事' : 'that move the day';
  String get editLabel => _zh ? '编辑' : 'Edit';
  String get laterToday => _zh ? '今天稍后' : 'Later today';

  // Top 3：空态、选择弹窗与入选理由。
  String get topThreeEmptyTitle => _zh ? '今天还没定当前焦点' : 'No focus today';
  String get topThreeEmptyBody => _zh
      ? '先挑三件最影响今天的事。推荐只补空位，不会覆盖你手动选的。'
      : 'Pick the three that shape today. Suggestions only fill empty slots.';
  String get topThreeAdopt => _zh ? '采用推荐' : 'Use suggestions';
  String get topThreePick => _zh ? '自己挑选' : 'Choose manually';
  String get topThreeSheetTitle => _zh ? '设置当前焦点' : 'Set focus';
  String get topThreeSheetHint => _zh
      ? '最多三件；拖动手柄调整顺序，顺序就是今天的优先级。'
      : 'Up to three. Drag to reorder; order is today’s priority.';
  String get topThreeSelected => _zh ? '已选' : 'Selected';
  String get topThreeCandidates => _zh ? '候选任务' : 'Candidates';
  String get topThreeRecommended => _zh ? '推荐' : 'Suggested';
  String get topThreeNoCandidates => _zh
      ? '今天没有可推荐的任务，先去添加一件吧。'
      : 'Nothing to suggest today. Add a task first.';

  /// AI 注解：整体体检提示的小标题（提示本身是整句，来自服务端）。
  String get focusCheckup => _zh ? '整体体检' : 'Checkup';
  String get topThreeSave => _zh ? '保存' : 'Save';
  String get topThreeLimitReached =>
      _zh ? '最多只能选三件' : 'You can pick at most three';
  String get actionRemove => _zh ? '移除' : 'Remove';
  String get top3ReasonManual => _zh ? '手动选择' : 'Chosen manually';
  String get topThreeSaved => _zh ? '当前焦点已更新' : 'Focus updated';
  String get topThreeSaveFailed =>
      _zh ? '保存失败，请稍后重试' : 'Could not save. Try again.';
  String topThreeCount(int count) => _zh ? '已选 $count/3' : '$count/3 selected';
  String top3ReasonMissed(int days) => days == 1
      ? (_zh ? '昨日未完成' : 'Missed yesterday')
      : (_zh ? '$days 天未完成' : 'Missed $days days ago');
  String top3MissedBadge(int days) => days == 1
      ? (_zh ? '昨日未完成' : 'Missed yesterday')
      : (_zh ? '$days 天未完成' : 'Missed $days days ago');
  String top3ReasonOverdue(int days) =>
      _zh ? '逾期 $days 天' : '$days day${days == 1 ? '' : 's'} overdue';
  String top3ReasonTimed(String time) =>
      _zh ? '今天 $time 有安排' : 'Scheduled at $time';

  /// 入选理由里的时刻始终带分钟，避免出现「今天 15 有安排」。
  String top3Clock(TimeOfDay at) =>
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
  String top3ReasonPriority(int priority) =>
      _zh ? '今天到期 · P$priority' : 'Due today · P$priority';
  String get top3ReasonDueToday => _zh ? '今天到期' : 'Due today';
  String top3ReasonAdvanceIn(int days) =>
      _zh ? '$days 天后到期，可提前推进' : 'Due in $days days, can move up';
  String get top3ReasonAdvanceUnscheduled =>
      _zh ? '还没排期，可填进今天' : 'Unscheduled, fits today';
  String top3OverdueBadge(int days) =>
      _zh ? '已逾期 $days 天' : '$days day${days == 1 ? '' : 's'} overdue';

  /// B01 底部的未来 7 天预告。
  String get upcomingTitle => _zh ? '接下来' : 'Upcoming';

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
      ? '把想到的事都记下来。HostBox 会挑出最重要的三件，排进你的日历空档。'
      : 'Add what is on your mind. HostBox picks the top 3 and fits them around your calendar.';
  List<String> get emptySuggestions => _zh
      ? const <String>['规划这一周', '买日用品', '给妈妈打电话']
      : const <String>['Plan the week', 'Buy groceries', 'Call mom'];

  // B04：手势从 List 视图平移到 B01 的任务卡上。
  String get swipeHint =>
      _zh ? '左滑改期，右滑完成' : 'Swipe left to reschedule, right to finish';

  /// 断网横幅：说明改动会先留在本地，恢复后自动同步。
  String get offlineTitle => _zh ? '当前无网络连接' : 'You are offline';
  String get offlineBody => _zh
      ? '在这台设备上的改动会先保存，网络恢复后自动同步。'
      : 'Changes are saved here and sync when you reconnect.';
  String get offlineRetry => _zh ? '重试' : 'Retry';
  String get backOnline => _zh ? '网络已恢复' : 'Back online';
  String get backOnlineBody =>
      _zh ? '已重新连接，正在同步最新内容' : 'Reconnected. Syncing your latest changes.';

  /// 骨架屏底部那颗胶囊：说明还在等服务端。
  String get syncingToday => _zh ? '正在同步今天' : 'Syncing your day';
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
  String get retryLabel => _zh ? '重试' : 'Try again';

  // ── B03 早间简报（node 2009:574） ──────────────────────────────────────────

  String get briefTitle => _zh ? '早间简报' : 'Morning brief';
  String get briefStartWith => _zh ? '先从这里开始' : 'Start with';
  String get briefWhy => _zh
      ? '这是今天的首要任务，趁精力最好先推进它。'
      : 'This is today’s top priority. Move it while your energy is highest.';
  String briefHeadlineFor(int tasks, int overdue, int minutes) {
    if (_zh) {
      if (overdue > 0) return '今天有 $tasks 个任务，其中 $overdue 个超时未处理。';
      if (minutes > 0) return '今天有 $tasks 个任务，已专注 $minutes 分钟。';
      return '今天有 $tasks 个任务，按自己的节奏开始吧。';
    }
    if (overdue > 0) {
      return '$tasks tasks today, $overdue of them overdue.';
    }
    if (minutes > 0) {
      return '$tasks tasks today, $minutes min focused already.';
    }
    return '$tasks tasks today. Start at your own pace.';
  }

  String get briefOverdue => _zh ? '超时未处理' : 'Overdue';
  String get briefOverdueDetail =>
      _zh ? '从前几天顺延，尽快处理' : 'Slipped from earlier days';
  String get briefToday => _zh ? '今天' : 'Today';
  String briefTodayDetail(int remaining) =>
      _zh ? '还剩 $remaining 项未完成' : '$remaining still open';
  String get briefFocusStreak => _zh ? '专注连续记录' : 'Focus streak';
  String briefFocusStreakDetail(int days) => days > 0
      ? (_zh ? '$days 天。今天也保持住。' : '$days days. Keep it going today.')
      : (_zh ? '今天完成第一次专注就会开始' : 'Finish a focus session to start');

  // ── Today 场景入口 ────────────────────────────────────────────────────────

  String get todayBriefEntry => _zh ? '早间简报' : 'Morning brief';
  String briefEntryOverdue(int overdue) =>
      _zh ? '未处理 $overdue 项' : '$overdue overdue';
  String briefEntryRemaining(int remaining) =>
      _zh ? '今天还剩 $remaining 项' : '$remaining left today';
  String briefEntrySubtitle(int overdue, int remaining) =>
      '${briefEntryOverdue(overdue)} · ${briefEntryRemaining(remaining)}';
  String get todayOverdueEntry => _zh ? '有任务超时未处理' : 'Tasks overdue';
  String get todayOverdueSubtitle =>
      _zh ? '把它们挪到别的日子' : 'Move them to another day';
  String get todayEveningEntry => _zh ? '晚间回顾' : 'Evening review';
  String get todayEveningSubtitle =>
      _zh ? '收个尾，顺便安排明天' : 'Close the day and line up tomorrow';
  String get todayAllDoneEntry => _zh ? '今天的任务完成了' : 'All done for today';
  String get todayAllDoneSubtitle =>
      _zh ? '开始晚间回顾，收个尾' : 'Start your evening review';

  // ── B05 逾期重排 sheet（node 2010:551） ───────────────────────────────────

  String overdueTitle(int n) => _zh
      ? '$n 项任务超时未处理'
      : (n == 1 ? '1 task is overdue' : '$n tasks are overdue');
  String get overdueSubtitle => _zh
      ? '把它们排进接下来的一天，别让清单越拖越长。'
      : 'Fit them into an upcoming day before the list grows.';
  String get overdueYesterday => _zh ? '昨天' : 'Yesterday';
  String overdueDaysLate(int days) => _zh
      ? (days <= 1 ? '昨天' : '$days 天前')
      : (days <= 1 ? 'Yesterday' : '$days days ago');
  String get overdueMoveTo => _zh ? '移到' : 'Move to';
  String get overdueWeekend => _zh ? '本周末' : 'This weekend';
  String get overduePickDate => _zh ? '选择日期' : 'Pick a date';
  String get overdueNotNow => _zh ? '暂不' : 'Not now';
  String overdueMove(int n) => _zh ? '把 $n 项移到今天' : 'Move $n to today';
  String overdueMoveToDate(int n, String label) =>
      _zh ? '把 $n 项移到$label' : 'Move $n to $label';
  String overdueMoved(int n, String label) =>
      _zh ? '已把 $n 项移到$label' : 'Moved $n to $label';
  String minutes(int n) => _zh ? '$n 分钟' : '$n min';

  // ── B07 全部完成（node 2010:913） ─────────────────────────────────────────

  String allDoneTitle(int n) => _zh ? '全部 $n 项完成。' : 'All $n done.';
  String get allDoneSubtitle => _zh
      ? '清单已经清空。可以收尾，也可以安排明天。'
      : 'Your list is clear. Close the day or line up tomorrow.';
  String get focusLabel => _zh ? '专注' : 'Focus';
  String get streakDays => _zh ? '连续 · 天' : 'Streak · days';
  String tomorrowHas(int n) => _zh ? '明天有 $n 个任务' : 'Tomorrow has $n tasks';
  String tomorrowFirstTask(String title) =>
      _zh ? '第一项：$title' : 'First up: $title';
  String get tomorrowNothing => _zh ? '明天还没有安排' : 'Nothing planned yet';
  String get startEveningReview => _zh ? '开始晚间回顾' : 'Start evening review';
  String get planTomorrow => _zh ? '安排明天' : 'Plan tomorrow';

  // ── B08 晚间回顾（node 2010:1059） ────────────────────────────────────────
  // 设计稿只画了 3 段进度条里的第 1 步；Step 2 / 3 是同一套 token 的延展。

  String get eveningReviewTitle => _zh ? '晚间回顾' : 'Evening review';
  String get feelTitle => _zh ? '今天感觉怎么样？' : 'How did today feel?';
  List<String> get feelOptions => _zh
      ? const <String>['糟糕', '还行', '不错', '很棒']
      : const <String>['Rough', 'Okay', 'Good', 'Great'];
  String get winsLabel => _zh ? '成果' : 'Wins';
  String doneCount(int n) => _zh ? '$n 项完成' : '$n done';
  String get carryLabel => _zh ? '顺延到明天' : 'Carry to tomorrow';
  String leftCount(int n) => _zh ? '还剩 $n 项' : '$n left';
  String get backLabel => _zh ? '返回' : 'Back';

  /// 根页面误触返回：第一次只提示，短时间内再滑一次才真正退出。
  String get exitConfirm => _zh ? '再滑一次退出应用' : 'Swipe back again to exit';
  String get nextTomorrowLabel => _zh ? '下一步：明天' : 'Next: tomorrow';
  String get eveningNothingDone =>
      _zh ? '今天还没有完成的任务' : 'Nothing finished today yet';
  String get eveningNothingCarry =>
      _zh ? '今天没有未完成的任务' : 'Everything is wrapped up';
  String get eveningSaved => _zh ? '明天已安排好' : 'Tomorrow is set';

  // Step 2 / 3：设计稿缺页，按同一设计语言补全。
  String get tomorrowTitle => _zh ? '明天先做什么？' : 'What comes first tomorrow?';
  String get tomorrowHint =>
      _zh ? '挑出最想先完成的三件。' : 'Pick the three you want to start with.';
  String get nextWrapUpLabel => _zh ? '下一步：收尾' : 'Next: wrap up';
  String get wrapTitle => _zh ? '今天就到这里。' : "That's a wrap for today.";
  String wrapSubtitleFor(int tasks, String? first) {
    if (first == null) {
      return _zh
          ? '明天还没有安排，可以现在加几件。'
          : 'Tomorrow is open. Add a few tasks if you like.';
    }
    return _zh
        ? '明天有 $tasks 个任务，第一项是「$first」。'
        : 'Tomorrow has $tasks tasks. First up: $first.';
  }

  String get closeDayLabel => _zh ? '收尾今天' : 'Close the day';

  // ── M · States（M02 网络异常，node 2008:14） ──────────────────────────────

  String get networkErrorTitle =>
      _zh ? '网络异常，请稍后重试' : 'Network error. Try again.';
  String get networkErrorDescription => _zh
      ? '没能连上服务器。检查网络后再试一次。'
      : 'Could not reach the server. Check your connection and try again.';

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
    // 提醒音：'' / 'silent' / 内置铃声的规范值。
    '' => _zh ? '系统默认' : 'System default',
    'silent' => _zh ? '静音' : 'Silent',
    'chime' => _zh ? '清脆铃音' : 'Chime',
    'soft' => _zh ? '柔和提示' : 'Soft tone',
    'bright' => _zh ? '明亮提醒' : 'Bright',
    'deep' => _zh ? '低音钟声' : 'Deep bell',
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
  String get profileTasksDone => _zh ? '完成任务' : 'Tasks done';
  String get profileDayStreak => _zh ? '连续天数' : 'Day streak';
  String get profileFocus => _zh ? '专注' : 'Focus';
  String get proPlanName => 'HostBox Pro';
  String get proBenefits => _zh
      ? '一次买断，永久解锁全部非 AI 功能'
      : 'One-time purchase, every non-AI feature forever';
  String get proTryFree => _zh ? '兑换 Pro' : 'Redeem';
  String get proManage => _zh ? '管理' : 'Manage';
  String get profilePlanning => _zh ? '规划' : 'Planning';
  String get profilePlanningSub =>
      _zh ? '工作时间、早间简报' : 'Work hours, morning brief';
  String get profileGoals => _zh ? '目标' : 'Goals';
  String get profileGoalsSub => _zh ? '今日焦点、每周目标' : 'Focus, weekly goals';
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
  String get settingWorkHoursInvalid =>
      _zh ? '下班时间需晚于上班时间' : 'End time must be after start time';
  String get settingAppearance => _zh ? '外观' : 'Appearance';
  String get settingNotifications => notificationsLabel;
  String get settingCalendarSync => _zh ? '日历同步' : 'Calendar sync';
  String get settingCalendarSyncSub =>
      _zh ? '把已排期的任务写入手机日历' : 'Add scheduled tasks to your phone calendar';

  // ── 设备日历同步 ───────────────────────────────────────────────────────────
  String get calendarSyncTitle => _zh ? '日历同步' : 'Calendar sync';
  String get calendarSyncIntro => _zh
      ? '开启后，HostBox 会把已排期的未完成任务写进手机日历里的「HostBox」日历。完成、改期或删除任务时，对应日程会跟着更新。'
      : 'When on, HostBox writes scheduled open tasks into an “HostBox” calendar on this device. Completing, rescheduling or deleting a task updates its event.';
  String get calendarSyncEnable => _zh ? '开启同步' : 'Turn on sync';
  String get calendarSyncDisable => _zh ? '关闭同步' : 'Turn off sync';
  String get calendarSyncDisableNote => _zh
      ? '关闭后会移除已写入手机日历的 HostBox 日程。'
      : 'Turning this off removes the HostBox events written to your calendar.';
  String get calendarSyncNow => _zh ? '立即同步' : 'Sync now';
  String get calendarSyncNever => _zh ? '尚未同步' : 'Not synced yet';
  String get calendarSyncLast => _zh ? '上次同步' : 'Last synced';
  String get calendarSyncPermissionDenied => _zh
      ? '未获得日历权限。请在系统设置里允许 HostBox 访问日历后再试。'
      : 'Calendar access wasn’t granted. Allow it in system settings and try again.';
  String get calendarSyncOpenSettings => _zh ? '前往系统设置' : 'Open settings';
  String get calendarSyncFailed =>
      _zh ? '同步失败，请稍后重试' : 'Sync failed. Try again later.';
  String get calendarSyncUnsupported =>
      _zh ? '当前设备不支持日历同步' : 'Calendar sync isn’t available on this device';
  String get calendarSyncTasksCount => _zh ? '个日程已同步' : 'events synced';
  String calendarSyncSummary(int created, int updated, int removed) => _zh
      ? '新增 $created · 更新 $updated · 移除 $removed'
      : '$created added · $updated updated · $removed removed';

  /// L02 最下面的退出登录：确认后清掉本地 token，回到 A01 → A02。
  String get signOutLabel => _zh ? '退出登录' : 'Log out';
  String get signOutConfirmTitle => _zh ? '要退出登录吗？' : 'Log out?';
  String get signOutConfirmDescription => _zh
      ? '退出后需要用邮箱或手机号的验证码或密码重新登录。'
      : 'You\'ll need to log in again with an email or phone code or password.';
  String get signOutConfirmPrimary => signOutLabel;

  // ── 安全中心 ───────────────────────────────────────────────────────────────
  String get settingsAccount => _zh ? '账号与安全' : 'ACCOUNT & SECURITY';
  String get securityCenter => _zh ? '安全中心' : 'Security center';
  String get securityCenterSub =>
      _zh ? '个人信息、密保手机与登录密码' : 'Personal info, recovery phone and password';
  String get personalInfo => _zh ? '个人信息' : 'Personal info';
  String get personalInfoSub =>
      _zh ? '昵称、邮箱与注册时间' : 'Name, email and sign-up date';
  String get securityPhone => _zh ? '密保手机' : 'Recovery phone';
  String get securityPhoneSub =>
      _zh ? '用于登录验证与找回账号' : 'Used for verification and account recovery';
  String get securityEmail => _zh ? '绑定邮箱' : 'Email';
  String get securityEmailSub =>
      _zh ? '用于登录验证与找回账号' : 'Used for verification and account recovery';
  String get securityPasswordSub =>
      _zh ? '用于邮箱 / 手机号密码登录' : 'Used for email / phone password sign-in';
  String get securityPhoneCurrent => _zh ? '当前绑定' : 'Current number';
  String get securityEmailCurrent => _zh ? '当前绑定' : 'Current email';
  String get securityChange => _zh ? '更换' : 'Change';
  String get securityPhoneNote => _zh
      ? '更换后旧号码立即失效，其他设备上的登录状态会被退出。'
      : 'The old number stops working right away and other devices are signed out.';
  String get securityEmailNote => _zh
      ? '更换后旧邮箱立即失效，其他设备上的登录状态会被退出。'
      : 'The old email stops working right away and other devices are signed out.';
  String get securityContactNewPhone => _zh ? '新手机号' : 'New phone number';
  String get securityContactNewEmail => _zh ? '新邮箱' : 'New email';
  String get securityContactRequired =>
      _zh ? '请输入新的绑定信息' : 'Enter the new contact';
  String resendCountdown(int seconds) =>
      _zh ? '$seconds 秒后重发' : 'Resend in ${seconds}s';
  String get securityContactSave => _zh ? '保存' : 'Save';
  String get securityContactUpdated => _zh ? '绑定已更新' : 'Updated';
  String get securityDevices => _zh ? '登录设备' : 'Signed-in devices';
  String get securityDevicesSub =>
      _zh ? '查看并退出其他设备' : 'Review and sign out other devices';

  // ── 互联登录 ───────────────────────────────────────────────────────────────
  String get linkedAccounts => _zh ? '互联登录' : 'Linked accounts';
  String get linkedAccountsSub =>
      _zh ? '微信、支付宝、抖音的绑定与解绑' : 'Link or unlink WeChat, Alipay and Douyin';
  String get linkedAccountsSection => _zh ? '第三方账号' : 'THIRD-PARTY ACCOUNTS';
  String get linkedAccountsNote => _zh
      ? '每个渠道只能绑定一个账号，换绑需先解绑；解绑后将不能用该账号登录。'
      : 'One account per provider. Unlink first to switch, and you won’t be able to sign in with it afterwards.';
  String get linkedBind => _zh ? '绑定' : 'Link';
  String get linkedUnbind => _zh ? '解绑' : 'Unlink';
  String get linkedUnavailable => _zh ? '暂未开放' : 'Unavailable';
  String get linkedUnavailableNote =>
      _zh ? '该渠道暂未开放绑定' : 'Linking isn’t available right now';
  String linkedAccountsHint(String label) =>
      _zh ? '未绑定，点击绑定$label' : 'Not linked. Tap to link $label';
  String linkedAccountDefaultName(String label) =>
      _zh ? '已绑定$label账号' : 'Linked $label account';
  String linkedBoundAt(DateTime at) {
    final DateTime local = at.toLocal();
    final String date = '${local.year}/${local.month}/${local.day}';
    return _zh ? '绑定于 $date' : 'Linked $date';
  }

  String linkedBindDone(String label) => _zh ? '已绑定$label' : '$label linked';
  String linkedUnbindTitle(String label) =>
      _zh ? '解绑$label？' : 'Unlink $label?';
  String linkedUnbindBody(String label) => _zh
      ? '解绑后需要重新授权才能再用$label登录，账号本身不受影响。'
      : 'You’ll need to authorize again to sign in with $label. Your account itself is unaffected.';
  String linkedUnbindDone(String label) =>
      _zh ? '已解绑$label' : '$label unlinked';
  String get securityDevicesEmpty =>
      _zh ? '暂无其他登录设备' : 'No other signed-in devices';
  String get securityCurrentDevice => _zh ? '本机' : 'This device';
  String get securityUnknownDevice => _zh ? '未知设备' : 'Unknown device';
  String get securityRevoke => _zh ? '退出' : 'Sign out';
  String get securityRevokeOthers => _zh ? '退出其他设备' : 'Sign out other devices';
  String get securityRevokeConfirmTitle =>
      _zh ? '退出其他设备？' : 'Sign out other devices?';
  String get securityRevokeConfirmDescription => _zh
      ? '其他设备需要重新登录，本机保持登录。'
      : 'Other devices will need to log in again. This device stays signed in.';
  String get securityRevokeDone => _zh ? '已退出其他设备' : 'Other devices signed out';
  String get securityExportData => _zh ? '导出我的数据' : 'Export my data';
  String get securityExportDataSub =>
      _zh ? '下载账号与任务数据 JSON' : 'Download account and task data as JSON';
  String get securityExportFailed =>
      _zh ? '导出失败，请稍后重试' : 'Export failed. Try again.';
  String get securityDeleteSub =>
      _zh ? '永久删除账号与全部数据' : 'Permanently delete the account and all data';
  String get securityDeleteWarning => _zh
      ? '账号、任务、习惯、专注记录与项目数据都会被永久删除，无法恢复。'
      : 'Your account, tasks, habits, focus history and projects are permanently deleted.';
  String get securityDeletePasswordLabel =>
      _zh ? '输入登录密码确认' : 'Enter your password';
  String get securityDeleteSendCode => _zh ? '发送验证码确认' : 'Send a code';
  String get securityDeleteFailed => _zh
      ? '注销失败，请检查验证信息'
      : 'Could not delete the account. Check your credentials.';

  String deviceLastSeen(DateTime at) {
    final DateTime local = at.toLocal();
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    return _zh
        ? '最近活跃 ${local.month}/${local.day} $hh:$mm'
        : 'Last active ${local.month}/${local.day} $hh:$mm';
  }

  String get personalName => _zh ? '昵称' : 'Name';
  String get personalEmail => _zh ? '邮箱' : 'Email';
  String get personalSignUp => _zh ? '注册时间' : 'Signed up';
  String get personalInfoNote => _zh
      ? '这些资料来自你的 HostBox 账号。'
      : 'These details come from your HostBox account.';
  String get avatarChangeTitle => _zh ? '更换头像' : 'Change photo';
  String get avatarFromGallery => _zh ? '从相册选择' : 'Choose from library';
  String get avatarFromCamera => _zh ? '拍照' : 'Take a photo';
  String get avatarCropTitle => _zh ? '调整头像' : 'Adjust photo';
  String get avatarCropConfirm => _zh ? '使用' : 'Use';
  String get avatarCropHint =>
      _zh ? '双指缩放、拖动调整位置' : 'Pinch to zoom, drag to reposition';
  String get profileNameEditTitle => _zh ? '修改昵称' : 'Edit name';
  String get profileNameHint => _zh ? '2-24 个字符' : '2-24 characters';
  String get profileNameEmpty => _zh ? '昵称不能为空' : 'Name cannot be empty';
  String get profileNameTooLong =>
      _zh ? '昵称最多 24 个字符' : 'Name can be at most 24 characters';
  String get profileNameSaved => _zh ? '昵称已更新' : 'Name updated';
  String get avatarUploading => _zh ? '头像上传中…' : 'Uploading photo…';
  String get avatarUploaded => _zh ? '头像已更新' : 'Photo updated';
  String get avatarUploadFailed =>
      _zh ? '头像上传失败，请重试' : 'Could not upload your photo. Please try again.';
  String get avatarPending => _zh
      ? '头像已提交审核，通过后自动生效'
      : 'Photo submitted for review. It goes live once approved.';
  String get profileNamePending => _zh
      ? '昵称已提交审核，通过后自动生效'
      : 'Name submitted for review. It goes live once approved.';
  String get moderationPending => _zh ? '审核中' : 'Under review';
  String get avatarQuotaExhausted =>
      _zh ? '本月头像修改次数已用完' : 'You have used all photo changes for this month';
  String avatarQuotaLeft(int remaining) =>
      _zh ? '本月还可修改 $remaining 次' : '$remaining photo changes left this month';
  String get avatarUnderReview => _zh
      ? '新头像审核中，通过后自动替换'
      : 'New photo is under review. Your current photo stays visible.';
  String get nameUnderReview => _zh
      ? '新昵称审核中，通过后自动替换'
      : 'New name is under review. It goes live once approved.';
  String get reviewInManual =>
      _zh ? '人工审核中，可能需要较长时间' : 'Under manual review — this can take a while.';
  String get accountNotBound => _zh ? '未绑定' : 'Not linked';

  String signedUpDate(DateTime date) {
    final DateTime local = date.toLocal();
    if (_zh) return '${local.year} 年 ${local.month} 月';
    const List<String> months = <String>[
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
    return '${months[local.month - 1]} ${local.year}';
  }

  /// 注销账号：不可恢复的破坏性操作，和退出登录分开放在安全中心。
  String get deleteAccount => _zh ? '注销账号' : 'Delete account';
  String get deleteAccountConfirmTitle =>
      _zh ? '确定注销账号？' : 'Delete your account?';
  String get deleteAccountConfirmDescription => _zh
      ? '账号与全部数据将被永久删除，无法恢复。'
      : 'Your account and all data will be permanently deleted. This can\'t be undone.';
  String get deleteAccountPrimary => _zh ? '注销账号' : 'Delete';

  // ── 关于与支持 ─────────────────────────────────────────────────────────────
  String get appName => _zh ? 'HostBox' : 'HostBox';
  String get settingsAbout => _zh ? '关于与支持' : 'ABOUT & SUPPORT';
  String get privacySettings => _zh ? '隐私设置' : 'Privacy settings';
  String get feedbackLabel => _zh ? '意见反馈' : 'Send feedback';
  String get aboutAnchor => _zh ? '关于 HostBox' : 'About HostBox';
  String get aboutAnchorSub => _zh ? '版本 1.0.0' : 'Version 1.0.0';
  String get aboutTagline => _zh ? '更少计划，更多完成。' : 'Plan less. Finish more.';
  String get aboutVersionLabel => _zh ? '版本' : 'Version';
  String get aboutCopyright => _zh ? '© 2026 HostBox' : '© 2026 HostBox';
  String get privacyPolicyLabel => _zh ? '隐私政策' : 'Privacy policy';
  String get termsLabel => _zh ? '用户协议' : 'Terms of service';

  String get privacyPersonalized => _zh ? '个性化推荐' : 'Personalised suggestions';
  String get privacyPersonalizedSub => _zh
      ? '根据使用习惯推荐任务与洞察'
      : 'Task and insight suggestions based on your usage';
  String get privacyAnalytics => _zh ? '使用数据改善体验' : 'Usage analytics';
  String get privacyAnalyticsSub => _zh
      ? '发送匿名使用统计，不包含任务内容'
      : 'Anonymous usage statistics, never your task content';
  String get privacyNote => _zh
      ? '关闭后不影响记录、日程与专注等基础功能。'
      : 'Turning these off won\'t affect tasks, calendar or focus.';

  String get feedbackHint =>
      _zh ? '告诉我们哪里可以做得更好…' : 'Tell us what could be better…';
  String get feedbackContactHint => _zh ? '联系方式（可选）' : 'Contact (optional)';
  String get feedbackSubmit => _zh ? '提交反馈' : 'Send feedback';
  String get feedbackRequired =>
      _zh ? '请先写点内容' : 'Please write something first';
  String get feedbackSent =>
      _zh ? '感谢反馈，我们会尽快处理' : 'Thanks — we\'ve received your feedback';
  String get feedbackCategoryBug => _zh ? '问题' : 'Bug';
  String get feedbackCategoryIdea => _zh ? '建议' : 'Idea';
  String get feedbackCategoryOther => _zh ? '其他' : 'Other';
  String get feedbackRecent => _zh ? '最近反馈' : 'Recent feedback';
  String get feedbackReply => _zh ? '官方回复' : 'Reply from HostBox';
  String get feedbackStatusOpen => _zh ? '待处理' : 'Open';
  String get feedbackStatusInProgress => _zh ? '处理中' : 'In progress';
  String get feedbackStatusResolved => _zh ? '已解决' : 'Resolved';
  String get feedbackStatusClosed => _zh ? '已关闭' : 'Closed';

  String feedbackCategoryLabel(String category) => switch (category) {
    'bug' => feedbackCategoryBug,
    'idea' => feedbackCategoryIdea,
    _ => feedbackCategoryOther,
  };

  String feedbackStatusLabel(String status) => switch (status) {
    'in_progress' => feedbackStatusInProgress,
    'resolved' => feedbackStatusResolved,
    'closed' => feedbackStatusClosed,
    _ => feedbackStatusOpen,
  };

  String get legalUpdated =>
      _zh ? '更新日期：2026 年 11 月 16 日' : 'Last updated: November 16, 2026';

  /// 138****8000：页面上不显示完整密保手机。
  String maskPhone(String phone) {
    final String digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) return phone;
    return '${digits.substring(0, 3)}****${digits.substring(digits.length - 4)}';
  }

  /// ri***@gmail.com：邮箱页同样不显示完整地址。
  String maskEmail(String email) {
    final int at = email.indexOf('@');
    if (at <= 0) return email;
    final String head = email.substring(0, at);
    final String visible = head.length <= 2
        ? head.substring(0, 1)
        : head.substring(0, 2);
    return '$visible***${email.substring(at)}';
  }

  /// L02 的「语言」行 + 底部抽屉（iOS 风格：第一项是自动跟随系统）。
  String get settingLanguage => _zh ? '语言' : 'Language';
  String get languageAuto => _zh ? '自动' : 'Auto';
  String get languageAutoSub => _zh ? '跟随系统语言' : 'Match your system language';
  String get settingThemeSystem => _zh ? '跟随系统' : 'System';
  String get settingThemeLight => _zh ? '浅色' : 'Light';
  String get settingThemeDark => _zh ? '深色' : 'Dark';

  /// L02 的 Appearance 右侧当前值（System / Light / Dark）。
  String themeValueLabel(String key) => optionLabel(key);
  String get workHoursStartTitle => _zh ? '开始时间' : 'Work hours · Start';
  String get workHoursEndTitle => _zh ? '结束时间' : 'Work hours · End';

  // ── L03 Appearance ─────────────────────────────────────────────────────────
  String get appearanceTheme => _zh ? '主题' : 'Theme';
  String get appearanceLight => _zh ? '浅色' : 'Light';
  String get appearanceDark => _zh ? '深色' : 'Dark';
  String get appearanceAuto => _zh ? '自动' : 'Auto';
  String get appearanceAppIcon => _zh ? '应用图标' : 'App icon';
  String get appearanceAnchorIcon => 'HostBox';
  String get appearanceShowCompleted =>
      _zh ? '显示已完成任务' : 'Show completed tasks';

  // ── L04 Notification settings ─────────────────────────────────────────────
  String get notificationsReminders => _zh ? '提醒' : 'REMINDERS';
  String get notificationsPeople => _zh ? '协作' : 'PEOPLE';
  String get notificationsQuiet => _zh ? '免打扰' : 'QUIET HOURS';
  String get notificationsSystem => _zh ? '系统' : 'SYSTEM';
  String get notifTaskReminders => _zh ? '任务提醒' : 'Task reminders';
  String get notifTaskRemindersSub =>
      _zh ? '默认提前 10 分钟' : '10 min before by default';
  String get notifBackgroundReminder =>
      _zh ? '后台提醒（自启动）' : 'Background reminders';
  String get notifBackgroundReminderSub => _zh
      ? '关闭后退出 App 不再由闹钟拉起提醒；开启即表示你同意这种自启动行为'
      : 'When off, alarms will not wake the app after you exit. Turning it on gives explicit consent.';
  String get notifHabitReminders => _zh ? '习惯提醒' : 'Habit reminders';
  String get notifHabitRemindersSub =>
      _zh ? '按每个习惯设定的时间提醒' : 'At each habit’s scheduled time';
  String get notifProjectActivity => _zh ? '项目动态' : 'Project activity';
  String get notifProjectActivitySub =>
      _zh ? '邀请、指派与成员变动' : 'Invites, assignments and membership';
  String notifMorningBriefSub(TimeOfDay value) =>
      _zh ? '工作日 ${time(value)}' : '${time(value)} on weekdays';
  String get notifMentions => _zh ? '提及我' : 'Mentions';
  String get notifAssignedToMe => _zh ? '分配给我' : 'Assigned to me';
  String get notifComments => _zh ? '我任务的评论' : 'Comments on my tasks';
  String get notifQuietHours => _zh ? '免打扰时段' : 'Quiet hours';
  String get notifQuietHoursRange => _zh ? '22:00 - 8:00' : '10 PM - 8 AM';
  String get notifLocalReminderBody => _zh ? '该做这件事了' : 'Time for this task';
  String get notifLocalHabitBody => _zh ? '该打卡了' : 'Time to check in';
  String get notifPermissionDenied => _zh
      ? '通知权限未开启，请到系统设置里允许 HostBox 发送通知'
      : 'Notifications are off. Allow them in system settings to get reminders.';
  String get notifSound => _zh ? '提醒音' : 'Reminder sound';
  String get notifSoundSub => _zh ? '到点时播放的声音' : 'Plays when a reminder fires';
  String get notifSoundPickerTitle => _zh ? '选择提醒音' : 'Reminder sound';

  // ── Android 后台自启动合规引导 ─────────────────────────────────────────────
  String get backgroundGuideSheetTitle =>
      _zh ? '后台提醒设置' : 'Background reminders';
  String get backgroundGuideSheetDesc => _zh
      ? '以下设置由手机系统管理，需要你手动确认。'
      : 'These settings are managed by your phone. You confirm each change yourself.';
  String get backgroundGuideAutostart => _zh ? '允许自启动' : 'Allow autostart';
  String get backgroundGuideAutostartSub =>
      _zh ? '打开系统的自启动管理页面' : 'Open your phone’s autostart manager';
  String get backgroundGuideAutostartFallbackSub => _zh
      ? '在应用信息 → 电池 / 权限中允许后台活动'
      : 'Allow background activity in App info → Battery / Permissions';
  String get backgroundGuideAutostartOn => _zh ? '已允许自启动' : 'Autostart allowed';
  String get backgroundGuideBattery =>
      _zh ? '关闭电池优化' : 'Turn off battery optimization';
  String get backgroundGuideBatteryOn => _zh ? '已允许后台运行' : 'Allowed';
  String get backgroundGuideBatteryOff =>
      _zh ? '避免提醒被系统冻结' : 'Keeps reminders from being frozen';
  String get backgroundGuideOpenFailed => _zh
      ? '无法打开系统设置，请手动到应用信息里修改'
      : 'Could not open system settings. Please change it in App info.';
  String get backgroundGuideDone => _zh ? '完成' : 'Done';
  String get settingsBackgroundRow => _zh ? '后台运行设置' : 'Background settings';
  String get settingsBackgroundRowSub =>
      _zh ? '自启动与电池优化' : 'Autostart and battery optimization';
  String get permissionNotifRow => _zh ? '通知权限' : 'Notification permission';
  String get permissionNotifSub =>
      _zh ? '允许 HostBox 发送提醒' : 'Allow HostBox to send reminders';
  String get permissionGuideEntryTitle =>
      _zh ? '后台提醒权限未设置' : 'Reminder permissions need attention';
  String get permissionGuideEntrySub =>
      _zh ? '点按开启，到点才能全屏提醒你' : 'Tap to allow full-screen reminders when due';

  // ── Android 全屏提醒 ───────────────────────────────────────────────────────
  String get settingsFullScreenRow => _zh ? '全屏提醒' : 'Full-screen reminders';
  String get settingsFullScreenOnSub => _zh
      ? '到点优先全屏，系统不允许时降级为通知'
      : 'Full screen when due, falls back to a notification';
  String get settingsFullScreenDeniedSub =>
      _zh ? '需要在系统设置中允许' : 'Allow it in system settings';
  String get settingsFullScreenAllowRow =>
      _zh ? '允许全屏提醒' : 'Allow full-screen reminders';
  String get settingsFullScreenAllowSub =>
      _zh ? 'Android 14 及更高版本需要单独授权' : 'Required on Android 14 and later';
  String get fullScreenGuideTitle => _zh ? '全屏提醒' : 'Full-screen reminders';
  String get fullScreenGuideDesc => _zh
      ? '允许后，任务到点会直接点亮屏幕并全屏展示，方便像接电话一样处理。这个权限由系统设置管理，需要你手动允许，App 不会自动修改。'
      : 'When allowed, a due reminder wakes the screen and opens full screen, so you can act on it like a call. Android manages this permission, so you allow it yourself; the app never changes it.';
  String get fullScreenGuideAllowed => _zh ? '已允许' : 'Allowed';
  String get overlayGuideRow => _zh ? '允许在其他应用上层显示' : 'Display over other apps';
  String get overlayGuideSub => _zh
      ? '解锁或在其他 App 里时，也能直接弹出提醒页'
      : 'Open the reminder page even when the phone is unlocked or in another app';
  String get fullScreenTestAction =>
      _zh ? '发送测试提醒（1 分钟后）' : 'Send test reminder (in 1 minute)';
  String get fullScreenTestTitle =>
      _zh ? '这是一条测试提醒' : 'This is a test reminder';
  String get fullScreenTestBody => _zh
      ? '页面自动弹出，说明全屏提醒已生效'
      : 'If this page opens by itself, full-screen reminders work';
  String get fullScreenTestScheduled => _zh
      ? '已安排 1 分钟后提醒，请回到桌面或打开其他 App 等待'
      : 'Test reminder set for 1 minute. Go to the home screen or another app and wait.';
  String get fullScreenTestFailed => _zh
      ? '测试提醒发送失败，请先检查通知权限'
      : 'Could not schedule the test reminder. Check notification permission first.';
  String get exactAlarmGuideRow => _zh ? '允许准时提醒' : 'Allow precise reminders';
  String get exactAlarmGuideSub => _zh
      ? '未允许时提醒可能延迟最多一小时'
      : 'Without it reminders can be delayed by up to an hour';
  String get miuiLockScreenRow => _zh ? '锁屏显示' : 'Show on lock screen';
  String get miuiLockScreenSub => _zh
      ? '在应用信息里允许「锁屏显示」，提醒才能在锁屏上点亮'
      : 'Allow lock-screen display in App info so reminders can light up the lock screen';
  String get miuiBgPopupRow => _zh ? '后台弹出界面' : 'Background pop-up interface';
  String get miuiBgPopupSub => _zh
      ? '在应用信息里允许「后台弹出界面」，提醒才能在后台直接弹出全屏'
      : 'Allow background pop-ups in App info so reminders can open full screen from the background';
  String get oemBgPopupSub => _zh
      ? '在权限管理里允许「后台弹出界面」，全屏提醒才能直接弹出'
      : 'Allow background pop-ups in Permission management so full-screen reminders can appear';
  String get backgroundRestrictedRow =>
      _zh ? '允许后台运行' : 'Allow background activity';
  String get backgroundRestrictedSub => _zh
      ? '系统限制了后台运行，到点可能收不到提醒'
      : 'Background activity is restricted, so reminders may not arrive on time';
  String get reminderAlarmLabel => _zh ? 'HostBox · 提醒' : 'HOSTBOX · REMINDER';
  String get reminderAlarmDue => _zh ? '现在到点了' : 'It’s time';
  String get reminderAlarmDone => _zh ? '完成' : 'Done';
  String get reminderAlarmSnooze => _zh ? '10 分钟后提醒' : 'Remind me in 10 min';
  String get reminderAlarmClose => _zh ? '关闭' : 'Close';
  String get reminderAlarmSnoozed =>
      _zh ? '已设为 10 分钟后再次提醒' : 'Snoozed for 10 minutes';

  /// 任务卡 / 详情上的稍后提醒状态：`$time` 是再次响铃的钟点。
  String snoozedUntil(String time) => _zh ? '已延后到 $time' : 'Snoozed to $time';
  String get reminderAlarmCompleted => _zh ? '已完成' : 'Completed';
  String get reminderAlarmHabitBody =>
      _zh ? '该打卡了，打开 App 完成今天的记录' : 'Time to check in for today';

  // ── L06 Anchor Pro paywall ─────────────────────────────────────────────────
  String get paywallPlanLess => _zh ? '少规划。' : 'Plan less.';
  String get paywallDoMore => _zh ? '多完成。' : 'Do more.';
  String get paywallTagline => _zh
      ? '一次买断，永久解锁全部非 AI 功能。'
      : 'One payment. Every non-AI feature, forever.';
  List<List<String>> get paywallFeatures => _zh
      ? const <List<String>>[
          <String>['不限任务提醒', '想设多少提醒就设多少，不再受免费版上限限制'],
          <String>['完整历史与高级统计', '查看全部历史记录与更深的完成趋势'],
          <String>['协作与数据导出', '共享项目协作，随时导出自己的数据'],
        ]
      : const <List<String>>[
          <String>['Unlimited reminders', 'Set as many reminders as you need'],
          <String>[
            'Full history and advanced stats',
            'See every record and deeper trends',
          ],
          <String>[
            'Collaboration and data export',
            'Share projects and export your data',
          ],
        ];
  String get reminderLimitTitle => _zh ? '提醒数量已达上限' : 'Reminder limit reached';
  String get reminderLimitBody => _zh
      ? '免费版当天的提醒数量已达上限，开通 Pro 后可无限设置。'
      : 'You have reached today\'s free-plan reminder limit. Upgrade to Pro for unlimited reminders.';
  String get reminderLimitKnown => _zh ? '知道了' : 'Got it';
  String get reminderLimitUpgrade => _zh ? '去开通' : 'Upgrade';

  String get paywallRedeemCta => _zh ? '使用兑换码开通 Pro' : 'Redeem Pro with a code';
  String get paywallBuyCta =>
      _zh ? '支付宝支付 · 永久开通' : 'Pay with Alipay · Lifetime';
  String get paywallAlipayOnly =>
      _zh ? '当前仅支持支付宝 App 支付' : 'Alipay app payment only';
  String get paywallDesktopOnly =>
      _zh ? '请在手机 App 内完成购买' : 'Please purchase in the mobile app';
  String get paywallGiftPoints =>
      _zh ? '开通即送 100 AI 点，点数永久有效' : 'Includes 100 AI credits, valid forever';
  String get paywallPaymentSoon =>
      _zh ? '已有兑换码？现在也能直接开通。' : 'Have a code? You can still redeem it now.';
  String paywallAiPro(int limit) =>
      _zh ? '每日免费 AI 点数：$limit 点' : '$limit free AI credits per day';

  // ── Billing / payments ─────────────────────────────────────────────────────
  String paywallPrice(String price) => _zh ? '¥$price' : '¥$price';
  String get billingCreatingOrder => _zh ? '正在创建订单…' : 'Creating order…';
  String get billingPaying => _zh ? '正在唤起支付宝…' : 'Opening Alipay…';
  String get billingPaySuccess => _zh ? '支付成功，权益已到账' : 'Payment successful';
  String get billingPayCancelled => _zh ? '支付已取消' : 'Payment cancelled';
  String get billingPayFailed =>
      _zh ? '支付失败，请稍后重试' : 'Payment failed, please try again';
  String get billingPayPending =>
      _zh ? '支付结果确认中，请稍后刷新' : 'Confirming payment, please refresh shortly';
  String get billingNotInstalled =>
      _zh ? '未检测到支付宝 App，请先安装' : 'Alipay app is not installed';
  String get billingUnavailable =>
      _zh ? '支付暂未开放，请稍后再试' : 'Payments are not available yet';
  String get billingDesktopHint => _zh
      ? '购买请在手机 App 内操作，桌面端可查看当前权益。'
      : 'Purchase in the mobile app; desktop shows your current plan.';
  String get billingPayNow => _zh ? '支付宝支付' : 'Pay with Alipay';
  String get billingAmountLabel => _zh ? '金额' : 'Amount';
  String get billingOrderStatusLabel => _zh ? '订单状态' : 'Status';

  // ── L08 Membership & redemption ────────────────────────────────────────────
  String get planYourPlan => _zh ? '你的方案' : 'Your plan';
  String get membershipFreeName => _zh ? 'HostBox Free' : 'HostBox Free';
  String get membershipCurrentPlan => _zh ? '当前方案' : 'CURRENT PLAN';
  String get membershipProActive => _zh ? 'Pro 会员生效中' : 'Pro is active';
  String get membershipLifetime => _zh ? '永久有效' : 'Lifetime';
  String membershipExpiresOn(String date) =>
      _zh ? '有效期至 $date' : 'Valid until $date';
  String membershipDaysLeft(int days) => _zh ? '剩余 $days 天' : '$days days left';
  String membershipAiLimit(int limit) =>
      _zh ? '每日免费 AI 点数 $limit 点' : '$limit free AI credits per day';
  String membershipAiUsed(int used, int limit) =>
      _zh ? '今日已用 $used / $limit 点' : '$used of $limit credits used today';
  String membershipAiCredits(int balance) =>
      _zh ? 'AI 点数余额：$balance' : 'AI credit balance: $balance';
  String get membershipCreditsTitle => _zh ? 'AI 点数包' : 'AI CREDITS';
  String get membershipCreditsDesc => _zh
      ? '点数永久有效，AI 规划、对话、拆解按功能消耗。'
      : 'Credits never expire and are used across AI features.';
  String membershipCreditsUnit(int points) =>
      _zh ? '$points 点' : '$points credits';
  String get membershipRedeemTitle => _zh ? '兑换会员' : 'Redeem membership';
  String get membershipRedeemHint => _zh ? '输入兑换码' : 'Enter redemption code';
  String get membershipRedeemButton => _zh ? '立即兑换' : 'Redeem now';
  String get membershipRedeeming => _zh ? '兑换中…' : 'Redeeming…';
  String get membershipRedeemEmpty =>
      _zh ? '请输入兑换码' : 'Enter a redemption code';
  String get membershipPaymentSoon => _zh
      ? '支付宝 / 微信支付即将开放，当前可通过兑换码开通 Pro。'
      : 'Alipay / WeChat Pay are coming soon. Use a redemption code for now.';
  String get membershipHistory => _zh ? '兑换记录' : 'REDEMPTIONS';
  String get membershipHistoryEmpty => _zh ? '还没有兑换记录' : 'No redemptions yet';
  String get membershipManualGrant => _zh ? '后台发放' : 'Granted by support';
  String get membershipSourceRedeem => _zh ? '兑换码' : 'Redemption code';
  String membershipGrantedDays(int days) =>
      _zh ? '$days 天 Pro' : '$days days of Pro';
  String get membershipPerks => _zh ? '会员权益' : 'MEMBER PERKS';
  String get membershipPerkAi =>
      _zh ? '每日免费 AI 点数' : 'Free AI credits every day';
  String get membershipPerkCloud =>
      _zh ? '非 AI 功能一次买断' : 'All non-AI features, one-time purchase';
  String get membershipLoadFailed =>
      _zh ? '会员信息加载失败，请稍后重试' : 'Could not load membership';
  String get membershipRedeemFailed =>
      _zh ? '兑换失败，请稍后重试' : 'Could not redeem this code';
  String get membershipRetry => _zh ? '重试' : 'Retry';

  // ── D · Inbox & Projects ───────────────────────────────────────────────────
  // 任务标题按 key 翻译；项目名是用户数据，示例项目名恰好就是英文原名，
  // 所以 [inboxProjectName] 命中表就翻译、不命中（用户新建的项目）原样返回。

  String get inboxThisWeek => _zh ? '本周' : 'THIS WEEK';
  String get inboxSomeday => _zh ? '以后再说' : 'SOMEDAY';
  String triageTip(int count) =>
      _zh ? '$count 项还没定日期' : '$count tasks without a date';
  String get triageTipBody =>
      _zh ? '定个日期，或先放到以后' : 'Give them a date, or move them to Someday';
  String get triageAction => _zh ? '整理' : 'Triage';

  /// D01 首屏直出的入口：搜索 / 通知在标题栏，项目与矩阵是常驻快捷卡。
  String get inboxMenuBrowse => _zh ? '浏览项目' : 'Browse projects';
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
  String get triageDoneBody => _zh ? '没有需要整理的任务了。' : 'Nothing left to sort.';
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
  String get browseNoProjects =>
      _zh ? '还没有项目，点右上角 + 新建一个。' : 'No projects yet. Tap + to create one.';
  String get browseEdit => _zh ? '编辑' : 'Edit';

  // D04 / D05 项目页
  String projectMeta(int members, String due) =>
      _zh ? '截止 $due · $members 名成员' : 'Due $due · $members members';
  String projectMemberCount(int members) =>
      _zh ? '$members 名成员' : '$members members';
  String get projectJustMe => _zh ? '只有你' : 'Just you';
  String get projectTasksSection => _zh ? '任务' : 'Tasks';
  String get projectViewList => _zh ? '列表' : 'List';
  String get projectViewBoard => _zh ? '看板' : 'Board';
  String get projectViewTimeline => _zh ? '时间线' : 'Timeline';
  String projectCount(int n) => '$n';
  String get projectAddMember => _zh ? '添加成员' : 'Add member';
  String get projectMore => _zh ? '更多' : 'More';
  String get boardToDo => _zh ? '待办' : 'To do';
  String get boardDoing => _zh ? '进行中' : 'Doing';
  String get projectProgress => _zh ? '完成进度' : 'Progress';

  // L01 → Shared projects（设计稿没有这一页：只列有多名成员的项目）
  String sharedProjectsCount(int n) =>
      _zh ? '共 $n 个共享项目' : '$n shared projects';
  String sharedProjectMeta(int done, int total, int members) => _zh
      ? '已完成 $done/$total · $members 名成员'
      : '$done/$total done · $members members';
  String get sharedProjectsEmptyTitle =>
      _zh ? '还没有共享项目' : 'No shared projects yet';
  String get sharedProjectsEmptyBody => _zh
      ? '邀请成员加入项目，或被邀请加入别人的项目后，会出现在这里。'
      : 'Projects you share with others, or join through an invite, will show up here.';

  String memberName(String key) => switch (key) {
    'riley' => 'Riley',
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

  // ── J · Sharing ────────────────────────────────────────────────────────────

  String sharingMembersTitle(String project) =>
      _zh ? '$project成员' : '$project members';
  String get sharingInvitePeople => _zh ? '邀请成员' : 'Invite people';
  String sharingYou(String name) => _zh ? '$name（你）' : '$name (you)';
  String sharingRoleLabel(String role) => switch (role) {
    'owner' => _zh ? '所有者' : 'Owner',
    'editor' => _zh ? '编辑者' : 'Editor',
    'viewer' => _zh ? '查看者' : 'Viewer',
    _ => role,
  };
  String get sharingPending => _zh ? '待接受' : 'Pending';
  String sharingPendingMeta(int days, String role) => _zh
      ? (days == 0 ? '刚刚邀请 · $role' : '$days 天前邀请 · $role')
      : (days == 0 ? 'Just invited · $role' : 'Invited $days days ago · $role');
  String sharingJoined(String date) => _zh ? '加入于 $date' : 'Joined $date';
  String get sharingResend => _zh ? '重发' : 'Resend';
  String get sharingInviteResent => _zh ? '已重新发送邀请' : 'Invite resent';

  String sharingInviteTitle(String project) =>
      _zh ? '邀请加入 $project' : 'Invite to $project';
  String get sharingEmailHint => _zh ? '添加邮箱' : 'Add email';
  String get sharingRole => _zh ? '角色' : 'Role';
  String get sharingRoleTitle => _zh ? '选择角色' : 'Change role';
  String sharingInviteMessage(String project) => _zh
      ? '邀请你加入 $project，方便你直接接手任务。'
      : 'Adding you to $project so you can grab tasks.';
  String get sharingSendInvite => _zh ? '发送邀请' : 'Send invite';
  String sharingInviteSent(int n) =>
      _zh ? '已发送 $n 份邀请' : 'Sent $n invite${n == 1 ? '' : 's'}';
  String get sharingAddOneFirst =>
      _zh ? '先添加一位成员' : 'Add at least one person first';
  String get sharingInviteInvalid => _zh ? '请输入有效邮箱' : 'Enter a valid email';

  String get sharingInvitations => _zh ? '邀请' : 'Invitations';
  String sharingInvitationFrom(String inviter, String role) =>
      _zh ? '$inviter 邀请你以$role身份加入' : '$inviter invited you as $role';
  String get sharingAccept => _zh ? '接受' : 'Accept';
  String get sharingDecline => _zh ? '拒绝' : 'Decline';

  String get sharingAssignTitle => _zh ? '分配任务' : 'Assign task';
  String sharingAssignTo(String name) => _zh ? '分配给 $name' : 'Assign to $name';
  String sharingAssignedTo(String name) =>
      _zh ? '已分配给 $name' : 'Assigned to $name';
  String get sharingViewerReadOnly =>
      _zh ? '查看者只能查看项目任务' : 'Viewers can only view project tasks';
  String get sharingActionFailed => _zh ? '操作失败，请稍后重试' : 'Something went wrong';

  // ── I · Insights ────────────────────────────────────────────────────────────

  String get insightsTitle => _zh ? '洞察' : 'Insights';

  /// 周切换标题：0 = 本周，往前依次是上周 / N 周前。
  String insightsWeekTitle(int offset) => switch (offset) {
    0 => _zh ? '本周' : 'This week',
    1 => _zh ? '上周' : 'Last week',
    _ => _zh ? '$offset 周前' : '$offset weeks ago',
  };

  String get insightsStatTasksDone => _zh ? '完成任务' : 'Tasks done';
  String get insightsStatActiveDays => _zh ? '活跃天数' : 'Active days';
  String get insightsStatTop3 => _zh ? '当前焦点达成' : 'Focus hit';
  String get insightsStatPeak => _zh ? '最佳时段' : 'Peak time';
  String insightsPeakValue(int start, int end) => '$start–$end';
  String insightsPeakNote(int count) => _zh ? '$count 项完成' : '$count done';
  String get insightsLoadFailed => _zh ? '统计加载失败' : 'Couldn’t load insights';
  String get insightsRetry => _zh ? '重试' : 'Retry';
  String get insightsEarlierWeek => _zh ? '上一周' : 'Earlier week';
  String get insightsLaterWeek => _zh ? '下一周' : 'Later week';
  String insightsVsLastWeek(String delta) =>
      _zh ? '$delta 较上周' : '$delta vs last week';
  String get insightsTop3Note => _zh ? '本周天数' : 'days this week';
  String get insightsTasksByDay => _zh ? '每日任务' : 'Tasks by day';
  String insightsBestDay(int weekday) => weekday <= 0
      ? (_zh ? '最佳：—' : 'Best: —')
      : (_zh
            ? '最佳：${insightsWeekday(weekday)}'
            : 'Best: ${insightsWeekday(weekday)}');

  String insightsWeekday(int weekday) => _zh
      ? const <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'][(weekday - 1) %
            7]
      : _weekdayLongEn(weekday);

  String insightsWeekdayShort(int weekday) => _zh
      ? const <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'][(weekday - 1) %
            7]
      : const <String>[
          'Mon',
          'Tue',
          'Wed',
          'Thu',
          'Fri',
          'Sat',
          'Sun',
        ][(weekday - 1) % 7];

  /// I02 热力图的 8 个三小时刻度（0 点到 24 点）。
  List<String> get insightsHourLabels => _zh
      ? const <String>['0点', '3点', '6点', '9点', '12点', '15点', '18点', '21点']
      : const <String>['12a', '3a', '6a', '9a', '12p', '3p', '6p', '9p'];

  /// 洞察卡按周轮换：同一个 key 在中英文下都是完整一句话。
  String insightsInsightTitle(String key) => switch (key) {
    'morning' => _zh ? '上午是你效率最高的时段' : 'Mornings are your sharpest window',
    'afternoon' => _zh ? '午后是你的高效窗口' : 'Afternoons are when you get moving',
    'evening' => _zh ? '晚上收尾效率不错' : 'You close the day strong',
    'batching' =>
      _zh ? '零碎任务正在吃掉你的下午' : 'Small tasks are eating your afternoons',
    _ => _zh ? '先从一件小事开始' : 'Start with one small task',
  };
  String insightsInsightBody(String key) => switch (key) {
    'morning' => _zh ? '多数完成集中在中午前，把最难的任务留在上午。' : 'Most completions land before noon — keep the hardest task for mornings.',
    'afternoon' => _zh ? '完成集中在下午，上午的碎片时间可以留给沟通。' : 'Your completions cluster after lunch. Keep mornings for lighter work.',
    'evening' =>
      _zh
          ? '不少任务在傍晚后完成，别忘了给自己留出休息时间。'
          : 'Plenty gets done in the evening — leave room to wind down too.',
    'batching' =>
      _zh
          ? '试试午饭后集中处理三件小事。'
          : 'Try batching three quick tasks right after lunch.',
    _ =>
      _zh
          ? '这段时间完成还不多，完成一件 15 分钟的小任务就能破局。'
          : 'Not much done yet — one 15-minute task is enough to get moving.',
  };

  String get insightsBlockIt => _zh ? '留出时间' : 'Block it';
  String get insightsBlocked => _zh ? '已留出' : 'Blocked';
  String insightsBlockedSnack(String window) =>
      _zh ? '已标出 $window 的高效时段' : 'Marked your $window focus window';
  String get insightsShareCopied => _zh ? '本周总结已复制' : 'Weekly summary copied';
  String insightsShareText({
    required String range,
    required String tasks,
    required String tasksDelta,
    required String activeDays,
    required String activeDelta,
    required String top3,
    required String peak,
  }) => _zh
      ? '洞察 · $range\n完成任务 $tasks（$tasksDelta）· 活跃 $activeDays 天（$activeDelta）· 当前焦点 $top3 · 最佳时段 $peak'
      : 'Insights · $range\nTasks done $tasks ($tasksDelta) · Active $activeDays days ($activeDelta) · Focus $top3 · Peak $peak';

  String get insightsTrendsTitle => _zh ? '趋势' : 'Trends';
  String insightsPeriodLabel(String key) => switch (key) {
    'fourWeeks' => _zh ? '4 周' : '4 weeks',
    'year' => _zh ? '全年' : 'Year',
    _ => _zh ? '3 个月' : '3 months',
  };
  String insightsWeekShort(int n) => _zh ? '第 $n 周' : 'W$n';
  String insightsQuarter(int n) => _zh ? '第 $n 季度' : 'Q$n';
  String get insightsTasksPerWeek => _zh ? '每周完成任务' : 'Tasks done per week';
  String get insightsAvgWeek => _zh ? '每周平均' : 'avg a week';
  String insightsUp(int pct) => _zh ? '上升 $pct%' : 'Up $pct%';
  String insightsDown(int pct) => _zh ? '下降 $pct%' : 'Down $pct%';
  String get insightsFlat => _zh ? '与上期持平' : 'Flat vs previous';
  String get insightsWhen => _zh ? '你什么时候最容易完成' : 'When you get things done';

  String get insightsCompletedTitle => _zh ? '已完成' : 'Completed';
  String get insightsAllProjects => _zh ? '全部项目' : 'All projects';
  String insightsDoneCount(int n) => _zh ? '$n 项完成' : '$n done';
  String get insightsSearchLabel => _zh ? '搜索' : 'Search';
  String get insightsSearchHint => _zh ? '搜索已完成任务' : 'Search completed tasks';
  String get insightsNoResults =>
      _zh ? '没有符合条件的已完成任务' : 'No completed tasks found';

  /// I03 分组头：今天用「今天，11 月 12 日」，其余用完整星期 + 日期。
  String insightsDayLabel(DateTime date, DateTime today) {
    final bool isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    if (isToday) {
      return _zh
          ? '今天，${date.month} 月 ${date.day} 日'
          : 'Today, ${_monthsEnShort[date.month - 1]} ${date.day}';
    }
    return _zh
        ? '${date.month} 月 ${date.day} 日 ${weekdayShort(date)}'
        : '${_weekdayLongEn(date.weekday)}, ${_monthsEnShort[date.month - 1]} ${date.day}';
  }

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

  /// H01 最近对话的时间标签：今天 / 昨天 / 周几 / 月日。
  String recentTimeLabel(DateTime at, {DateTime? now}) {
    final DateTime current = (now ?? DateTime.now()).toLocal();
    final int days = DateTime(
      current.year,
      current.month,
      current.day,
    ).difference(DateTime(at.year, at.month, at.day)).inDays;
    if (days <= 0) return _zh ? '今天' : 'Today';
    if (days == 1) return _zh ? '昨天' : 'Yesterday';
    if (days < 7) return weekdayShort(at);
    return _zh
        ? '${at.month} 月 ${at.day} 日'
        : '${_monthsEnShort[at.month - 1]} ${at.day}';
  }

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
  String habitDelta(int delta, String prev) {
    final String signed = '${delta >= 0 ? '+' : ''}$delta%';
    return _zh ? '比 $prev $signed' : '$signed vs $prev';
  }

  String get habitByHabit => _zh ? '按习惯' : 'By habit';
  String get habitShare => _zh ? '分享' : 'Share';

  /// 分享按钮复制摘要后的轻提示（设计稿没有分享弹层）。
  String get habitStatsCopied => _zh ? '统计摘要已复制' : 'Summary copied';

  /// G01 / G03 的服务端错误与空态。
  String get habitLoadFailed => _zh ? '习惯加载失败' : "Couldn't load habits";
  String get habitStatsFailed => _zh ? '统计加载失败' : "Couldn't load stats";
  String get habitActionFailed => _zh ? '操作失败，请重试' : 'That did not go through';
  String get habitRetry => _zh ? '重试' : 'Retry';
  String get habitNoCheckIns => _zh ? '还没有打卡记录' : 'No check-ins yet';
  String get habitEmptyTitle => _zh ? '还没有习惯' : 'No habits yet';
  String get habitEmptyBody => _zh
      ? '从喝水、阅读这样的小事开始。'
      : 'Start with something small, like water or reading.';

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
  String notificationsReminderCount(int n) => _zh ? '提醒 $n' : 'Reminders $n';
  String notificationsMentions(int n) => _zh ? '提到我 $n' : 'Mentions $n';
  String get notificationsAssigned => _zh ? '分配' : 'Assigned';
  String notificationsProjects(int n) => _zh ? '项目 $n' : 'Projects $n';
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

  /// 真实通知的时间戳：今天显示时刻、昨天显示「昨天」，更早显示日期。
  String notificationMoment(DateTime moment) {
    final DateTime local = moment.toLocal();
    final DateTime now = DateTime.now();
    final int days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(local.year, local.month, local.day)).inDays;
    if (days == 0) return time(TimeOfDay.fromDateTime(local));
    if (days == 1) return notificationTime('Yesterday');
    return calendarDateNumeric(local);
  }

  String notificationTitle(String key) => switch (key) {
    'task_reminder_title' => _zh ? '任务提醒' : 'Task reminder',
    'habit_reminder_title' => _zh ? '习惯提醒' : 'Habit reminder',
    'membership_granted_title' => _zh ? 'Pro 会员已开通' : 'Pro unlocked',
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
  String calendarDurationShort(int minutes) =>
      _zh ? '$minutes 分' : '${minutes}m';

  /// 小时数（E06 的柱顶与总计）：`6.5h` / `6.5 小时`。
  String calendarHours(int minutes) {
    final double hours = minutes / 60;
    final String value = hours == hours.roundToDouble()
        ? hours.toStringAsFixed(0)
        : hours.toStringAsFixed(1);
    return _zh ? '$value 小时' : '${value}h';
  }

  /// `9 tasks` / `9 个任务`；0 时给「没有任务」的短文案。
  String calendarTaskCount(int tasks) => _zh
      ? (tasks == 0 ? '暂无任务' : '$tasks 个任务')
      : (tasks == 0 ? 'No tasks' : '$tasks tasks');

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
    'ship_brief' =>
      _zh ? '把 Q4 发布简报交给管理层' : 'Ship Q4 launch brief to leadership',
    'finish_copy' => _zh ? '写完首页文案' : 'Finish homepage copy',
    'run_three' => _zh ? '跑三次' : 'Run 3 times',
    _ => key,
  };

  /// 关联项目（任务块副标题里 `Studio · P2` 的前半段）。
  String calendarProject(String key) => switch (key) {
    'studio' => _zh ? '工作室' : 'Studio',
    'launch' => _zh ? 'Q4 发布' : 'Q4 Launch',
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
  String calendarFocusMeta(int minutes) => _zh
      ? '专注 · ${calendarDuration(minutes)}'
      : 'Focus · ${calendarDuration(minutes)}';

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
  String calendarGuestCount(int count) => _zh ? '$count 位参与者' : '$count guests';

  /// `3 yes · 2 maybe` / `3 人参加 · 2 人待定`。
  String calendarGuestSummary(int yes, int maybe) =>
      _zh ? '$yes 人参加 · $maybe 人待定' : '$yes yes · $maybe maybe';

  String get calendarPrepTasks => _zh ? '会前任务' : 'Prep tasks';
  String get calendarPrepReview => _zh ? '审阅首页文案' : 'Review homepage copy';
  String get calendarPrepSlide =>
      _zh ? '把时间轴那页发给 Maya' : 'Send timeline slide to Maya';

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

  /// 只有日期、没有具体时间的任务。
  String get calendarAllDay => _zh ? '全天' : 'All day';

  /// E06 本周前三是真实的高亮任务，没有时给一行空态。
  String get calendarNoGoals =>
      _zh ? '本周还没有 Top 3' : 'No Top 3 tasks this week';

  // 待安排（E05）
  String get calendarUnscheduled => _zh ? '待安排' : 'Unscheduled';
  String get calendarDragHint => _zh ? '拖到空闲时段' : 'Drag onto a free slot';
  String get calendarDropHere => _zh ? '放这里' : 'Drop here';
  String get calendarSlotTaken => _zh ? '这个时段已被占用' : 'That slot is taken';
  String calendarScheduledAt(String time) =>
      _zh ? '已排到 $time' : 'Scheduled at $time';

  /// 日视图里「待安排」条的计数：`2 unscheduled tasks` / `2 个待安排`。
  String calendarUnscheduledCount(int count) => _zh
      ? '$count 个待安排'
      : (count == 1 ? '1 unscheduled task' : '$count unscheduled tasks');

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
  String get calendarBalanced =>
      _zh ? '这周的负载已经很均衡' : 'This week is already balanced';

  // ── C01 / C02：记录（Smart Capture） ──────────────────────────────────────
  // 设计稿 C01 是「已输入 + 已识别」的完成态，空态文案稿上没有，按同一句式补。

  /// 输入框为空时的占位文案。
  String get capturePlaceholder => _zh ? '记下任何事…' : 'Capture anything…';

  /// 底部自然语言提示（设计稿 `Type naturally: tmrw, !1, #project`）。
  String get captureHint =>
      _zh ? '自然输入：明天、!1、#项目' : 'Type naturally: tmrw, !1, #project';

  /// 右上角识别结果数：`3 details found` / `识别到 3 项`。
  String captureDetails(int count) {
    if (_zh) return count == 0 ? '还没有识别结果' : '识别到 $count 项';
    if (count == 0) return 'No details yet';
    return count == 1 ? '1 detail found' : '$count details found';
  }

  /// 日期 chip：`Wed, Nov 12 · 4:00 PM` 的前半段。
  String captureDateChip(DateTime date) => calendarDateShort(date);

  /// 目的地菜单里的「收件箱」项。
  String get captureDestination => _zh ? '收件箱' : 'Inbox';

  String get capturePriority => _zh ? '优先级' : 'Priority';

  /// 语音抽屉
  String get captureVoice => _zh ? '语音记录' : 'Voice capture';
  String get captureListening => _zh ? '正在听' : 'Listening';
  String get capturePaused => _zh ? '已暂停' : 'Paused';
  String get captureStop => _zh ? '停止' : 'Stop';
  String get captureResume => _zh ? '继续' : 'Resume';
  String get captureUseText => _zh ? '用这段文字' : 'Use this text';
  String get captureVoiceHint => _zh
      ? '自然说话就好，日期、时间和项目会自动识别。'
      : 'Speak naturally. Dates, times and projects are picked up for you.';
  String get captureVoicePreparing => _zh ? '正在准备…' : 'Preparing…';
  String get captureVoiceErrorLabel => _zh ? '未启动' : 'Not started';
  String get captureVoicePermission => _zh
      ? '需要麦克风权限才能语音记录，请在系统设置里允许。'
      : 'Microphone access is required. Enable it in Settings.';
  String get captureVoiceFailed => _zh
      ? '语音识别启动失败，点中间按钮重试。'
      : 'Speech failed. Tap the middle button to retry.';

  /// `0:07`。
  String captureElapsed(Duration elapsed) =>
      '${elapsed.inMinutes}:${_two(elapsed.inSeconds % 60)}';

  /// 已加入收件箱的轻提示。
  String get captureAdded => _zh ? '已加入收件箱' : 'Added to Inbox';

  // ── C03–C09：安排 / 时间 / 重复 / 优先级 / 任务详情 ──────────────────────

  String get captureScheduleTitle => _zh ? '安排时间' : 'Schedule';
  String get captureScheduleToday => _zh ? '今天' : 'Today';
  String get captureScheduleTomorrow => _zh ? '明天' : 'Tomorrow';
  String get captureScheduleWeekend => _zh ? '这周末' : 'This weekend';
  String get captureScheduleNextWeek => _zh ? '下周' : 'Next week';
  String get captureScheduleNoDate => _zh ? '不设日期' : 'No date';
  String get captureSchedulePickDateFirst =>
      _zh ? '选择日期后可设置时间与提醒' : 'Pick a date to set time and reminder';
  String get captureTimeLabel => _zh ? '时间' : 'Time';
  String get captureNoTime => _zh ? '未设置' : 'Not set';
  String get capturePreviousMonth => _zh ? '上个月' : 'Previous month';
  String get captureNextMonth => _zh ? '下个月' : 'Next month';
  String get captureRepeatLabel => _zh ? '重复' : 'Repeat';
  String get captureModeSingle => _zh ? '单次' : 'Once';
  String get captureModeSpan => _zh ? '连续多日' : 'Multi-day';
  String get captureModeRepeat => _zh ? '重复' : 'Repeat';
  String get captureSingleModeHelp => _zh
      ? '选择一个日期，可按需设置具体时间和提醒。'
      : 'Pick one date, with an optional time and reminder.';
  String get captureSpanModeHelp => _zh
      ? '在日历上依次选择开始日和结束日，完成后整段结束。'
      : 'Pick the start and end dates on the calendar; completion ends the range.';
  String get captureRepeatModeHelp => _zh
      ? '按规则生成独立任务，每次完成只完成当前一次。'
      : 'Creates separate occurrences; each completion finishes only one.';
  String get captureSpanLabel => _zh ? '连续多日' : 'Multi-day';
  String get captureDailyReminderLabel =>
      _zh ? '每天提醒（含开始日）' : 'Daily (incl. first day)';
  String get captureDailyReminderHelp =>
      _zh ? '包含开始日' : 'Includes the first day';
  String get captureDailyReminderFollow =>
      _zh ? '跟随开始时间' : 'Same as start time';
  String captureDailyReminderValue(String time) =>
      _zh ? '每天 $time' : 'Daily at $time';

  /// C03 顶部的一行摘要：`Wed 4pm for 1h` / `周三 16:00 · 1 小时`。
  String captureScheduleSummary(
    DateTime? date,
    TimeOfDay? time,
    int durationMinutes,
  ) {
    final String when = date == null
        ? captureScheduleNoDate
        : weekdayShort(date);
    if (time == null) return when;
    if (_zh) {
      return '$when ${timeShort(time)} · ${captureDurationShort(durationMinutes)}';
    }
    return '$when ${_timeCompact(time)} for '
        '${captureDurationShort(durationMinutes)}';
  }

  /// C03 快捷行右侧：今天 / 明天 / 周末只写星期，下周写完整日期。
  String captureScheduleDay(DateTime date) => weekdayShort(date);

  /// `1h` / `1 小时`；不足 1 小时用 `15m` / `15 分钟`。
  String captureDurationShort(int minutes) {
    if (_zh) {
      if (minutes < 60) return '$minutes 分钟';
      final int h = minutes ~/ 60;
      final int m = minutes % 60;
      return m == 0 ? '$h 小时' : '$h 小时 $m 分';
    }
    if (minutes < 60) return '${minutes}m';
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  /// C04 的 `1:00 - 2:00 PM`。
  String captureDurationRange(DateTime? date, TimeOfDay? time, int minutes) {
    if (time == null) return captureDurationShort(minutes);
    final DateTime base = date ?? DateTime(2000);
    final DateTime start = DateTime(
      base.year,
      base.month,
      base.day,
      time.hour,
      time.minute,
    );
    return calendarTimeRange(start, minutes);
  }

  String get captureTimeReminderTitle => _zh ? '时间与提醒' : 'Time & reminder';
  String get captureDurationLabel => _zh ? '时长' : 'Duration';
  String get captureRemindMe => _zh ? '提醒我' : 'Remind me';
  String get captureDateLabel => _zh ? '日期' : 'Date';
  String get captureReminderLabel => _zh ? '提醒' : 'Reminder';

  String get captureReminderNone => _zh ? '不提醒' : 'No reminder';
  String captureReminderAt(TimeOfDay time) =>
      _zh ? '在 ${timeShort(time)}' : 'At ${timeShort(time)}';
  String get captureReminderTen => _zh ? '提前 10 分钟' : '10 minutes before';
  String get captureReminderHour => _zh ? '提前 1 小时' : '1 hour before';

  /// C04：任务时间距现在太近时，提前提醒会落到过去，置灰并给出说明。
  String get captureReminderTooSoon =>
      _zh ? '所选时间太近，提前提醒不可用' : 'Too close to now for advance reminders';

  String get captureRepeatTitle => _zh ? '重复' : 'Repeat';
  String get captureRepeatCustom => _zh ? '自定义' : 'Custom';
  String get captureRepeatEnds => _zh ? '结束' : 'Ends';
  String get captureRepeatEndsOnDate => _zh ? '指定日期' : 'On date';
  String get captureRepeatEndsAfter => _zh ? '共 10 次' : '10 total';
  String captureRepeatAfterCount(int count) =>
      _zh ? '共 $count 次' : '$count total';
  String get captureRepeatEndDateLabel => _zh ? '结束日期' : 'End date';
  String get captureRepeatCountLabel => _zh ? '总次数' : 'Total';
  String get captureRepeatCountHelp =>
      _zh ? '包含开始这一次' : 'Includes the first occurrence';
  String captureRepeatEndDate(DateTime date) => _zh
      ? '${date.year} 年 ${date.month} 月 ${date.day} 日'
      : '${_monthsEnShort[date.month - 1]} ${date.day}, ${date.year}';
  String captureRepeatUntilDate(DateTime date) =>
      _zh ? '至 ${calendarDateShort(date)}' : 'until ${calendarDateShort(date)}';
  String captureRepeatWeeklyOn(DateTime date) => _zh
      ? '每周${weekdayLetter(date.weekday)}'
      : 'Every ${calendarWeekdayName(date)}';
  String captureRepeatMonthlyOn(DateTime date) =>
      _zh ? '每月 ${date.day} 日' : 'On day ${date.day}';

  /// C05 底部的 `Next: Thu Nov 13, Fri Nov 14, Mon Nov 17`。
  String captureRepeatNext(List<DateTime> dates) {
    final String list = dates.map(_repeatNextDate).join(_zh ? '、' : ', ');
    return _zh ? '接下来：$list' : 'Next: $list';
  }

  /// 重复预览不重复写月份分隔：`Thu Nov 13` / `11 月 13 日`。
  String _repeatNextDate(DateTime date) => _zh
      ? '${date.month} 月 ${date.day} 日'
      : '${weekdayShort(date)} ${_monthsEnShort[date.month - 1]} ${date.day}';

  String get capturePriorityLabelsTitle => _zh ? '优先级与标签' : 'Priority & labels';
  String get captureLabels => _zh ? '标签' : 'Labels';
  String captureLabelsSelected(int count) =>
      _zh ? '已选 $count 个' : '$count selected';
  String get captureFindLabel => _zh ? '查找或新建标签' : 'Find or create a label';
  String captureCreateLabel(String name) =>
      _zh ? '新建 “$name”' : 'Create “$name”';
  String get captureSaveLabel => _zh ? '保存' : 'Save';
  List<String> get captureDefaultLabels => <String>[
    if (_zh) '会议' else 'meeting',
    'deep-work',
    'writing',
    'calls',
    'errands',
    'waiting',
    'quick-win',
    'admin',
  ];

  /// 详情页顶栏与操作栏。
  String get captureShare => _zh ? '分享' : 'Share';
  String get captureMore => _zh ? '更多' : 'More';
  String get captureLinkCopied => _zh ? '链接已复制' : 'Link copied';
  String get captureFocusFor25 => _zh ? '专注 25 分钟' : 'Focus for 25 min';
  String captureFocusRemaining(Duration left) {
    final int minutes = left.inMinutes;
    final int seconds = left.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get captureFocusStop => _zh ? '结束专注' : 'Stop focus';

  /// F · Focus：F01 设置、F02/F03 运行与休息、F04 完成、F05 音效。
  String get focusPageTitle => _zh ? '专注' : 'Focus';
  String focusSessionOf(int session, int total) =>
      _zh ? '第 $session 次，共 $total 次' : 'Session $session of $total';
  String get focusReady => _zh ? '准备好了就开始' : 'Ready when you are';
  String focusMinutesShort(int minutes) => _zh ? '$minutes 分钟' : '$minutes min';
  String focusOfDuration(int minutes) =>
      _zh ? '共 $minutes 分钟专注' : 'of $minutes min focus';
  String get focusSilenceNotifications =>
      _zh ? '静音通知' : 'Silence notifications';
  String get focusSoundLabel => _zh ? '声音' : 'Sound';
  String get focusBreaksLabel => _zh ? '休息' : 'Breaks';
  String focusBreakAfterEach(int minutes) =>
      _zh ? '每次休息 $minutes 分钟' : '$minutes min after each';
  String get focusStart => _zh ? '开始专注' : 'Start focus';
  String get focusSilenced => _zh ? '已静音' : 'Silenced';
  String get focusNotificationsOn => _zh ? '通知开启' : 'Notifications on';
  String get focusHoldToStop => _zh ? '长按停止' : 'Hold to stop';
  String get focusLockedHint =>
      _zh ? '专注进行中，长按停止后才能退出' : 'Focus in progress. Hold stop to end it.';
  String focusSoundVolume(String sound, int percent) => '$sound $percent%';
  String get focusNextSubtask => _zh ? '下一项子任务' : 'Next subtask';
  String get focusBreakTitle => _zh ? '休息' : 'Break';
  String get focusBreakPill =>
      _zh ? '干得不错，先离开一下' : 'Nice work. Step away for a bit.';
  String focusOfBreak(int minutes) =>
      _zh ? '共 $minutes 分钟休息' : 'of $minutes min break';
  String get focusDrinkWater => _zh ? '喝点水' : 'Drink water';
  String get focusStretch => _zh ? '伸展一下' : 'Stretch';
  String get focusLookOutside => _zh ? '看看窗外' : 'Look outside';
  String get focusSkipBreak => _zh ? '跳过休息' : 'Skip break';
  String get focusBackToFocus => _zh ? '继续专注' : 'Back to focus';
  String get focusEndSession => _zh ? '结束本次专注' : 'End session';
  String get focusCompleteLabel => _zh ? '本次专注完成' : 'Session complete';
  String get focusMinutesFocusedUnit => _zh ? '分钟专注' : 'min focused';
  String get focusToday => _zh ? '今天' : 'Today';
  String get focusRecordFailed =>
      _zh ? '专注记录保存失败，请稍后重试' : 'Failed to save focus session';
  String focusGoalSummary(int minutes, int goalMinutes) => _zh
      ? '目标 ${goalMinutes ~/ 60} 小时 · 已完成 ${_focusMinutesCn(minutes)}'
      : '${_focusMinutesEn(minutes)} of ${goalMinutes ~/ 60}h goal';
  String get focusNow => _zh ? '现在' : 'Now';
  String get focusDidYouFinish => _zh ? '完成了吗？' : 'Did you finish it?';
  String get focusNotYet => _zh ? '还没有' : 'Not yet';
  String get focusMarkDone => _zh ? '标记完成' : 'Mark done';
  String get focusTakeBreak => _zh ? '休息一下' : 'Take a break';
  String get focusStartAnother => _zh ? '再来一次' : 'Start another';
  String get focusSoundSheetTitle => _zh ? '专注音效' : 'Focus sound';
  String get focusSoundRain => _zh ? '雨声' : 'Rain';
  String get focusSoundLofi => 'Lo-fi';
  String get focusSoundWaves => _zh ? '海浪' : 'Waves';
  String get focusSoundBrownNoise => _zh ? '棕噪音' : 'Brown noise';
  String get focusSoundCafe => _zh ? '咖啡馆' : 'Cafe';
  String get focusSoundOff => _zh ? '关闭' : 'Off';

  String _focusMinutesCn(int minutes) {
    final int hours = minutes ~/ 60;
    final int rest = minutes % 60;
    if (hours == 0) return '$rest 分钟';
    return rest == 0 ? '$hours 小时' : '$hours 小时 $rest 分钟';
  }

  String _focusMinutesEn(int minutes) {
    final int hours = minutes ~/ 60;
    final int rest = minutes % 60;
    if (hours == 0) return '$rest min';
    return rest == 0 ? '$hours h' : '${hours}h ${rest}m';
  }

  /// H · AI Assistant：H01 Ask Anchor 首页、H02/H03 规划、H04 拆解、
  /// H05 Brain dump、H06 Rebalance、H07 对话。
  ///
  /// 固定文案统一走 [assistantText]（与 C07 的 [taskDetailText] 同一做法），
  /// 带数量的行内文案单独给方法 —— 中英文的复数规则不一样，不能拼字符串。
  String get assistantTitle => _zh ? '询问 HostBox' : 'Ask HostBox';
  String get assistantHomeTitle => _zh ? '想理清什么？' : 'What should we sort out?';
  String get assistantHomeSubtitle => _zh
      ? '我能看到你的任务、日历和习惯。你确认之前不会改动任何东西。'
      : 'I can see your tasks, calendar and habits. '
            'Nothing changes until you accept.';
  String get assistantAskHint => _zh ? '问 HostBox 任何事' : 'Ask HostBox anything';
  String assistantQuotaLine(int freeLeft, int freeTotal, int credits) => _zh
      ? '今日免费 $freeLeft/$freeTotal 点 · 点数余额 $credits'
      : '$freeLeft/$freeTotal free today · $credits credits';
  String get assistantQuotaBuy => _zh ? '购买点数' : 'Buy credits';
  String get assistantQuotaEmptyTitle =>
      _zh ? '免费 AI 点数已用完' : 'Free AI credits used up';
  String get assistantQuotaEmptyBody => _zh
      ? '今天的免费点数已用完，购买 AI 点数包即可继续使用。'
      : 'Today\'s free credits are used up. Buy an AI credit pack to keep going.';
  String get assistantQuotaGoBuy => _zh ? '去购买' : 'Buy now';
  String get assistantReplyHint => _zh ? '回复 HostBox' : 'Reply to HostBox';
  String get assistantMicLabel => _zh ? '语音输入' : 'Voice input';
  String get assistantSend => _zh ? '发送' : 'Send';
  String get assistantVoiceSoon =>
      _zh ? '语音输入即将上线' : 'Voice input is coming soon';
  String get assistantSeeAll => _zh ? '查看全部' : 'See all';
  String get assistantShowLess => _zh ? '收起' : 'Show less';
  String get assistantSelectAll => _zh ? '全选' : 'Select all';
  String get assistantSelectOne =>
      _zh ? '至少选择一个任务' : 'Select at least one task';
  String get assistantPlanAccepted => _zh ? '计划已接受' : 'Plan accepted';
  String get assistantPickDaysHint =>
      _zh ? '在日历里选择日期' : 'Pick dates in Calendar';
  String get assistantCopied => _zh ? '已复制' : 'Copied';
  String get assistantStartOver => _zh ? '重新开始' : 'Start over';
  String get assistantPickDays => _zh ? '选择日期' : 'Pick days';

  String assistantSubtasksAdded(int n) =>
      _zh ? '已添加 $n 个子任务' : (n == 1 ? '1 subtask added' : '$n subtasks added');
  String assistantTasksAdded(int n) => _zh
      ? '已添加 $n 个任务到收件箱'
      : (n == 1 ? '1 task added to Inbox' : '$n tasks added to Inbox');
  String assistantMoved(int n) =>
      _zh ? '已移动 $n 个任务' : (n == 1 ? '1 task moved' : '$n tasks moved');
  String assistantFoundTasks(int n) =>
      _zh ? '识别出 $n 个任务' : (n == 1 ? 'Found 1 task' : 'Found $n tasks');
  String assistantCharacters(int n) => _zh ? '$n 个字符' : '$n characters';
  String assistantAddSubtasks(int n) =>
      _zh ? '添加 $n 个子任务' : (n == 1 ? 'Add 1 subtask' : 'Add $n subtasks');
  String assistantAddTasksInbox(int n) => _zh
      ? '添加 $n 个任务到收件箱'
      : (n == 1 ? 'Add 1 task to Inbox' : 'Add $n tasks to Inbox');
  String assistantMoveTasks(int n) => _zh ? '移动 $n 个任务' : 'Move $n tasks';
  String assistantChipKept(int n) => _zh ? '保留 $n 项' : '$n kept';
  String assistantChipFromYesterday(int n) =>
      _zh ? '昨天 $n 项' : '$n from yesterday';
  String assistantChipFocus(int n) =>
      _zh ? '$n 个专注块' : (n == 1 ? '1 focus block' : '$n focus blocks');
  String assistantDuration(int minutes) => _zh ? '$minutes 分钟' : '$minutes min';
  String assistantPlanningDay(DateTime day) => _zh
      ? '正在规划${weekdayShort(day)}'
      : 'Planning ${_weekdayLongEn(day.weekday)}';
  String assistantProposalTitle(DateTime day) => _zh
      ? '这是你的${weekdayShort(day)}'
      : 'Here is your ${_weekdayLongEn(day.weekday)}';
  String get assistantPlanFailed =>
      _zh ? '没能生成计划，请再试一次' : 'Could not build a plan. Try again.';
  String get assistantPlanRetry => _zh ? '重试' : 'Retry';
  String get assistantPlanEmpty =>
      _zh ? '今天没有可排的任务' : 'Nothing to schedule today';

  /// H04 的总结行：步数与总时长都从当前建议列表实时算，点「精简步骤」
  /// 或取消勾选后文案会跟着变。
  String assistantBreakSummary(int steps, int minutes) => _zh
      ? '共 $steps 步，大约 ${_focusMinutesCn(minutes)}。'
            '先订位，周六的桌子很快就没了。'
      : '$steps steps, about ${_focusMinutesEn(minutes)} in total. '
            'Booking first, since Saturday tables go fast.';

  /// H06 的勾选结果行：移满 3 项才刚好放进 5 小时空档。
  String assistantRebalanceFit(int moved) => moved >= 3
      ? (_zh
            ? '周四降到 5 小时，正好放进空档'
            : 'Thursday drops to 5h and fits your free time')
      : (_zh
            ? '再移 ${3 - moved} 项就放得下'
            : 'Move ${3 - moved} more to fit your free time');

  /// 真实 Rebalance 的勾选结果行。
  String assistantRebalanceSelected(int n) =>
      _zh ? '已选择 $n 项调整' : (n == 1 ? '1 move selected' : '$n moves selected');
  String get assistantRebalanceEmpty =>
      _zh ? '暂时没有需要移动的任务' : 'Nothing needs to move right now';

  /// H07 应用 AI 给出的动作。
  String get assistantApplyActions => _zh ? '应用这些调整' : 'Apply these changes';
  String assistantActionsApplied(int n) =>
      _zh ? '已应用 $n 项调整' : (n == 1 ? '1 change applied' : '$n changes applied');
  String get assistantActionMove => _zh ? '移动' : 'Move';
  String get assistantActionComplete => _zh ? '完成' : 'Complete';
  String get assistantActionPriority => _zh ? '优先级' : 'Priority';
  String get assistantActionCreate => _zh ? '新建' : 'Create';

  /// H 分区的固定文案。数据层只存 key，切语言时在这里解析。
  String assistantText(String key) => switch (key) {
    'ai_generated' => _zh ? 'AI生成' : 'AI-generated',
    'action_plan' => _zh ? '规划我的一天' : 'Plan my day',
    'action_plan_sub' => _zh ? '把任务排进会议之间' : 'Fit tasks around meetings',
    'action_break' => _zh ? '拆解任务' : 'Break down a task',
    'action_break_sub' => _zh ? '变成具体步骤' : 'Turn it into steps',
    'action_brain' => _zh ? '倾倒大脑' : 'Brain dump',
    'action_brain_sub' => _zh ? '把随手记变成任务' : 'Messy notes to tasks',
    'action_rebalance' => _zh ? '重新平衡' : 'Rebalance',
    'action_rebalance_sub' => _zh ? '修复过载的一天' : 'Fix an overloaded day',
    'recent' => _zh ? '最近' : 'Recent',
    'overview_question' =>
      _zh ? '帮我看看今天的情况，最该先做什么？' : 'Look at my day — what should I do first?',
    'planning_wed' => _zh ? '正在规划周三' : 'Planning Wednesday',
    'about_seconds' => _zh ? '大约 5 秒' : 'About 5 seconds',
    'step_calendar' => _zh ? '读取今天的工作时间' : 'Read your working hours',
    'step_tasks' =>
      _zh ? '检查今天的任务与优先级' : 'Checked today’s tasks and priorities',
    'step_focus' => _zh ? '正在寻找最佳专注时段' : 'Finding your best focus window',
    'step_place' => _zh ? '把任务排进休息之间' : 'Placing tasks around breaks',
    'draft_plan' => _zh ? '计划草稿' : 'Draft plan',
    'here_wed' => _zh ? '这是你的周三' : 'Here is your Wednesday',
    'plan_summary' =>
      _zh
          ? '6 个任务排进 2 个会议之间。10:30 到 12:00 留给深度工作，'
                '昨天没做完的 2 个小任务放在 9:30。'
          : '6 tasks fit around 2 meetings. I kept 10:30 to 12:00 for deep work '
                'and slotted 2 quick tasks from yesterday at 9:30.',
    'timeline_standup' => _zh ? '站会' : 'Standup',
    'timeline_meeting' => _zh ? '会议' : 'Meeting',
    'timeline_quick' => _zh ? '昨天没做完的 2 个小任务' : '2 quick tasks from yesterday',
    'timeline_deep' => _zh ? '深度工作：Q4 发布简报' : 'Deep work: Q4 launch brief',
    'timeline_lunch' => _zh ? '午餐' : 'Lunch',
    'timeline_review' => _zh ? '审阅首页文案' : 'Review homepage copy',
    'timeline_design_review' => _zh ? '设计评审' : 'Design review',
    'timeline_invoice' => _zh ? '给 Northwind 发发票' : 'Send invoice to Northwind',
    'kept_badge' => _zh ? '保留' : 'Kept',
    'min_15' => _zh ? '15 分钟' : '15 min',
    'min_90' => _zh ? '90 分钟' : '90 min',
    'undo' => _zh ? '撤销' : 'Undo',
    'accept_plan' => _zh ? '接受计划' : 'Accept plan',
    'break_title' => _zh ? '拆解' : 'Break down',
    'maya_title' => _zh ? '安排 Maya 的生日晚餐' : "Plan Maya's birthday dinner",
    'maya_meta' => _zh ? '个人 · 11 月 15 日，周六' : 'Personal · Sat, Nov 15',
    'step_table' =>
      _zh ? '在 Nostrana 订 6 人桌' : 'Book a table for 6 at Nostrana',
    'step_cake' =>
      _zh ? '在 Lauretta Jean’s 订蛋糕' : "Order the cake from Lauretta Jean's",
    'step_invite' => _zh ? '在群里发邀请' : 'Send invite to the group chat',
    'step_gift' => _zh ? '取礼物和贺卡' : 'Pick up gift and card',
    'step_diet' => _zh ? '和客人确认忌口' : 'Confirm dietary needs with guests',
    'due_today' => _zh ? '今天' : 'Today',
    'due_thu' => _zh ? '周四' : 'Thu',
    'due_fri' => _zh ? '周五' : 'Fri',
    'due_fri_strong' => _zh ? '周五截止' : 'Due Fri',
    'due_next_week' => _zh ? '下周' : 'Next week',
    'due_sun_600' => _zh ? '周日 18:00' : 'Sun 6:00 PM',
    'fewer_steps' => _zh ? '精简步骤' : 'Fewer steps',
    'add_times' => _zh ? '补充时间' : 'Add times',
    'hide_times' => _zh ? '隐藏时间' : 'Hide times',
    'refreshed' => _zh ? '建议已刷新' : 'Suggestions refreshed',
    'brain_title' => _zh ? '倾倒大脑' : 'Brain dump',
    'brain_sample' =>
      _zh
          ? '要打电话给房东说水槽的事，下周找个时间带 Ollie 看兽医，'
                '周五前把报销做完！！还要买咖啡滤纸，记得妈妈周日晚上 6 点航班落地'
          : "need to call the landlord about the sink, get Ollie a vet appointment "
                'sometime next week, finish expense report before friday!! also buy '
                "coffee filters and remember Mom's flight lands sunday 6pm",
    'task_landlord' => _zh ? '打电话给房东说水槽' : 'Call landlord about the sink',
    'task_vet' => _zh ? '带 Ollie 看兽医' : 'Book vet appointment for Ollie',
    'task_expense' => _zh ? '完成报销' : 'Finish expense report',
    'task_filters' => _zh ? '买咖啡滤纸' : 'Buy coffee filters',
    'task_mom' => _zh ? '去 PDX 接妈妈' : 'Pick up Mom at PDX',
    'project_home' => _zh ? '家庭' : 'Home',
    'project_personal' => _zh ? '个人' : 'Personal',
    'project_studio' => 'Studio',
    'project_errands' => _zh ? '杂事' : 'Errands',
    'rebalance_title' => _zh ? '重新平衡' : 'Rebalance',
    'overbooked_title' => _zh ? '周四排太满了' : 'Thursday is overbooked',
    'overbooked_meta' =>
      _zh ? '5 小时空档里塞了 7 小时 30 分的任务' : '7h 30m of tasks in 5h of free time',
    'free_5h' => _zh ? '5 小时空档' : '5h free',
    'over_2h30' => _zh ? '超出 2 小时 30 分' : '+2h 30m over',
    'move_these' => _zh ? '移动这些任务就放得下' : 'Move these to make it fit',
    'row_wiki' => _zh ? '更新团队 wiki' : 'Update team wiki',
    'row_wiki_meta' => _zh ? '1 小时 周四 → 周一' : '1h Thu → Mon',
    'row_inbox' => _zh ? '清空收件箱' : 'Inbox zero session',
    'row_inbox_meta' => _zh ? '45 分钟 周四 → 周五' : '45m Thu → Fri',
    'row_figma' => _zh ? '清理 Figma 文件' : 'Clean up Figma files',
    'row_figma_meta' => _zh ? '45 分钟 周四 → 下周' : '45m Thu → Next week',
    'row_retro' => _zh ? '准备回顾演示稿' : 'Prep slides for retro',
    'row_retro_meta' => _zh ? '1 小时 周四 → 留下' : '1h Thu → Stays',
    'not_now' => _zh ? '暂不' : 'Not now',
    'chat_push' => _zh ? '哪些可以推到下周？' : 'What can I push to next week?',
    'chat_intro' =>
      _zh
          ? '这 3 项本周没有截止日期，也没有人在等：'
          : 'These 3 have no deadline this week and nobody is waiting on them:',
    'chat_free' =>
      _zh
          ? '这样周五前能空出 2 小时 15 分。要我把它们移到周一吗？'
          : 'That frees 2h 15m before Friday. Want me to move them to Monday?',
    'move_monday' => _zh ? '移到周一' : 'Move to Monday',
    'moved_monday' => _zh ? '已移到周一' : 'Moved to Monday',
    'chat_thanks' =>
      _zh ? '已移动。这一周轻松多了。' : 'Moved. Your week just got lighter.',
    'chat_generic' =>
      _zh
          ? '收到。在你确认之前我不会改动任何东西。'
          : 'On it. I will keep everything unchanged until you accept.',
    'chat_task_wiki' => _zh ? '更新团队 wiki' : 'Update team wiki',
    'chat_meta_1h' => _zh ? '1 小时' : '1h',
    'chat_task_figma' => _zh ? '清理 Figma 文件' : 'Clean up Figma files',
    'chat_meta_45m' => _zh ? '45 分钟' : '45m',
    'chat_task_tax' => _zh ? '整理税务收据' : 'Sort tax receipts',
    'chat_meta_30m' => _zh ? '30 分钟' : '30m',
    'helpful' => _zh ? '有帮助' : 'Helpful',
    'not_helpful' => _zh ? '没帮助' : 'Not helpful',
    'copy' => _zh ? '复制' : 'Copy',
    'retry' => _zh ? '重试' : 'Try again',
    _ => key,
  };

  String get captureSectionBrief => _zh ? '简报' : 'Brief';
  String get captureNoActivity => _zh ? '还没有动态' : 'No activity yet';

  /// C07 日期行的值：`Today, 1:00 PM` / `今天 13:00`。
  String captureDateValue(DateTime date, DateTime today, TimeOfDay? time) {
    final bool isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    final String day = isToday ? captureScheduleToday : calendarDateShort(date);
    return time == null ? day : '$day, ${this.time(time)}';
  }

  String get captureSubtasks => _zh ? '子任务' : 'Subtasks';
  String get captureSuggestedBy => _zh ? 'HostBox建议' : 'Suggested by HostBox';
  String get captureAddSubtask => _zh ? '添加子任务' : 'Add subtask';
  String get captureAdd => _zh ? '添加' : 'Add';
  String get captureSubtasksAndFiles => _zh ? '子任务与文件' : 'Subtasks & files';
  String get captureFilesLinks => _zh ? '文件与链接' : 'Files & links';
  String get captureAddFileLink => _zh ? '添加文件或链接' : 'Add file or link';
  String get captureUploadFile => _zh ? '上传文件' : 'Upload file';
  String get captureAddLink => _zh ? '添加链接' : 'Add link';
  String get captureLinkHint => _zh ? '粘贴一个链接' : 'Paste a link';
  String get captureLinkMeta => _zh ? '链接' : 'Link';
  String get captureFilePickerUnavailable =>
      _zh ? '当前设备无法打开文件选择器' : 'File picker is not available';
  String captureFileMeta(int? bytes) {
    final String size = bytes == null ? '' : ' · ${_fileSize(bytes)}';
    return '${_zh ? '文件' : 'File'}$size';
  }

  String _fileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
    return '$bytes B';
  }

  String get captureActivity => _zh ? '动态' : 'Activity';
  String get captureWriteComment => _zh ? '写评论…' : 'Write a comment';
  String get captureJustNow => _zh ? '刚刚' : 'Just now';
  String get captureYou => _zh ? '你' : 'You';
  String get captureActivityNotifyOn =>
      _zh ? '已开启任务动态提醒' : 'Activity notifications on';
  String get captureActivityNotifyOff =>
      _zh ? '已关闭任务动态提醒' : 'Activity notifications off';
  String get captureNewSubtaskHint => _zh ? '子任务内容' : 'Subtask';
  String get captureNewCommentHint => _zh ? '写下评论' : 'Write a comment';
  String get captureOpenFile => _zh ? '正在打开文件' : 'Opening file';
  String get captureFileSizeHint => _zh ? '最大 20 MB' : 'Up to 20 MB';
  String get captureAttachmentUploading =>
      _zh ? '正在上传附件…' : 'Uploading attachment…';
  String get captureAttachmentFailed =>
      _zh ? '附件上传失败，请重试' : 'Upload failed, please retry';
  String get captureActivityLoadFailed =>
      _zh ? '动态加载失败，请重试' : 'Could not load activity';
  String get captureDelete => _zh ? '删除' : 'Delete';
  String get captureCommentDeleteConfirm =>
      _zh ? '删除这条评论？' : 'Delete this comment?';
  String get captureAttachmentDeleteConfirm =>
      _zh ? '删除这个附件？' : 'Delete this attachment?';
  String get captureAttachmentDownloading =>
      _zh ? '正在准备附件…' : 'Preparing attachment…';
  String captureAttachmentMeta(int bytes, String? uploader) {
    final String size = _fileSize(bytes);
    return uploader == null || uploader.isEmpty ? size : '$size · $uploader';
  }

  String get captureDoneTasks => _zh ? '任务已完成' : 'Task completed';

  /// 其他任务没有设计稿里的完整示例内容时，详情页不画空段落。
  String get captureNoDescription => _zh ? '还没有描述' : 'No description yet';

  String get taskDetailAddDescription => _zh ? '添加描述' : 'Add description';
  String get taskDetailHighlight => _zh ? '标记重点' : 'Mark key';
  String get taskDetailDescriptionTitle => _zh ? '任务描述' : 'Task description';
  String get taskDetailTitleHint => _zh ? '任务名称' : 'Task name';
  String get taskDetailTitleEmpty => _zh ? '任务名称不能为空' : 'Task name is required';
  String get taskDetailRenameHint => _zh ? '回车保存' : 'Press enter to save';
  String get taskDetailFocusReason =>
      _zh ? '入选当前焦点的理由' : 'Why it’s in today’s focus';

  /// C07–C09 的示例内容与固定文案。数据层只存 key，切语言时在这里解析。
  String taskDetailText(String key) => switch (key) {
    'priority_urgent' => _zh ? '紧急' : 'Urgent',
    'priority_high' => _zh ? '高' : 'High',
    'priority_medium' => _zh ? '中' : 'Medium',
    'priority_none' => _zh ? '无' : 'None',
    'repeat_never' => _zh ? '从不' : 'Never',
    'repeat_every_day' => _zh ? '每天' : 'Every day',
    'repeat_every_weekday' => _zh ? '每个工作日' : 'Every weekday',
    'repeat_every_week' => _zh ? '每周' : 'Every week',
    'repeat_every_month' => _zh ? '每月' : 'Every month',
    'repeat_custom' => _zh ? '自定义' : 'Custom',
    'repeat_sub_weekday' => _zh ? '周一到周五' : 'Mon to Fri',
    'repeat_sub_on_weekday' => _zh ? '每周三' : 'On Wednesday',
    'repeat_sub_on_day' => _zh ? '每月 12 日' : 'On the 12th',
    'q4_description' =>
      _zh ? '给团队的一页纸：目标、受众、三个发布节点，以及我们需要设计交付的内容，11 月 21 日前完成。' : 'One page for the team: goals, audience, three launch moments and what we need from design by Nov 21.',
    'q4_sub_collect' => _zh ? '收集 Jonah 的目标' : 'Collect goals from Jonah',
    'q4_sub_outline' => _zh ? '列出三个发布节点' : 'Outline three launch moments',
    'q4_sub_audience' => _zh ? '撰写受众部分' : 'Write audience section',
    'q4_sub_share' => _zh ? '在 #launch 分享草稿' : 'Share draft in #launch',
    'q4_suggest_timeline' => _zh ? '添加发布时间表' : 'Add launch timeline table',
    'q4_suggest_legal' => _zh ? '列出待法务确认的问题' : 'List open questions for legal',
    _ => key,
  };

  /// 12 小时制紧凑写法：`4pm` / `4:30pm`；中文保持 24 小时制。
  String _timeCompact(TimeOfDay value) {
    if (_zh) return timeShort(value);
    final int h = value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod;
    final String mm = value.minute == 0
        ? ''
        : ':${value.minute.toString().padLeft(2, '0')}';
    return '$h$mm${value.period == DayPeriod.am ? 'am' : 'pm'}';
  }
}
