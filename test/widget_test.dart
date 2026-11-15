import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/email_validator.dart';
import 'package:anchor_app/core/login_provider.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/auth/widgets/verify_step.dart';
import 'package:anchor_app/features/home/home_destinations.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/login/login_page.dart';
import 'package:anchor_app/features/setup/setup_page.dart';
import 'package:anchor_app/features/setup/widgets/setup_button.dart';
import 'package:anchor_app/features/setup/widgets/time_picker_sheet.dart';
import 'package:anchor_app/features/splash/splash_page.dart';
import 'package:anchor_app/features/splash/widgets/splash_logo.dart';
import 'package:anchor_app/features/today/all_done_page.dart';
import 'package:anchor_app/features/today/evening_review_page.dart';
import 'package:anchor_app/features/today/loading_state_page.dart';
import 'package:anchor_app/features/today/morning_brief_page.dart';
import 'package:anchor_app/features/today/overdue_reschedule_sheet.dart';
import 'package:anchor_app/features/today/today_flow_preview.dart';
import 'package:anchor_app/features/today/today_page.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/widgets/day_ribbon.dart';
import 'package:anchor_app/features/today/widgets/offline_banner.dart';
import 'package:anchor_app/features/today/widgets/swipeable_task_card.dart';
import 'package:anchor_app/features/today/widgets/task_card.dart';
import 'package:anchor_app/features/today/widgets/today_empty_state.dart';
import 'package:anchor_app/features/today/widgets/today_section_header.dart';
import 'package:anchor_app/features/today/widgets/today_title_row.dart';
import 'package:anchor_app/features/welcome/welcome_page.dart';
import 'package:anchor_app/features/welcome/widgets/login_button.dart';
import 'package:anchor_app/features/welcome/widgets/welcome_background.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_dialog.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:anchor_app/widgets/anchor_tab_bar.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';
import 'package:anchor_app/widgets/home_indicator.dart';
import 'package:anchor_app/widgets/page_placeholder.dart';
import 'package:anchor_app/widgets/setup_ribbon.dart';

/// 与真实 MaterialApp 一致的语言配置，测试里用 locale 指定当前语言。
Widget _app(
  Locale locale,
  Widget home, {
  bool disableAnimations = false,
  // 默认不指定 theme，保留原有 51 项浅色用例的运行环境；只有深色用例
  // 才挂 AppTheme.dark，让 Theme.of(context).brightness 变成 dark。
  Brightness brightness = Brightness.light,
}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: disableAnimations
          ? (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: true),
                child: child!,
              )
          : null,
      theme: brightness == Brightness.dark ? AppTheme.dark : null,
      home: home,
    );

/// 按设计稿 402 × 874 渲染：x / y 缩放是 1:1，可以直接比对设计稿坐标。
/// 传 [size] 可以模拟别的屏幕比例（真机是 384 × 853）。
Future<void> _pumpDesign(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('en'),
  Size size = const Size(402, 874),
  bool disableAnimations = false,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(
      locale,
      home,
      disableAnimations: disableAnimations,
      brightness: brightness,
    ),
  );
  await tester.pumpAndSettle();
}

/// 共享白药丸的当前位置，用来量动画中间态。
Rect _pillRect(WidgetTester tester) =>
    tester.getRect(find.byKey(AnchorTabBar.pillKey));

/// widget test 里第一次 pump 只是让 Ticker 记下起始时间（进度仍为 0），
/// 之后每帧才真正推进；要量中间态必须先起跳再走几帧。
Future<void> _advance(WidgetTester tester, int frames) async {
  await tester.pump();
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<AuthRepository> _auth() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return AuthRepository(await SharedPreferences.getInstance());
}

void main() {
  test('语义色严格来自 Figma 设计稿', () {
    expect(AppSemanticColors.dark.bgCanvas, const Color(0xFF15161B));
    expect(AppSemanticColors.light.bgCanvas, const Color(0xFFF7F7F8));
    expect(AppSemanticColors.dark.textPrimary, const Color(0xFFFFFFFF));
    expect(AppSemanticColors.light.bgPrimary, const Color(0xFF15161B));
    expect(AppSemanticColors.dark.highlightMarker, const Color(0xFFEDCB4C));
    expect(AppSemanticColors.light.accentPurple, const Color(0xFF8366D6));
  });

  test('Welcome 背景渐变与专属色来自设计稿', () {
    expect(AppWelcomeGradient.top, const Color(0xFFFAFAFB));
    expect(AppWelcomeGradient.middle, const Color(0xFFEDEDF0));
    expect(AppWelcomeGradient.bottom, const Color(0xFFD2D3D8));
    expect(AppWelcomeGradient.stops, <double>[0.0, 0.5, 1.0]);
    expect(AppWelcomeGradient.bottomGlow, const Color(0x8CB9BAC1));
  });

  test('字体统一为 MiSans，排版 / 圆角 / 间距阶梯来自设计稿', () {
    expect(AppFonts.family, 'MiSans');
    expect(AppTextStyles.displayLarge.fontFamily, AppFonts.family);
    expect(AppTextStyles.numberHero.fontFamily, AppFonts.family);
    expect(AppTextStyles.displayLarge.fontSize, 48);
    expect(AppTextStyles.displayLarge.fontWeight, FontWeight.w600);
    expect(AppRadius.full, 999);
    expect(AppSpacing.screenMargin, 20);
    expect(AppSplashMetrics.symbolWidth, 104);
  });

  test('只支持中英文，其他语言兜底到英文', () {
    expect(AppStrings(const Locale('zh')).headlines.first, '随手记下一切。');
    expect(AppStrings(const Locale('zh', 'CN')).headlines.first, '随手记下一切。');
    expect(AppStrings(const Locale('en')).headlines.first, 'Capture anything.');
    expect(AppStrings(const Locale('ja')).headlines.first, 'Capture anything.');
    expect(AppStrings(const Locale('zh')).words.length, 5);
    expect(AppStrings(const Locale('en')).markWidths.first, 191);
  });

  test('5 组文案与 5 个词一一对应，前 3 组标题逐字来自设计稿', () {
    final AppStrings en = AppStrings(const Locale('en'));
    final AppStrings zh = AppStrings(const Locale('zh'));
    expect(en.words.length, 5);
    expect(en.headlines.length, 5);
    expect(en.subtitles.length, 5);
    expect(zh.headlines.length, 5);
    expect(zh.subtitles.length, 5);
    expect(en.headlines.sublist(0, 3), <String>[
      'Capture anything.',
      'Plan a day that fits.',
      'Focus, then finish.',
    ]);
  });

  test('Splash 入场柔光复用设计稿 Alpha overlays，时长 900ms', () {
    expect(AppSplashColors.logoGlow, AppOverlay.white40);
    expect(AppSplashColors.logoGlowTransparent, const Color(0x00FFFFFF));
    expect(SplashLogo.duration, const Duration(milliseconds: 900));
  });

  // 断言里的字面量是「禁止出现的旧品牌名」，属于检测目标，不是产品命名。
  test('产品名称统一为 Anchor 待办，中英文案都不出现设计稿原始品牌名', () {
    for (final Locale locale in <Locale>[
      const Locale('en'),
      const Locale('zh'),
    ]) {
      final AppStrings s = AppStrings(locale);
      expect(s.subtitles.first, contains('Anchor 待办'));
      expect(s.brandLabel, contains('Anchor 待办'));
      for (final String text in <String>[
        ...s.headlines,
        ...s.subtitles,
        s.brandLabel,
      ]) {
        expect(text, isNot(contains('Docket')));
      }
    }
  });

  testWidgets('自动切换间隔为 5 秒：4 秒时状态不变', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );

    expect(find.text('01'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('02'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('02'), findsOneWidget);
    expect(find.text('Plan a day that fits.'), findsOneWidget);
  });

  testWidgets('Welcome 单页：5 个状态每 5 秒上下整体同步切换', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );

    expect(find.byType(PageView), findsNothing);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('Capture anything.'), findsOneWidget);
    expect(find.text('Plan a day that fits.'), findsNothing);

    const List<String> steps = <String>['02', '03', '04', '05', '01'];
    const List<String> headlines = <String>[
      'Plan a day that fits.',
      'Focus, then finish.',
      'Review, then learn.',
      'Unwind, then reset.',
      'Capture anything.',
    ];
    for (int i = 0; i < steps.length; i++) {
      await tester.pump(const Duration(seconds: 5));
      expect(find.text(steps[i]), findsOneWidget);
      expect(find.text(headlines[i]), findsOneWidget);
    }
  });

  testWidgets('上半区域上下滑动：上滑前进、下滑后退，每次一格', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );
    await tester.pumpAndSettle(); // 跑完首次入场动画

    final Finder area = find.byKey(const Key('welcome_swipe_area'));
    expect(area, findsOneWidget);
    expect(find.text('01'), findsOneWidget);

    // 上滑一次 → 只前进一格，下半文案同步变化。
    await tester.fling(area, const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    expect(find.text('02'), findsOneWidget);
    expect(find.text('Plan a day that fits.'), findsOneWidget);
    expect(find.text('03'), findsNothing);
    expect(find.text('01'), findsNothing);

    // 下滑一次 → 只后退一格。
    await tester.fling(area, const Offset(0, 200), 1000);
    await tester.pumpAndSettle();
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsNothing);
  });

  testWidgets('手动滑动后重新计时 5 秒', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), WelcomePage(auth: AuthRepository(prefs))),
    );

    // 上滑到 02 后，用「03 是否出现」判断自动切换，不受淡出残留影响。
    await tester.fling(
      find.byKey(const Key('welcome_swipe_area')),
      const Offset(0, -200),
      1000,
    );
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('03'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('03'), findsOneWidget);
  });

  testWidgets('中文环境：Welcome 全部文案与动画词为中文', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('zh'), WelcomePage(auth: AuthRepository(prefs))),
    );

    expect(find.text('随手记下一切。'), findsOneWidget);
    expect(
      find.text('打字或说出来，Anchor 待办会自动识别日期、时间和项目。'),
      findsOneWidget,
    );
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('支付宝登录'), findsOneWidget);
    expect(find.text('通过邮箱继续'), findsOneWidget);
    expect(find.text('记录'), findsOneWidget);
    expect(find.text('WeChat'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('安排刚刚好的一天。'), findsOneWidget);
  });

  // ── 第三方登录入口（按机型切换） ───────────────────────────────────────────

  test('登录入口按机型挑：苹果 / 小米 / 其他', () {
    expect(
      LoginProviders.pick(isApple: true, vendor: ''),
      <LoginProvider>[LoginProvider.apple, LoginProvider.wechat],
    );
    // 小米系的 Redmi / POCO 在 manufacturer 里也报 Xiaomi，brand 才是 Redmi / POCO。
    for (final String vendor in <String>['Xiaomi', 'Redmi Note 12', 'POCO F5']) {
      expect(
        LoginProviders.pick(isApple: false, vendor: vendor),
        <LoginProvider>[LoginProvider.xiaomi, LoginProvider.wechat],
        reason: '"$vendor" 应该走小米入口',
      );
    }
    expect(
      LoginProviders.pick(isApple: false, vendor: 'samsung SM-G998B'),
      LoginProviders.fallback,
    );
    expect(
      LoginProviders.pick(isApple: false, vendor: ''),
      <LoginProvider>[LoginProvider.wechat, LoginProvider.alipay],
    );
  });

  testWidgets('Welcome 登录入口按机型切换文案', (WidgetTester tester) async {
    final AuthRepository auth = await _auth();

    Future<void> show(List<LoginProvider> logins) => _pumpDesign(
          tester,
          WelcomePage(auth: auth, logins: logins),
          locale: const Locale('zh'),
        );

    await show(const <LoginProvider>[
      LoginProvider.apple,
      LoginProvider.wechat,
    ]);
    expect(find.text('Apple 登录'), findsOneWidget);
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('支付宝登录'), findsNothing);

    await show(const <LoginProvider>[
      LoginProvider.xiaomi,
      LoginProvider.wechat,
    ]);
    expect(find.text('小米登录'), findsOneWidget);
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('Apple 登录'), findsNothing);

    await show(const <LoginProvider>[
      LoginProvider.wechat,
      LoginProvider.alipay,
    ]);
    expect(find.text('微信登录'), findsOneWidget);
    expect(find.text('支付宝登录'), findsOneWidget);
    expect(find.text('小米登录'), findsNothing);
  });

  testWidgets('Welcome 两个登录按钮左右并排，点左侧进主页面', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      WelcomePage(
        auth: await _auth(),
        logins: const <LoginProvider>[
          LoginProvider.apple,
          LoginProvider.wechat,
        ],
      ),
      locale: const Locale('zh'),
    );

    final Rect left = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.apple)),
    );
    final Rect right = tester.getRect(
      find.byKey(LoginButton.keyOf(LoginProvider.wechat)),
    );
    // 设计稿内容宽 362，左右各 175、中间 12 间距，同一行 y=708 高 56。
    expect(left.left, closeTo(20, 0.5));
    expect(left.top, closeTo(708, 0.5));
    expect(left.width, closeTo(175, 0.5));
    expect(left.height, closeTo(56, 0.5));
    expect(right.left, closeTo(207, 0.5));
    expect(right.top, closeTo(708, 0.5));
    expect(right.width, closeTo(175, 0.5));

    await tester.tap(find.byKey(LoginButton.keyOf(LoginProvider.apple)));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('Welcome 品牌方块、标题、副标题三者左对齐', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, WelcomePage(auth: await _auth()));

    // AnimatedSwitcher 默认布局器是 Stack(alignment: center)：父级只给了宽度、
    // 没给高度，Text 拿到松约束会缩到自身文字宽度后被居中 ——
    // 标题就比副标题多缩进一截。三者左边缘必须都是设计稿的 20。
    final Rect glyph = tester.getRect(
      find.byKey(const Key('welcome_brand_glyph')),
    );
    final Rect headline = tester.getRect(find.text('Capture anything.'));
    final Rect subtitle = tester.getRect(
      find.text(
        'Type or say it. Anchor 待办 picks out the date, time and project for you.',
      ),
    );

    expect(glyph.left, closeTo(20, 0.5));
    expect(headline.left, closeTo(20, 0.5));
    expect(subtitle.left, closeTo(20, 0.5));
  });

  testWidgets('Splash Logo 入场：淡入 + 上移 + 回弹放大，柔光先亮后散去', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Locale('en'),
        const Scaffold(
          backgroundColor: Color(0xFF15161B),
          body: Center(child: SplashLogo()),
        ),
      ),
    );

    Finder underLogo(Type type) => find.descendant(
          of: find.byType(SplashLogo),
          matching: find.byType(type),
        );
    double fade() =>
        tester.widget<FadeTransition>(underLogo(FadeTransition)).opacity.value;
    double glow() =>
        tester.widget<Opacity>(find.byKey(SplashLogo.glowKey)).opacity;

    // 第 0 帧：Symbol 完全透明，柔光还没亮。
    expect(fade(), 0);
    expect(glow(), 0);

    // 动画中段：已经淡入，柔光处于亮起阶段。
    await tester.pump(const Duration(milliseconds: 300));
    expect(fade(), greaterThan(0));
    expect(glow(), greaterThan(0));

    // 结束：淡入完成、位移归零、缩放回到 1、柔光散尽——静止态与设计稿一致。
    await tester.pump(const Duration(milliseconds: 600));
    expect(fade(), 1);
    expect(glow(), 0);
    expect(
      tester.widget<ScaleTransition>(underLogo(ScaleTransition)).scale.value,
      1,
    );
    expect(
      tester.widget<SlideTransition>(underLogo(SlideTransition)).position.value,
      Offset.zero,
    );
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Splash 等入场动画播完再分流：未登录进 Welcome 而不是 Login', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), SplashPage(auth: AuthRepository(prefs))),
    );

    expect(find.byType(SplashLogo), findsOneWidget);
    expect(find.byType(HomeIndicator), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);

    // 动画刚播完（900ms）时仍停留在 Splash，不会被提前切走。
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);

    // 1500ms 后分流；再推进一段让 pushReplacement 的路由进场。
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets('Splash 已登录时分流到主页面', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AuthRepository.tokenKey: AuthRepository.mockToken,
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _app(const Locale('en'), SplashPage(auth: AuthRepository(prefs))),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
  });

  testWidgets('占位页文案跟随语言（Today 已是 B01 真实页面）', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const Locale('zh'), const HomePage()));
    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.text('你的一天'), findsOneWidget);
    expect(find.text('今天页面占位'), findsNothing);
    expect(
      find.byType(PagePlaceholder, skipOffstage: false),
      findsNWidgets(3),
      reason: '其余三个 Tab 仍是占位页',
    );

    await tester.pumpWidget(_app(const Locale('zh'), const LoginPage()));
    expect(find.text('登录页占位'), findsOneWidget);

    await tester.pumpWidget(_app(const Locale('en'), const HomePage()));
    expect(find.text('Today page placeholder'), findsNothing);
    expect(find.text('Your day'), findsOneWidget);
    expect(
      find.byType(PagePlaceholder, skipOffstage: false),
      findsNWidgets(3),
    );

    await tester.pumpWidget(_app(const Locale('en'), const LoginPage()));
    expect(find.text('Login page placeholder'), findsOneWidget);
  });

  // ── 主页面底部导航（Anchor Tab Bar，node 2006:4320 / 2009:358） ────────────

  test('四个 Tab 标题与占位文案中英文一一对应', () {
    final AppStrings en = AppStrings(const Locale('en'));
    final AppStrings zh = AppStrings(const Locale('zh'));
    expect(en.navTitles, <String>['Today', 'Inbox', 'Calendar', 'Habits']);
    expect(zh.navTitles, <String>['今天', '收件箱', '日历', '习惯']);
    expect(en.placeholder(en.todayTitle), 'Today page placeholder');
    expect(zh.placeholder(zh.habitsTitle), '习惯页面占位');
  });

  test('导航配置是唯一来源：四个目标顺序固定，Tab 描述与页面绑定', () {
    final AppStrings s = AppStrings(const Locale('en'));
    final List<HomeDestination> d = homeDestinations(s);
    expect(d.length, 4);
    expect(
      d.map((HomeDestination e) => e.tab.label).toList(),
      s.navTitles,
    );
    for (final HomeDestination e in d) {
      expect(e.tab.activeIcon, isNot(e.tab.icon));
    }
  });

  testWidgets('胶囊按设计稿 402×874：64 高、水平居中、底边 834，Capture 48×48', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());

    final Rect bar = tester.getRect(find.byType(AnchorTabBar));
    expect(bar.height, closeTo(AppTabBarMetrics.height, 0.5));
    // 874 画布：栏底 834 = 34 Home Indicator 区 + 6 留白。
    expect(bar.bottom, closeTo(834, 0.5));
    expect(bar.center.dx, closeTo(201, 0.5));
    expect(bar.width, lessThan(402));

    final Rect capture = tester.getRect(find.byKey(AnchorTabBar.captureKey));
    expect(capture.width, closeTo(48, 0.5));
    expect(capture.height, closeTo(48, 0.5));
  });

  testWidgets('四个 Tab 可切换：只有激活项展开文字与实心图标，页面状态常驻', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());

    expect(find.byType(AnchorTabBar), findsOneWidget);
    expect(find.byType(AnchorTabItem), findsNWidgets(4));
    expect(find.byType(IndexedStack), findsOneWidget);
    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.text('Your day'), findsOneWidget);
    expect(find.text('Calendar page placeholder'), findsNothing);

    const List<String> titles = <String>[
      'Today',
      'Inbox',
      'Calendar',
      'Habits',
    ];
    for (int i = 0; i < titles.length; i++) {
      await tester.tap(find.byKey(AnchorTabItem.keyFor(i)));
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnchorTabItem>(
          find.byKey(AnchorTabItem.keyFor(i)),
        ).selected,
        isTrue,
      );
      // B01 的页面标题也叫 Today，必须限定在胶囊内再数 Tab 文案。
      expect(
        find.descendant(
          of: find.byType(AnchorTabBar),
          matching: find.text(titles[i]),
        ),
        findsOneWidget,
      );
      if (i == 0) {
        expect(find.byType(TodayPage), findsOneWidget);
      } else {
        expect(find.text('${titles[i]} page placeholder'), findsOneWidget);
      }
    }
    expect(find.text('Today page placeholder'), findsNothing);
  });

  testWidgets('Capture（+）弹出占位抽屉；中文只显示激活 Tab 的文字', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage(), locale: const Locale('zh'));
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('今天'),
      ),
      findsOneWidget,
    );
    expect(find.text('收件箱'), findsNothing);

    await tester.tap(find.byKey(AnchorTabBar.captureKey));
    await tester.pumpAndSettle();
    expect(find.byKey(HomePage.captureSheetKey), findsOneWidget);
    expect(find.text('记录页面占位'), findsOneWidget);
  });

  testWidgets('AnchorTabBar 与页面解耦：只传两个 Tab 也能独立复用', (
    WidgetTester tester,
  ) async {
    const List<AnchorTabSpec> specs = <AnchorTabSpec>[
      AnchorTabSpec(
        label: 'A',
        icon: 'assets/icons/nav/today.png',
        activeIcon: 'assets/icons/nav/today_fill.png',
      ),
      AnchorTabSpec(
        label: 'B',
        icon: 'assets/icons/nav/inbox.png',
        activeIcon: 'assets/icons/nav/inbox_fill.png',
      ),
    ];
    await tester.pumpWidget(
      _app(
        const Locale('en'),
        Scaffold(
          body: Center(
            child: AnchorTabBar(
              tabs: specs,
              index: 1,
              onSelect: (_) {},
              onCapture: () {},
              captureLabel: 'Capture',
            ),
          ),
        ),
      ),
    );

    expect(find.byType(AnchorTabItem), findsNWidgets(2));
    expect(find.text('B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
  });

  // ── 选中态弹簧动画（共享药丸平移 + 回弹） ──────────────────────────────────

  testWidgets('切 Tab 时白药丸是滑动而不是跳变，标题交叉淡入淡出', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    final double start = _pillRect(tester).left;

    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));
    await _advance(tester, 5);

    final double middle = _pillRect(tester).left;
    expect(middle, greaterThan(start + 5), reason: '药丸应已离开起点');
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Today'),
      ),
      findsOneWidget,
      reason: '旧标题正在淡出',
    );
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Calendar'),
      ),
      findsOneWidget,
      reason: '新标题正在淡入',
    );

    await tester.pumpAndSettle();
    final double end = _pillRect(tester).left;
    expect(middle, lessThan(end - 5), reason: '中间态还没到终点');
    expect(end, greaterThan(start + 50));
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Today'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AnchorTabBar),
        matching: find.text('Calendar'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('弹簧越过目标后回弹，最终精确停在激活项槽位', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));

    double maxLeft = _pillRect(tester).left;
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final double left = _pillRect(tester).left;
      if (left > maxLeft) maxLeft = left;
    }
    await tester.pumpAndSettle();
    final double end = _pillRect(tester).left;
    expect(maxLeft, greaterThan(end + 2), reason: '应出现 overshoot 回弹');

    final Rect slot =
        tester.getRect(find.byKey(AnchorTabItem.keyFor(2)));
    expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
    expect(_pillRect(tester).width, closeTo(slot.width, 0.01));
  });

  testWidgets('动画途中连点其它 Tab，从当前位置继续而不是跳回起点', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    final double start = _pillRect(tester).left;
    await tester.tap(find.byKey(AnchorTabItem.keyFor(3)));
    await _advance(tester, 5);
    final double before = _pillRect(tester).left;
    expect(before, greaterThan(start + 5), reason: '连点前动画确实在进行中');

    await tester.tap(find.byKey(AnchorTabItem.keyFor(1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      (_pillRect(tester).left - before).abs(),
      lessThan(12),
      reason: '重新起跳不应产生位置突变',
    );

    await _advance(tester, 8);
    expect(
      _pillRect(tester).left,
      isNot(closeTo(before, 2)),
      reason: '重新起跳后仍要继续向新目标移动',
    );

    await tester.pumpAndSettle();
    final Rect slot =
        tester.getRect(find.byKey(AnchorTabItem.keyFor(1)));
    expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
  });

  testWidgets('四个激活态稳定后，药丸与槽位重合且宽度排序符合设计稿', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    final List<double> barWidths = <double>[];
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.byKey(AnchorTabItem.keyFor(i)));
      await tester.pumpAndSettle();
      final Rect slot =
          tester.getRect(find.byKey(AnchorTabItem.keyFor(i)));
      expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
      expect(_pillRect(tester).width, closeTo(slot.width, 0.01));
      barWidths.add(tester.getRect(find.byType(AnchorTabBar)).width);
    }
    // Calendar 文案最长 → 胶囊最宽；Inbox 与 Today 最短。
    expect(barWidths[2], greaterThan(barWidths[0]));
    expect(barWidths[2], greaterThan(barWidths[3]));
  });

  testWidgets('系统关闭动效时直接落位，没有中间态', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const HomePage(),
      disableAnimations: true,
    );
    final double start = _pillRect(tester).left;

    await tester.tap(find.byKey(AnchorTabItem.keyFor(2)));
    await tester.pump();

    final Rect slot =
        tester.getRect(find.byKey(AnchorTabItem.keyFor(2)));
    expect(_pillRect(tester).left, closeTo(slot.left, 0.01));
    expect(_pillRect(tester).left, greaterThan(start + 80));
  });

  // ── Light / Dark 双主题（Colors 15:197 + 各分区的 - Dark 版本） ──────────────

  test('AppTheme 两套 ThemeData 分别使用 light / dark 语义色', () {
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(
      AppTheme.light.scaffoldBackgroundColor,
      AppSemanticColors.light.bgCanvas,
    );
    expect(
      AppTheme.dark.scaffoldBackgroundColor,
      AppSemanticColors.dark.bgCanvas,
    );
    expect(
      AppTheme.dark.colorScheme.primary,
      AppSemanticColors.dark.bgPrimary,
    );

    // 黄色高亮块上的内容两态都是 ink，不随 text/primary 翻白。
    expect(
      AppSemanticColors.light.highlightOnMarker,
      const Color(0xFF15161B),
    );
    expect(
      AppSemanticColors.dark.highlightOnMarker,
      const Color(0xFF15161B),
    );

    // 导航是固定反色组件，这三个值在两种模式下都不变。
    expect(AppTabBarColors.pill, const Color(0xFFFFFFFF));
    expect(AppTabBarColors.content, const Color(0xFF15161B));
    expect(AppTabBarColors.onContainer, const Color(0xFFFFFFFF));
  });

  testWidgets('取色入口、固定色、导航容器与系统栏图标随亮度分流', (
    WidgetTester tester,
  ) async {
    /// 把 Builder 里读到的值带出来再断言 —— MaterialApp 用 AnimatedTheme
    /// 过渡主题，pumpWidget 当帧亮度可能还没切过去，不能在 builder 里直接 expect。
    Future<List<Object>> capture(Brightness brightness) async {
      late AppSemanticColors colors;
      late Color hi;
      late Color iw;
      late Color bar;
      late SystemUiOverlayStyle ui;
      await tester.pumpWidget(
        _app(
          const Locale('en'),
          Builder(
            builder: (BuildContext context) {
              colors = AppSemanticColors.of(context);
              hi = AppWelcomeColors.homeIndicatorOf(context);
              iw = AppWelcomeColors.inactiveWordOf(context);
              bar = AppTabBarColors.containerOf(context);
              ui = AppSystemUi.of(context);
              return const SizedBox.shrink();
            },
          ),
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();
      return <Object>[colors, hi, iw, bar, ui];
    }

    final List<Object> lightValues = await capture(Brightness.light);
    expect(lightValues[0], same(AppSemanticColors.light));
    expect(lightValues[1], const Color(0xFF000000));
    expect(lightValues[2], const Color(0x2E15161B));
    expect(lightValues[3], const Color(0xFF15161B));
    final SystemUiOverlayStyle lightUi = lightValues[4] as SystemUiOverlayStyle;
    expect(lightUi.statusBarIconBrightness, Brightness.dark);
    expect(lightUi.statusBarBrightness, Brightness.light);
    expect(lightUi.systemNavigationBarIconBrightness, Brightness.dark);

    final List<Object> darkValues = await capture(Brightness.dark);
    expect(darkValues[0], same(AppSemanticColors.dark));
    expect(darkValues[1], const Color(0xFFFFFFFF));
    expect(darkValues[2], const Color(0x2EFFFFFF));
    expect(darkValues[3], const Color(0xFF2D2E36));
    final SystemUiOverlayStyle darkUi = darkValues[4] as SystemUiOverlayStyle;
    expect(darkUi.statusBarIconBrightness, Brightness.light);
    expect(darkUi.statusBarBrightness, Brightness.dark);
    expect(darkUi.systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets('Dark 下导航只换容器色，白药丸与深色标题保持不变', (
    WidgetTester tester,
  ) async {
    for (final Brightness brightness in Brightness.values) {
      await _pumpDesign(tester, const HomePage(), brightness: brightness);

      final BoxDecoration bar = tester
              .widget<Container>(find.byKey(AnchorTabBar.barKey))
              .decoration! as BoxDecoration;
      final BoxDecoration pill = tester
              .widget<DecoratedBox>(find.byKey(AnchorTabBar.pillKey))
              .decoration as BoxDecoration;
      final Text label = tester.widget<Text>(
        find.descendant(
          of: find.byType(AnchorTabBar),
          matching: find.text('Today'),
        ),
      );

      expect(
        bar.color,
        brightness == Brightness.dark
            ? const Color(0xFF2D2E36)
            : const Color(0xFF15161B),
        reason: 'Dark 容器取 surface/inverse，Light 取 bg/contrast',
      );
      expect(pill.color, const Color(0xFFFFFFFF), reason: '药丸两态都是白色');
      expect(
        label.style?.color,
        const Color(0xFF15161B),
        reason: '药丸内文字两态都是深色',
      );
    }
  });

  testWidgets('占位页文字按亮度取 text/tertiary', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const PagePlaceholder(text: 'placeholder'));
    expect(
      tester.widget<Text>(find.text('placeholder')).style?.color,
      AppSemanticColors.light.textTertiary,
    );

    await _pumpDesign(
      tester,
      const PagePlaceholder(text: 'placeholder'),
      brightness: Brightness.dark,
    );
    expect(
      tester.widget<Text>(find.text('placeholder')).style?.color,
      AppSemanticColors.dark.textTertiary,
    );
  });

  testWidgets('Welcome 背景：Light 三层渐变，Dark 只有一层纯色', (
    WidgetTester tester,
  ) async {
    final Finder layers = find.descendant(
      of: find.byType(WelcomeBackground),
      matching: find.byType(DecoratedBox),
    );
    final Finder flat = find.descendant(
      of: find.byType(WelcomeBackground),
      matching: find.byType(ColoredBox),
    );

    await _pumpDesign(tester, const WelcomeBackground());
    expect(layers, findsNWidgets(3));
    expect(flat, findsNothing);

    await _pumpDesign(
      tester,
      const WelcomeBackground(),
      brightness: Brightness.dark,
    );
    expect(layers, findsNothing);
    expect(
      tester.widget<ColoredBox>(flat).color,
      AppSemanticColors.dark.bgCanvas,
    );
  });

  // ── A05 / A07 邮箱认证（同一个页面的两个状态） ─────────────────────────────

  testWidgets('A05 布局按设计稿：ribbon / 标题 / 输入框 / 提交按钮', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    expect(
      tester.getRect(find.byType(SetupRibbon)),
      const Rect.fromLTWH(20, 126, 362, 44),
    );
    expect(tester.getRect(find.text('Your email')).top, closeTo(256, 1));
    expect(find.text('Step 1 of 2'), findsOneWidget);

    // 输入框 362×56，右端提交箭头 40×40。
    expect(
      tester.getRect(find.byKey(const Key('auth_email_box'))),
      const Rect.fromLTWH(20, 374, 362, 56),
    );
    expect(
      tester.getRect(find.byKey(EmailStep.submitKey)),
      const Rect.fromLTWH(334, 382, 40, 40),
    );
  });

  testWidgets('A05 校验邮箱后在同一页切到 A07，不跳新路由', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    await tester.enterText(find.byKey(const Key('auth_email_input')), 'nope');
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_email_error')), findsOneWidget);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Verify code'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('auth_email_input')),
      'riley.carter@gmail.com',
    );
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();

    expect(find.byType(EmailAuthPage), findsOneWidget);
    expect(find.text('Verify code'), findsOneWidget);
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.byKey(const Key('auth_email_input')), findsNothing);
  });

  // ── 邮箱格式校验 ───────────────────────────────────────────────────────────

  test('邮箱校验：合法地址放行', () {
    const List<String> valid = <String>[
      'riley.carter@gmail.com',
      'a@b.co',
      'first+tag@sub.domain.co.uk',
      'user_name-1%x@example.io',
      '  padded@example.com  ', // 前后空格由 trim 处理
    ];
    for (final String value in valid) {
      expect(
        EmailValidator.check(value),
        EmailProblem.none,
        reason: '"$value" 应该通过',
      );
    }
  });

  test('邮箱校验：空值与乱输入都被拦住', () {
    expect(EmailValidator.check(''), EmailProblem.empty);
    expect(EmailValidator.check('   '), EmailProblem.empty);

    const List<String> invalid = <String>[
      'nope', // 没有 @
      '@example.com', // 本地段为空
      'a@', // 域名为空
      'a@b', // 没有顶级域
      'a@b.c', // 顶级域不足 2 位
      'a b@example.com', // 空格
      'a@@b.com', // 多个 @
      'a@b..com', // 连续点号
      '.a@b.com', // 本地段以点开头
      'a.@b.com', // 本地段以点结尾
      'a@-b.com', // 域名标签以 - 开头
      'a@b-.com', // 域名标签以 - 结尾
      'a@b.com.', // 结尾多一个点
      'a@b.c0m', // 顶级域含数字
      '中文@例子.com', // 非 ASCII
    ];
    for (final String value in invalid) {
      expect(
        EmailValidator.check(value),
        EmailProblem.invalid,
        reason: '"$value" 应该被拦下',
      );
    }
  });

  test('邮箱校验：超长地址按 SMTP 上限拒绝', () {
    final String longLocal = '${'a' * 65}@example.com';
    expect(EmailValidator.check(longLocal), EmailProblem.invalid);

    final String longTotal = 'a@${'b' * 250}.com';
    expect(EmailValidator.check(longTotal), EmailProblem.invalid);
  });

  testWidgets('A05 空输入提示「请输入邮箱地址」，重新输入后提示消失', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    // 什么都不填直接提交。
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Verify code'), findsNothing);

    // 一开始输入就收起提示，不打扰打字。
    await tester.enterText(find.byKey(const Key('auth_email_input')), 'r');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_email_error')), findsNothing);

    // 再提交仍然拦下。
    await tester.tap(find.byKey(EmailStep.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Verify code'), findsNothing);
  });

  testWidgets('A05 输入框会过滤空白字符', (WidgetTester tester) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));

    await tester.enterText(
      find.byKey(const Key('auth_email_input')),
      'a b c@example.com',
    );
    await tester.pumpAndSettle();
    final TextField field = tester.widget<TextField>(
      find.byKey(const Key('auth_email_input')),
    );
    expect(field.controller?.text, 'abc@example.com');
  });

  testWidgets('A07 六个验证码格子按设计稿 52×60 / 间距 10 排布', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));
    await _toVerify(tester);

    for (int i = 0; i < 6; i++) {
      final Rect box = tester.getRect(find.byKey(Key('auth_code_box_$i')));
      expect(box.left, closeTo(20 + i * 62, 0.5));
      expect(box.top, closeTo(394, 0.5));
      expect(box.width, closeTo(52, 0.5));
      expect(box.height, closeTo(60, 0.5));
    }
  });

  testWidgets('A07 固定验证码 999999 通过；错误码给出提示', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, EmailAuthPage(auth: await _auth()));
    await _toVerify(tester);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '123456');
    await tester.pumpAndSettle();
    expect(find.byKey(VerifyStep.errorKey), findsOneWidget);
    expect(find.byType(SetupPage), findsNothing);

    await tester.enterText(find.byKey(VerifyStep.inputKey), '999999');
    await tester.pumpAndSettle();
    expect(find.byType(SetupPage), findsOneWidget);
    expect(find.text('Focus areas'), findsOneWidget);
  });

  // ── A08–A11 四 Tab 引导（同一个页面） ──────────────────────────────────────

  testWidgets('A08–A11 同一页面，ribbon 切换四个 Tab 并更新进度', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));

    expect(find.text('Focus areas'), findsOneWidget);
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(
      tester.getRect(find.byType(SetupRibbon)),
      const Rect.fromLTWH(20, 126, 362, 44),
    );
    expect(
      tester.getRect(find.byType(SetupButton)),
      const Rect.fromLTWH(20, 772, 362, 56),
    );

    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();
    expect(find.text('Work hours'), findsOneWidget);
    expect(find.text('Step 2 of 4'), findsOneWidget);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Step 3 of 4'), findsOneWidget);
    expect(find.text('Google Calendar'), findsOneWidget);

    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Step 4 of 4'), findsOneWidget);
    expect(find.byType(SetupButton), findsNWidgets(2));
  });

  testWidgets('A08 宫格按设计稿：卡片 175×64、行列间距 12', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));

    final Rect first = tester.getRect(find.byKey(const Key('setup_focus_0')));
    expect(first.left, closeTo(20, 0.5));
    expect(first.top, closeTo(350, 0.5));
    expect(first.width, closeTo(175, 0.5));
    expect(first.height, closeTo(64, 0.5));

    // 同一行右侧卡片：左 = 20 + 175 + 12 间距。
    final Rect right = tester.getRect(find.byKey(const Key('setup_focus_1')));
    expect(right.left, closeTo(207, 0.5));

    // 第二行：上 = 350 + 64 + 12，间距不再被拉伸。
    final Rect second = tester.getRect(find.byKey(const Key('setup_focus_2')));
    expect(second.top, closeTo(426, 0.5));

    // 最后一行底部 578 + 64 = 642，仍在内容区（350–720）内。
    final Rect last = tester.getRect(find.byKey(const Key('setup_focus_7')));
    expect(last.top, closeTo(578, 0.5));
  });

  testWidgets('A09 时间抽屉是 iOS 风格双滚轮：小时 / 分钟，滚完点完成回写', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();

    expect(find.text('9:00 AM'), findsOneWidget);
    expect(find.text('6:00 PM'), findsOneWidget);

    await tester.tap(find.byKey(const Key('setup_time_start')));
    await tester.pumpAndSettle();

    expect(find.byKey(TimePickerSheet.sheetKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.hourKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.minuteKey), findsOneWidget);
    // 英文是 12 小时制，多一列 AM / PM。
    expect(find.byKey(TimePickerSheet.periodKey), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('PM'), findsOneWidget);

    // 小时滚一格：09 → 10，右侧胶囊实时更新，卡片还没变。
    await tester.drag(
      find.byKey(TimePickerSheet.hourKey),
      const Offset(0, -TimePickerSheet.itemExtent),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(TimePickerSheet.valueKey)).data,
      '10:00 AM',
    );
    expect(find.text('9:00 AM'), findsOneWidget);

    // 分钟滚两格：00 → 02。
    await tester.drag(
      find.byKey(TimePickerSheet.minuteKey),
      const Offset(0, -TimePickerSheet.itemExtent * 2),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(TimePickerSheet.valueKey)).data,
      '10:02 AM',
    );

    await tester.tap(find.byKey(TimePickerSheet.confirmKey));
    await tester.pumpAndSettle();
    expect(find.byKey(TimePickerSheet.sheetKey), findsNothing);
    expect(find.text('10:02 AM'), findsOneWidget);
  });

  testWidgets('A09 中文环境滚轮是 24 小时制，没有上午 / 下午列', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      SetupPage(auth: await _auth()),
      locale: const Locale('zh'),
    );
    await tester.tap(find.text('时段'));
    await tester.pumpAndSettle();

    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('setup_time_end')));
    await tester.pumpAndSettle();
    expect(find.byKey(TimePickerSheet.hourKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.minuteKey), findsOneWidget);
    expect(find.byKey(TimePickerSheet.periodKey), findsNothing);

    // 18 点往上滚两格 → 20 点。
    await tester.drag(
      find.byKey(TimePickerSheet.hourKey),
      const Offset(0, -TimePickerSheet.itemExtent * 2),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(TimePickerSheet.valueKey)).data,
      '20:00',
    );

    await tester.tap(find.byKey(TimePickerSheet.confirmKey));
    await tester.pumpAndSettle();
    expect(find.text('20:00'), findsOneWidget);
  });

  testWidgets('A09 点遮罩取消不会改值', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('setup_time_start')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(TimePickerSheet.hourKey),
      const Offset(0, -TimePickerSheet.itemExtent * 3),
    );
    await tester.pumpAndSettle();

    // 点抽屉上方的遮罩关闭。
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(find.byKey(TimePickerSheet.sheetKey), findsNothing);
    expect(find.text('9:00 AM'), findsOneWidget);
  });

  testWidgets('A09 三行时段在非设计比例屏幕上也不会被内容区裁掉', (
    WidgetTester tester,
  ) async {
    // 真机 384 × 853：y 缩放 0.976，内容区按 y() 缩小、Tab 内容按固定像素排版，
    // 之前固定 370 高的内容区会把第三行（晚上）的底边裁掉。
    await _pumpDesign(
      tester,
      SetupPage(auth: await _auth()),
      size: const Size(384, 853),
    );
    await tester.tap(find.text('Hours'));
    await tester.pumpAndSettle();

    final Rect area = tester.getRect(find.byKey(const Key('setup_content')));
    final Rect button = tester.getRect(find.byType(SetupButton));
    // 内容区一直延伸到按钮上方，不再写死 370。
    expect(area.bottom, lessThanOrEqualTo(button.top));

    for (int i = 0; i < 3; i++) {
      final Rect row = tester.getRect(find.byKey(Key('setup_period_$i')));
      expect(
        row.bottom,
        lessThanOrEqualTo(area.bottom),
        reason: '第 ${i + 1} 行时段被内容区裁掉了',
      );
    }
  });

  testWidgets('A11 两个底部动作分别在 726 / 788', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();

    final Finder buttons = find.byType(SetupButton);
    expect(
      tester.getRect(buttons.at(0)),
      const Rect.fromLTWH(20, 726, 362, 56),
    );
    expect(
      tester.getRect(buttons.at(1)),
      const Rect.fromLTWH(20, 788, 362, 44),
    );
  });

  testWidgets('A11 开启通知会调用系统通知权限，然后进入主页面', (
    WidgetTester tester,
  ) async {
    const MethodChannel channel =
        MethodChannel('flutter.baseflow.com/permissions/methods');
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      if (call.method == 'requestPermissions') {
        // notification → granted
        return <int, int>{Permission.notification.value: 1};
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    final MethodCall request = calls.firstWhere(
      (MethodCall call) => call.method == 'requestPermissions',
    );
    expect(
      (request.arguments as List<Object?>).contains(Permission.notification.value),
      isTrue,
    );
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('引导页 Skip 直接完成并进入主页面', (WidgetTester tester) async {
    await _pumpDesign(tester, SetupPage(auth: await _auth()));
    await tester.tap(find.byKey(const Key('setup_skip')));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  // ── 串联与中英文 ───────────────────────────────────────────────────────────

  testWidgets('Welcome 的邮箱按钮进入 A05 邮箱认证页，不再直接进主页面', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, WelcomePage(auth: await _auth()));
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();

    expect(find.byType(EmailAuthPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('中文环境：邮箱认证与四 Tab 引导文案全为中文', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      EmailAuthPage(auth: await _auth()),
      locale: const Locale('zh'),
    );
    expect(find.text('你的邮箱'), findsOneWidget);
    expect(find.text('第 1 步，共 2 步'), findsOneWidget);
    expect(find.text('邮箱'), findsOneWidget);
    expect(find.text('验证'), findsOneWidget);

    await _pumpDesign(
      tester,
      SetupPage(auth: await _auth()),
      locale: const Locale('zh'),
    );
    expect(find.text('专注领域'), findsOneWidget);
    expect(find.text('第 1 步，共 4 步'), findsOneWidget);
    expect(find.text('专注'), findsOneWidget);
    expect(find.text('时段'), findsOneWidget);
    expect(find.text('日历'), findsOneWidget);
    expect(find.text('提醒'), findsOneWidget);
    expect(find.text('继续'), findsOneWidget);
  });

  // ── B · Today：B01 单视图 / B04 手势 / B06 空态 ────────────────────────────

  testWidgets('B01 单视图：区块、文案、示例任务齐全，没有 B02 的控件', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const TodayPage());

    expect(find.byType(TodayTitleRow), findsOneWidget);
    expect(find.byType(DayRibbon), findsOneWidget);
    expect(find.byType(TaskCard), findsWidgets);
    expect(find.byType(SwipeableTaskCard), findsWidgets);

    expect(_laterCount('4 tasks'), findsOneWidget);

    for (final String text in const <String>[
      'Today',
      '3/9',
      'done',
      'Your day',
      '3h 20m',
      'Top 3',
      'that move the day',
      'Edit',
      'Later today',
      'Draft Q4 launch brief',
      'Review homepage copy',
      'Book dentist checkup',
      'Send invoice to Northwind',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '缺少 B01 文案：$text');
    }

    // 删掉 B02 后不该出现的东西：双视图切换、时段分组、次要按钮。
    for (final String text in const <String>[
      'Plan',
      'List',
      'Morning',
      'Afternoon',
      'Just show my list',
    ]) {
      expect(find.text(text), findsNothing, reason: 'B02 控件不该出现：$text');
    }
  });

  test('B03 单按钮文案改为 Start my day（去掉 Just show my list 后）', () {
    expect(
      AppStrings(const Locale('en')).morningBriefPrimary,
      'Start my day',
    );
    expect(
      AppStrings(const Locale('zh')).morningBriefPrimary,
      '开始我的一天',
    );
  });

  testWidgets('B01 中英文案一一切换', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      const TodayPage(),
      locale: const Locale('zh'),
    );
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('你的一天'), findsOneWidget);
    expect(find.text('今天稍后'), findsOneWidget);
    expect(find.text('4 项'), findsOneWidget);
    expect(find.text('起草 Q4 发布简报'), findsOneWidget);
    expect(find.text('3/9'), findsOneWidget);
    // 每张滑动卡的 Done 动作中文也叫「完成」，进度胶囊要限定在标题行内数。
    expect(
      find.descendant(
        of: find.byType(TodayTitleRow),
        matching: find.text('完成'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Ask 作为产品术语，中文界面也保持英文', (
    WidgetTester tester,
  ) async {
    expect(const AppStrings(Locale('en')).askLabel, 'Ask');
    expect(const AppStrings(Locale('zh')).askLabel, 'Ask');

    await _pumpDesign(
      tester,
      const TodayPage(),
      locale: const Locale('zh'),
    );
    expect(find.text('Ask'), findsOneWidget);
    expect(find.text('问一问'), findsNothing);
  });

  testWidgets('勾选任务后进度与 Later 计数联动，标题加删除线', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const TodayPage());
    expect(find.text('3/9'), findsOneWidget);
    expect(_laterCount('4 tasks'), findsOneWidget);

    await tester.tap(find.byKey(const Key('today_check_draft_q4')));
    await tester.pumpAndSettle();
    expect(find.text('4/9'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.text('Draft Q4 launch brief'))
          .style
          ?.decoration,
      TextDecoration.lineThrough,
    );

    await tester.tap(find.byKey(const Key('today_check_send_invoice')));
    await tester.pumpAndSettle();
    expect(find.text('5/9'), findsOneWidget);
    // Day Ribbon 图例里也有「3 tasks」，所以只数 Later 区块头里的计数。
    expect(_laterCount('3 tasks'), findsOneWidget);
  });

  testWidgets('B04 右滑完成、左滑展开改期/删除动作', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const TodayPage());
    const Key card = ValueKey<String>('draft_q4');
    expect(_swipeOffset(tester, card), 0);

    await tester.drag(find.byKey(card), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(_swipeOffset(tester, card), 0, reason: '完成动作后回弹归位');
    expect(find.text('4/9'), findsOneWidget);

    // 再右滑一次取消完成，回到 3/9；然后左滑展开 152 宽动作区。
    await tester.drag(find.byKey(card), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(find.text('3/9'), findsOneWidget);

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(_swipeOffset(tester, card), closeTo(-152, 0.5));
    // 每张卡都有这两个动作，只检查当前展开的这一张。
    expect(
      find.descendant(of: find.byKey(card), matching: find.text('Tomorrow')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(card), matching: find.text('Delete')),
      findsOneWidget,
    );
  });

  testWidgets('左滑动作会改期或删除任务，任务从 Today 消失', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const TodayPage());
    const Key card = ValueKey<String>('draft_q4');

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byKey(card), matching: find.text('Delete')),
    );
    await tester.pumpAndSettle();
    // 删除现在要先过 M02 规格的二次确认。
    expect(find.text('Delete this task?'), findsOneWidget);
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await tester.pumpAndSettle();

    expect(find.text('Draft Q4 launch brief'), findsNothing);
    expect(find.text('3/8'), findsOneWidget, reason: '删掉一条未完成任务');
    expect(_laterCount('4 tasks'), findsOneWidget);
  });

  testWidgets('B06 空态：无任务时显示，与星期无关，没有进度胶囊', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const TodayPage(initialTasks: <TodayTask>[]),
    );

    expect(find.byType(TodayEmptyState), findsOneWidget);
    expect(find.text('Welcome, Riley'), findsOneWidget);
    expect(find.text('Monday, Nov 10'), findsOneWidget);
    expect(find.text('A clear page to start'), findsOneWidget);
    expect(find.text('Your first task'), findsOneWidget);
    expect(find.text('Plan the week'), findsOneWidget);
    expect(find.text('3/9'), findsNothing);
    expect(find.text('done'), findsNothing);
    // 设计稿原写 Docket，产品名统一为 Anchor。
    expect(find.textContaining('Docket'), findsNothing);
  });

  testWidgets('B06 点加号添加第一条任务，回到 B01 视图', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const TodayPage(initialTasks: <TodayTask>[]),
    );

    await tester.tap(find.byKey(const Key('today_empty_add')));
    await tester.pumpAndSettle();
    expect(find.byType(TodayEmptyState), findsNothing);
    expect(find.text('0/1'), findsOneWidget);
    expect(_laterCount('1 task'), findsOneWidget);
    expect(find.text('Your first task'), findsOneWidget);
  });

  testWidgets('B06 点建议 chip 直接把建议变成任务', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const TodayPage(initialTasks: <TodayTask>[]),
    );

    await tester.tap(find.text('Call mom'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayEmptyState), findsNothing);
    expect(find.text('0/1'), findsOneWidget);
    expect(_laterCount('1 task'), findsOneWidget);
    expect(find.text('Call mom'), findsOneWidget, reason: 'chip 文案成为任务标题');
  });

  testWidgets('Today 页面 Light / Dark 都取语义色，黄底文字不反色', (
    WidgetTester tester,
  ) async {
    for (final Brightness brightness in Brightness.values) {
      await _pumpDesign(
        tester,
        const TodayPage(),
        brightness: brightness,
      );
      final AppSemanticColors expected = brightness == Brightness.dark
          ? AppSemanticColors.dark
          : AppSemanticColors.light;

      final Container card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(TaskCard).first,
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (card.decoration! as BoxDecoration).color,
        expected.bgSurface,
        reason: '任务卡底随主题取 bg/surface',
      );
      expect(
        tester
            .widget<Text>(find.text('Draft Q4 launch brief'))
            .style
            ?.color,
        expected.highlightOnMarker,
        reason: '黄底文字两态都是 ink，不随主题反色',
      );
    }
  });

  // ── 删除二次确认（沿用 M02 Sync error 的对话框规格） ────────────────────

  testWidgets('B04 点 Delete 先弹确认框，取消后任务仍在且卡片回弹', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const TodayPage());
    const Key card = ValueKey<String>('draft_q4');

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byKey(card), matching: find.text('Delete')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AnchorDialog), findsOneWidget);
    expect(find.text('Delete this task?'), findsOneWidget);
    expect(
      find.textContaining('will be removed from today'),
      findsOneWidget,
    );
    expect(find.text('Delete task'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // 主按钮沿用 B04 Delete 的 bg/danger，不是默认 ink。
    final GestureDetector primary = tester.widget<GestureDetector>(
      find.byKey(AnchorDialog.primaryKey),
    );
    expect(
      ((primary.child! as Container).decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgDanger,
    );

    await tester.tap(find.byKey(AnchorDialog.secondaryKey));
    await tester.pumpAndSettle();
    expect(find.byType(AnchorDialog), findsNothing);
    expect(find.text('Draft Q4 launch brief'), findsOneWidget);
    expect(find.text('3/9'), findsOneWidget, reason: '取消不删除');
    expect(_swipeOffset(tester, card), 0, reason: '取消后卡片回弹归位');
  });

  testWidgets('删除确认框中文文案随语言切换', (WidgetTester tester) async {
    await _pumpDesign(
      tester,
      const TodayPage(),
      locale: const Locale('zh'),
    );
    const Key card = ValueKey<String>('draft_q4');

    await tester.drag(find.byKey(card), const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byKey(card), matching: find.text('删除')),
    );
    await tester.pumpAndSettle();

    expect(find.text('删除这个任务？'), findsOneWidget);
    expect(find.textContaining('会从今天移除'), findsOneWidget);
    expect(find.text('删除任务'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
  });

  // ── B03 早间简报 ────────────────────────────────────────────────────────

  testWidgets('B03 早间简报结构齐全，只剩一颗 Start my day 主按钮', (
    WidgetTester tester,
  ) async {
    bool started = false;
    await _pumpDesign(
      tester,
      MorningBriefPage(onStart: () => started = true),
    );

    expect(find.text('Morning brief'), findsOneWidget);
    expect(find.text('Wednesday, Nov 12 · 7:45 AM'), findsOneWidget);
    expect(
      find.text('9 tasks, 2 meetings and 3h 20m of free time today.'),
      findsOneWidget,
    );
    expect(find.text('Start with'), findsOneWidget);
    expect(find.textContaining('sharpest window'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Meetings'), findsOneWidget);
    expect(find.text('Morning run streak'), findsOneWidget);
    expect(find.text('Start my day'), findsOneWidget);
    expect(find.text('Just show my list'), findsNothing);
    expect(find.text('Plan my day'), findsNothing);

    await tester.tap(find.byKey(MorningBriefPage.primaryKey));
    await tester.pumpAndSettle();
    expect(started, isTrue);
  });

  testWidgets('B03 中文与深色：文案切换，主按钮随主题反色', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const MorningBriefPage(),
      locale: const Locale('zh'),
      brightness: Brightness.dark,
    );
    expect(find.text('早间简报'), findsOneWidget);
    expect(find.text('开始我的一天'), findsOneWidget);

    final Container button = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(MorningBriefPage.primaryKey),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (button.decoration! as BoxDecoration).color,
      AppSemanticColors.dark.bgPrimary,
      reason: 'B03 Dark 版主按钮是白底黑字',
    );
  });

  // ── B05 逾期重排 sheet ──────────────────────────────────────────────────

  testWidgets('B05 逾期重排：两条逾期任务、四个目标 chip、两颗动作按钮', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const AnchorSheet(
        height: 520,
        child: OverdueRescheduleSheet(
          strings: AppStrings(Locale('en')),
        ),
      ),
    );

    expect(find.byType(OverdueRescheduleSheet), findsOneWidget);
    expect(find.text('2 tasks slipped from yesterday'), findsOneWidget);
    expect(
      find.text('Both are short. Want to fit them into today?'),
      findsOneWidget,
    );
    expect(find.text('Renew parking permit'), findsOneWidget);
    expect(find.text('Reply to Jonah about Friday'), findsOneWidget);
    expect(find.text('Yesterday'), findsNWidgets(2));
    expect(find.text('Move to'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('This weekend'), findsOneWidget);
    expect(find.text('Pick a date'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.text('Move 2 to today'), findsOneWidget);

    expect(
      tester
          .widget<AnchorChoiceChip>(
            find.ancestor(
              of: find.text('Today'),
              matching: find.byType(AnchorChoiceChip),
            ),
          )
          .selected,
      isTrue,
      reason: '默认选中 Today',
    );

    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AnchorChoiceChip>(
            find.ancestor(
              of: find.text('Tomorrow'),
              matching: find.byType(AnchorChoiceChip),
            ),
          )
          .selected,
      isTrue,
    );
  });

  // ── B07 全部完成 ────────────────────────────────────────────────────────

  testWidgets('B07 全完成：9/9 徽标、统计卡、明天预览、两个动作', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const AllDonePage());

    expect(find.text('9/9'), findsOneWidget);
    expect(find.text('All 9 done.'), findsOneWidget);
    expect(find.textContaining('clean sheet for Wednesday'), findsOneWidget);
    expect(find.text('2h 10m'), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Top 3'), findsOneWidget);
    expect(find.text('Streak · days'), findsOneWidget);
    expect(find.text('Tomorrow has 6 tasks'), findsOneWidget);
    expect(find.text('First up: Team retro at 10:00 AM'), findsOneWidget);
    expect(find.text('Start evening review'), findsOneWidget);
    expect(find.text('Plan tomorrow'), findsOneWidget);
  });

  testWidgets('B07 主按钮进 B08 第 1 步，次按钮进第 2 步', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const AllDonePage());

    await tester.tap(find.byKey(AllDonePage.primaryKey));
    await tester.pumpAndSettle();
    expect(find.byType(EveningReviewPage), findsOneWidget);
    expect(find.byKey(const Key('evening_step_0')), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.closeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AllDonePage.secondaryKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_1')), findsOneWidget);
  });

  // ── B08 晚间回顾 3 步 ───────────────────────────────────────────────────

  testWidgets('B08 第 1 步严格照稿：进度条 / 情绪四选 / Wins / Carry 开关', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const EveningReviewPage());

    expect(find.byType(FlowStepBar), findsOneWidget);
    expect(find.text('Evening review'), findsOneWidget);
    expect(find.text('6:40 PM'), findsOneWidget);
    expect(find.text('How did today feel?'), findsOneWidget);
    for (final String mood in const <String>['Rough', 'Okay', 'Good', 'Great']) {
      expect(find.text(mood), findsOneWidget);
    }

    // 设计稿默认选中 Good（深色实心块）。
    final Container goodTile = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Good'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (goodTile.decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgPrimary,
    );

    expect(find.text('Wins'), findsOneWidget);
    expect(find.text('7 done'), findsOneWidget);
    expect(find.text('Carry to tomorrow'), findsOneWidget);
    expect(find.text('2 left'), findsOneWidget);
    expect(find.text('Send invoice to Northwind'), findsOneWidget);
    expect(find.text('Pay electricity bill'), findsOneWidget);
    expect(find.text('Studio · P2'), findsOneWidget);
    expect(find.text('Home · Due Nov 15'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Next: tomorrow'), findsOneWidget);

    await tester.tap(find.text('Great'));
    await tester.pumpAndSettle();
    final Container greatTile = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Great'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (greatTile.decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgPrimary,
    );
  });

  testWidgets('B08 三步流程：Next 前进、Back 后退，Step 2/3 是同一套设计延展', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const EveningReviewPage());
    expect(find.byKey(const Key('evening_step_0')), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.nextKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_1')), findsOneWidget);
    expect(find.text('What comes first tomorrow?'), findsOneWidget);
    expect(find.text('Team retro'), findsOneWidget);
    expect(find.text('Carry 2 tasks to tomorrow'), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.nextKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_2')), findsOneWidget);
    expect(find.text("That's a wrap for today."), findsOneWidget);
    expect(find.text('2h 10m'), findsOneWidget);
    expect(find.text('Close the day'), findsOneWidget);

    await tester.tap(find.byKey(EveningReviewPage.backKey));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('evening_step_1')), findsOneWidget);
  });

  testWidgets('B08 中文与深色：文案切换、步骤条取当前主题色', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(
      tester,
      const EveningReviewPage(),
      locale: const Locale('zh'),
      brightness: Brightness.dark,
    );
    expect(find.text('晚间回顾'), findsOneWidget);
    expect(find.text('今天感觉怎么样？'), findsOneWidget);
    expect(find.text('成果'), findsOneWidget);
    expect(find.text('顺延到明天'), findsOneWidget);
    expect(find.text('下一步：明天'), findsOneWidget);
    expect(find.text('返回'), findsOneWidget);
  });

  // ── M · States 与隐藏预览入口 ───────────────────────────────────────────

  testWidgets('长按 Today 打开流程预览，7 个入口齐全', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    await tester.longPress(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();

    expect(find.byType(TodayFlowPreview), findsOneWidget);
    expect(find.text('Flow preview'), findsOneWidget);
    for (final String item in const AppStrings(Locale('en')).flowPreviewItems) {
      expect(find.text(item), findsOneWidget);
    }
    expect(find.byKey(TodayFlowPreview.keyFor(6)), findsOneWidget);
  });

  testWidgets('预览入口能打开 B05 逾期重排 sheet，Not now 关闭', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    await tester.longPress(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TodayFlowPreview.keyFor(1)));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(find.byType(OverdueRescheduleSheet), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byType(OverdueRescheduleSheet), findsNothing);
  });

  testWidgets('M01 Offline：B01 上加固定反色离线横幅', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    await tester.longPress(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TodayFlowPreview.keyFor(4)));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.textContaining('Changes are saved here'), findsOneWidget);
    final Container banner = tester.widget<Container>(
      find.byKey(OfflineBanner.bannerKey),
    );
    expect(
      (banner.decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgContrast,
      reason: 'M01 横幅 Light 用 bg/contrast，不整套反色',
    );
  });

  testWidgets('M02 Sync error：同一套对话框，非破坏性主按钮用 bgPrimary', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    await tester.longPress(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TodayFlowPreview.keyFor(5)));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(find.byType(AnchorDialog), findsOneWidget);
    expect(find.text('Google Calendar did not sync'), findsOneWidget);
    expect(find.textContaining('Your sign-in expired'), findsOneWidget);
    expect(find.text('Reconnect'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);

    final GestureDetector primary = tester.widget<GestureDetector>(
      find.byKey(AnchorDialog.primaryKey),
    );
    expect(
      ((primary.child! as Container).decoration! as BoxDecoration).color,
      AppSemanticColors.light.bgPrimary,
    );
  });

  testWidgets('M03 Loading：骨架屏 + Syncing your day 胶囊，没有真实文案', (
    WidgetTester tester,
  ) async {
    await _pumpDesign(tester, const HomePage());
    await tester.longPress(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TodayFlowPreview.keyFor(6)));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(find.byType(LoadingStatePage), findsOneWidget);
    expect(find.text('Syncing your day'), findsOneWidget);
    expect(find.text('Today'), findsNothing, reason: '骨架屏不显示真实文案');
    expect(find.text('Ask'), findsNothing);
  });
}

/// Later 区块头里的任务计数（Day Ribbon 图例也有类似文字，要限定范围）。
Finder _laterCount(String text) => find.descendant(
      of: find.byType(LaterHeader),
      matching: find.text(text),
    );

/// B04 滑动卡片当前的水平位移（Transform.translate 的 x 平移量）。
double _swipeOffset(WidgetTester tester, Key cardKey) {
  final Finder transforms = find.descendant(
    of: find.byKey(cardKey),
    matching: find.byType(Transform),
  );
  expect(transforms, findsOneWidget);
  return tester.widget<Transform>(transforms).transform.storage[12];
}

/// 输入一个合法邮箱并提交，进入 A07 Verify 态。
Future<void> _toVerify(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('auth_email_input')),
    'riley.carter@gmail.com',
  );
  await tester.tap(find.byKey(EmailStep.submitKey));
  await tester.pumpAndSettle();
}
