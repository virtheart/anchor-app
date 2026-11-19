/// 隐私政策 / 用户协议的正文。
///
/// 国内应用商店要求 App 内可随时查阅这两份文件。内容与官网
/// hostbox.virtheart.com/privacy 与 /terms 保持一致（节选要点版），
/// 正式上架前如需调整，应同时更新官网与此处。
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
      '我们只收集为提供服务所必需的信息：你主动填写的邮箱 / 手机号、昵称与密码'
          '（仅以 scrypt 加盐散列保存）；设备名称、平台类型、IP 地址与登录时间'
          '（IP 仅用于安全与限流，不用于定位）；你创建的任务、日程与提醒内容；'
          '以及必要的会员订单、客服留言与安全运营日志。',
    ),
    LegalSection(
      'AI 助手数据',
      '当你主动使用 AI 助手的对话、规划、任务拆解、灵感整理或日程重排功能时，'
          '我们会将你输入的提示内容，以及完成该功能所必需的任务标题、描述、日期与'
          '对话上下文，发送给我们接入的大语言模型服务方用于实时生成。AI 生成内容'
          '在界面上以「AI生成」标识持续标注；我们不会将你的任务内容用于训练模型，'
          '也不允许服务方将其用于自身训练。',
    ),
    LegalSection(
      '我们不会收集的信息',
      '不读取通讯录、短信、相册、麦克风、摄像头或剪贴板，不采集 GPS 等精确定位；'
          '不上传或保存你的屏幕内容与键盘输入。Windows 版全屏提醒的模糊背景仅在'
          '本机内存中处理，不落盘、不上传。客户端未集成广告或统计 SDK。',
    ),
    LegalSection(
      '后台自启动与关联启动',
      '到点提醒需要系统闹钟在应用退出后继续工作。只有你在「设置 - 通知 - 后台提醒（自启动）」'
          '中明确开启后，我们才会为已创建的任务 / 习惯排期系统闹钟；到点时由系统通知或全屏提醒'
          '页唤起应用。设备重启或系统时间变更后，我们会在此前取得同意的前提下恢复排期，'
          '以保证提醒不丢失。该能力默认关闭，你可以随时在上述设置中关闭；关闭后不再排期后台'
          '闹钟，也不会由闹钟拉起应用。我们不会因自启动收集额外个人信息，也不会关联启动第三方 App。',
    ),
    LegalSection(
      '信息的使用',
      '上述信息仅用于账号注册登录、多设备同步、处理订单与售后、保障服务安全'
          '（登录限流、异常检测、操作审计）以及响应你的咨询与投诉，'
          '不会用于自动化决策、用户画像或广告投放。',
    ),
    LegalSection(
      '信息的共享',
      '我们不出售、出租或交换你的个人信息。仅在以下情形共享必要信息：'
          '支付宝（支付与退款）、邮件服务商（验证码与通知）、模型服务方（AI 助手实时生成）、'
          '云基础设施服务商，以及法律法规要求或取得你单独同意的情形。',
    ),
    LegalSection(
      '数据存储与安全',
      '数据存储于我们自行运营、部署在受控网络环境中的服务器，数据库不对公网开放。'
          '传输使用 HTTPS / WSS 加密，支付密钥与邮件密码使用 AES-256-GCM 加密保存。'
          '运营后台不展示任务标题与完整 IP。注销账号后，你的个人信息将被删除或匿名化，'
          '法律法规另有要求的除外。',
    ),
    LegalSection(
      '你的权利',
      '你有权访问、更正、补充与删除个人信息，撤回授权同意，注销账号，'
          '或要求我们解释处理规则。你可以登录网页控制台管理账号、设备与历史记录；'
          '如需注销账号或行使其他权利，请发送邮件至 support@virtheart.com，'
          '我们将在核验身份后 15 个工作日内处理。',
    ),
    LegalSection(
      '未成年人保护',
      'HostBox 面向一般用户，不面向未满 14 周岁的儿童。若你是未成年人，'
          '请在监护人指导下使用本产品并提供个人信息。',
    ),
    LegalSection(
      '政策更新与联系我们',
      '本政策更新时会修改官网页面顶部的生效日期，重大变更通过站内公告或邮件通知；'
          '继续使用即表示接受更新后的政策。如有疑问，请发送邮件至 support@virtheart.com。'
          '完整版见 hostbox.virtheart.com/privacy。',
    ),
  ];

  static const List<LegalSection> _termsZh = <LegalSection>[
    LegalSection(
      '服务内容',
      'HostBox 提供任务记录、日程安排、提醒、专注计时、习惯打卡、多人协作与 AI 助手规划等功能，'
          '帮助你管理日常事项。具体功能以客户端实际版本为准。',
    ),
    LegalSection(
      '账号注册与安全',
      '你可以使用邮箱或手机号验证码、或账号密码登录。请妥善保管账号与验证码，'
          '因保管不善造成的损失由你自行承担；发现账号被盗用应及时联系我们。',
    ),
    LegalSection(
      '用户行为规范',
      '不得利用本服务制作、存储或传播违法信息，不得侵害他人合法权益，'
          '不得干扰服务正常运行或绕过技术限制；协作中分享的内容不得侵犯他人权利。',
    ),
    LegalSection(
      '知识产权',
      'App 的界面、图标与文案等归 HostBox 所有；你创建的任务、项目与内容归你所有。'
          '你不主张对 AI 生成内容的所有权，也不得删除、篡改其「AI生成」标识。',
    ),
    LegalSection(
      'AI 助手说明',
      'AI 助手基于大语言模型生成内容，仅供你参考，可能存在不准确或过时之处；'
          '涉及创建或修改任务的操作仍需你确认。使用时会向模型服务方发送必要的提示词与任务上下文，'
          '详见隐私政策。',
    ),
    LegalSection(
      '订阅与付费',
      '若购买 Pro 订阅，费用、试用期、续订与退款规则以购买页面展示为准；'
          '支付由支付宝提供。订阅一经开通即视为服务已开始提供，法定或我们承诺可退款的情形除外。',
    ),
    LegalSection(
      '免责声明',
      '本服务按「现状」提供。因网络、设备故障或不可抗力导致的服务中断或数据丢失，'
          '我们将尽力恢复，但不承担间接损失。我们不对 AI 生成内容的准确性作担保。',
    ),
    LegalSection(
      '协议变更',
      '我们可能更新本协议，更新后会在官网页面修改生效日期；继续使用视为接受更新后的协议。',
    ),
    LegalSection(
      '其他',
      '本协议适用中华人民共和国法律。完整版见 hostbox.virtheart.com/terms。',
    ),
  ];

  static const List<LegalSection> _privacyEn = <LegalSection>[
    LegalSection(
      'Information we collect',
      'We only collect what is necessary to provide the service: the email / phone, '
          'display name and password you enter (stored only as a salted scrypt hash); '
          'device name, platform, IP address and login time (IP is used only for '
          'security and rate limiting, never for location); the tasks, schedules and '
          'reminders you create; and limited membership, support and security logs.',
    ),
    LegalSection(
      'AI assistant data',
      'When you actively use the AI assistant for chat, planning, task breakdown, '
          'brain dump or schedule rebalancing, we send your prompt and the task '
          'context needed to fulfil the request (titles, descriptions, dates and '
          'conversation context) to our model provider for real-time generation. '
          'AI-generated content is marked with an "AI generated" label. We never use '
          'your task content to train models, nor allow the provider to do so.',
    ),
    LegalSection(
      'Information we do not collect',
      'We do not read contacts, SMS, photos, microphone, camera or clipboard, and do '
          'not collect precise GPS location. We do not upload or store your screen '
          'content or keystrokes. The blurred background of the Windows full-screen '
          'reminder is processed in local memory only. No advertising or analytics SDK.',
    ),
    LegalSection(
      'Background start and associated launch',
      'Timely reminders need system alarms to keep working after you leave the app. Only after '
          'you explicitly turn on "Settings - Notifications - Background reminders" do we '
          'schedule alarms for your tasks and habits; when they fire, a system notification or '
          'the full-screen reminder page brings the app forward. After a device reboot or a system '
          'time change we restore those alarms under the same consent so reminders are not lost. '
          'This is off by default and you can turn it off at any time in the same setting; once off, '
          'we stop scheduling background alarms and will not launch the app from them. We do not '
          'collect extra personal data through this behaviour and never launch third-party apps.',
    ),
    LegalSection(
      'How we use information',
      'Information is used only for account sign-in, multi-device sync, order and '
          'after-sales handling, service security (rate limiting, anomaly detection, '
          'audit logs) and responding to your enquiries. We do not use it for automated '
          'decision-making, profiling or advertising.',
    ),
    LegalSection(
      'Sharing',
      'We do not sell, rent or trade your personal information. We share only what is '
          'necessary with Alipay (payments), our email provider (codes and notices), '
          'the model provider (real-time AI generation), cloud infrastructure providers, '
          'or where required by law or with your separate consent.',
    ),
    LegalSection(
      'Storage and security',
      'Data is stored on servers we operate in controlled networks; the database is '
          'not exposed to the public internet. Transfer uses HTTPS / WSS; payment keys '
          'and mail passwords are encrypted with AES-256-GCM. The admin console does '
          'not display task titles or full IP addresses. After account deletion your '
          'data is deleted or anonymised, except where the law requires otherwise.',
    ),
    LegalSection(
      'Your rights',
      'You may access, correct, supplement and delete your personal information, '
          'withdraw consent, delete your account, or ask us to explain our processing. '
          'Manage your account, devices and history in the web console; to delete your '
          'account, email support@virtheart.com and we will respond within 15 business '
          'days after verifying your identity.',
    ),
    LegalSection(
      'Minors',
      'HostBox is intended for general users and not for children under 14. If you '
          'are a minor, please use it under the guidance of a guardian.',
    ),
    LegalSection(
      'Updates and contact',
      'Updates change the effective date on the website; major changes are announced '
          'in-app or by email, and continued use means acceptance. For questions, email '
          'support@virtheart.com. Full text: hostbox.virtheart.com/privacy.',
    ),
  ];

  static const List<LegalSection> _termsEn = <LegalSection>[
    LegalSection(
      'The service',
      'HostBox provides tasks, calendar, reminders, focus timer, habits, collaboration '
          'and an AI planning assistant to help you manage your day. Features may evolve.',
    ),
    LegalSection(
      'Account and security',
      'You can log in with an email or phone code, or with a password. Keep your '
          'credentials safe; losses caused by poor custody are your responsibility.',
    ),
    LegalSection(
      'Acceptable use',
      'Do not use the service to create, store or spread unlawful content, infringe '
          'others\' rights, disrupt the service or bypass technical limits.',
    ),
    LegalSection(
      'Intellectual property',
      'The interface, icons and copy belong to HostBox. Tasks and content you create '
          'remain yours. You must not remove or tamper with the "AI generated" label.',
    ),
    LegalSection(
      'AI assistant',
      'The assistant generates content with a language model for your reference only; '
          'it may be inaccurate or outdated, and creating or modifying tasks still '
          'requires your confirmation. Your prompt and necessary task context are sent '
          'to the model provider — see the Privacy Policy.',
    ),
    LegalSection(
      'Subscriptions',
      'For HostBox Pro, pricing, trial and renewal terms are shown on the purchase '
          'screen. Payment is provided by Alipay. A subscription is deemed delivered '
          'once activated, except where a refund is required by law or promised by us.',
    ),
    LegalSection(
      'Disclaimer',
      'The service is provided "as is". We will work to restore service interrupted by '
          'network, device or force-majeure issues, but are not liable for indirect '
          'losses. We make no warranty as to AI-generated content.',
    ),
    LegalSection(
      'Changes',
      'We may update these terms and will change the effective date on the website. '
          'Continued use means you accept the updated terms.',
    ),
    LegalSection(
      'Governing law',
      'These terms are governed by the laws of the PRC. Full text: hostbox.virtheart.com/terms.',
    ),
  ];
}
