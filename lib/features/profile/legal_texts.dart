/// 隐私政策 / 用户协议的正文。
///
/// 国内应用商店要求 App 内可随时查阅这两份文件，先随包内置一份完整结构的
/// 通用文本；正式上架前仍需法务按实际数据实践逐条核对后替换。
class LegalSection {
  const LegalSection(this.heading, this.body);

  final String heading;
  final String body;
}

abstract final class LegalTexts {
  static List<LegalSection> privacy(bool zh) => zh ? _privacyZh : _privacyEn;
  static List<LegalSection> terms(bool zh) => zh ? _termsZh : _termsEn;

  static const List<LegalSection> _privacyZh = <LegalSection>[
    LegalSection(
      '我们收集的信息',
      '为了提供待办、日程与提醒服务，我们会处理你主动填写的账号信息（邮箱、手机号）、'
          '任务与日程内容，以及设备型号、系统版本和崩溃日志等保障服务运行所必需的信息。',
    ),
    LegalSection(
      '信息的使用',
      '上述信息仅用于提供服务、保障账号安全、改进产品体验和响应你的反馈，'
          '不会用于与上述目的无关的用途。',
    ),
    LegalSection(
      '信息的共享',
      '除法律法规要求或取得你的单独同意外，我们不会向第三方提供你的个人信息；'
          '接入第三方服务前会在「隐私设置」中向你说明。',
    ),
    LegalSection(
      '数据存储与安全',
      '我们采取加密传输、访问控制等措施保护你的数据。注销账号后，'
          '我们将删除或匿名化处理你的个人信息，法律法规另有要求的除外。',
    ),
    LegalSection(
      '你的权利',
      '你可以在「安全中心」查看、更正个人信息或注销账号，'
          '也可以在「隐私设置」中关闭个性化推荐与使用数据统计。',
    ),
    LegalSection('未成年人保护', '若你是未成年人，请在监护人指导下使用本产品并提供个人信息。'),
    LegalSection(
      '政策更新与联系我们',
      '本政策更新时会在 App 内提示，继续使用即表示你接受更新后的政策。'
          '如有疑问，请通过「意见反馈」联系我们。',
    ),
  ];

  static const List<LegalSection> _termsZh = <LegalSection>[
    LegalSection(
      '服务内容',
      'HostBox提供任务记录、日程安排、提醒、习惯与专注等功能，'
          '帮助你管理日常事项。',
    ),
    LegalSection(
      '账号注册与安全',
      '你可以使用邮箱验证码或邮箱 / 手机号加密码登录。请妥善保管账号信息，'
          '因保管不善造成的损失由你自行承担。',
    ),
    LegalSection('用户行为规范', '不得利用本服务发布违法信息、干扰服务正常运行或侵害他人合法权益。'),
    LegalSection('知识产权', 'App 的界面、图标与文案等归 HostBox 所有；你创建的任务与内容归你所有。'),
    LegalSection('订阅与付费', '若购买 Pro 订阅，费用、试用期与续订规则以购买页面展示为准。'),
    LegalSection(
      '免责声明',
      '因网络、设备故障或不可抗力导致的服务中断，我们将尽力恢复，'
          '但不承担由此产生的间接损失。',
    ),
    LegalSection('协议变更', '我们可能更新本协议，更新后会在 App 内公示；继续使用视为接受更新后的协议。'),
    LegalSection('其他', '本协议适用中华人民共和国法律。'),
  ];

  static const List<LegalSection> _privacyEn = <LegalSection>[
    LegalSection(
      'Information we collect',
      'To provide tasks, calendar and reminders we process the account details you '
          'enter (email, phone), your task and schedule content, plus device model, '
          'OS version and crash logs needed to keep the service running.',
    ),
    LegalSection(
      'How we use information',
      'This information is used only to provide the service, protect your account, '
          'improve the product and respond to feedback.',
    ),
    LegalSection(
      'Sharing',
      'We do not provide your personal information to third parties unless required '
          'by law or with your separate consent. Third-party services are disclosed '
          'in Privacy settings before they are connected.',
    ),
    LegalSection(
      'Storage and security',
      'We use encrypted transfer and access controls to protect your data. After you '
          'delete your account we delete or anonymise your personal information, '
          'except where the law requires otherwise.',
    ),
    LegalSection(
      'Your rights',
      'You can view or correct your personal info and delete your account in Security '
          'center, and turn off personalisation or analytics in Privacy settings.',
    ),
    LegalSection(
      'Minors',
      'If you are a minor, please use HostBox and provide personal information under '
          'the guidance of a guardian.',
    ),
    LegalSection(
      'Updates and contact',
      'We notify you in the app when this policy changes; continued use means you '
          'accept the updated policy. Reach us through Send feedback.',
    ),
  ];

  static const List<LegalSection> _termsEn = <LegalSection>[
    LegalSection(
      'The service',
      'HostBox provides tasks, calendar, reminders, habits and focus tools to help you '
          'manage your day.',
    ),
    LegalSection(
      'Account and security',
      'You can log in with an email code or an email / phone number and password. '
          'Keep your credentials safe; losses caused by poor custody are your own.',
    ),
    LegalSection(
      'Acceptable use',
      'Do not use the service to post unlawful content, disrupt the service or '
          'infringe the rights of others.',
    ),
    LegalSection(
      'Intellectual property',
      'The app interface, icons and copy belong to HostBox. Tasks and content you '
          'create remain yours.',
    ),
    LegalSection(
      'Subscriptions',
      'If you buy HostBox Pro, pricing, trial length and renewal terms are shown on '
          'the purchase screen.',
    ),
    LegalSection(
      'Disclaimer',
      'If network, device or force-majeure issues interrupt the service we will work '
          'to restore it, but we are not liable for indirect losses.',
    ),
    LegalSection(
      'Changes',
      'We may update these terms and will announce changes in the app. Continued use '
          'means you accept the updated terms.',
    ),
    LegalSection(
      'Governing law',
      'These terms are governed by the laws of the PRC.',
    ),
  ];
}
