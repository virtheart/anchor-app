# 桌面端（macOS / Windows）适配进度

> 最后更新：2026-11-19 18:21
> 范围：`anchor_app`（Flutter 客户端）。后端与 Web 端不受影响。
> 当前策略：**代码按 macOS + Windows 双端编写，现阶段只验证 macOS**。
> 桌面形态：**横屏窗口 + 无边框**。

## 1. 结论与边界

- 移动端（Android / iOS）功能与布局不变，所有改动都走平台分支或等比缩放，402 × 874 竖屏下渲染结果一致。
- 桌面端只保留**邮箱登录**：微信（fluwx）、支付宝（tobias）、抖音（douyin_login）、小米登录都只有移动端 SDK，桌面端一律不展示。
- 桌面端不可用的能力：个推远程推送（getuiflut）、日历同步（device_calendar_plus）、第三方登录。
- 桌面端可用的能力：邮箱登录、任务/习惯、本地通知与提醒、端侧语音识别（sherpa_onnx）、图片选择、分享、WebSocket 实时更新。

## 2. 进度总览

| 项 | 状态 |
|---|---|
| macOS 平台骨架 | ✅ 已生成 |
| CocoaPods 环境 | ✅ 已装（gem 方式，见 §5） |
| 沙盒权限 / 隐私描述 | ✅ 已配置 |
| Dart 侧平台分支 | ✅ 已完成 |
| 横屏窗口（1200 × 760） | ✅ 已生效 |
| 无边框（隐藏标题栏） | ✅ 已生效 |
| 设计画布页等比缩放居中 | ✅ 已完成（5 个页面） |
| `flutter analyze` | ✅ No issues |
| `flutter test` | ✅ 347 passed |
| macOS 构建 + 启动 | ✅ 构建成功，已启动截图验证 |
| 登录后主界面的横屏观感 | ✅ 已用线上测试账号登录，Today 页截图确认；Inbox / Habits / Calendar 未点验 |
| 桌面壳层：左侧导航栏 + 右侧内容区（≥900 宽） | ✅ 已接入 HomePage，analyze / test(347) / macOS 构建通过；登录后实机观感待你确认 |
| 欢迎页 / 邮箱·密码登录 / 绑定 / Setup 桌面布局 | ✅ 左品牌面板 + 右流式表单（`AuthCanvas`），已登录验证 |
| 左侧竖向胶囊导航（沿用移动端 Tab Bar 样式） | ✅ 已截图确认 |
| 内容区嵌套 Navigator + 任务详情右侧详情栏 | ✅ 改为覆盖式右侧抽屉：主内容不再被压窄；返回按钮关闭、无多余 X，已截图核查 |
| Today 桌面双栏（左任务清单 / 右「你的一天」+ 场景入口） | ✅ 已截图确认 |
| Inbox 桌面双栏（本周 / 以后再说并排） | ✅ 代码完成，未点验 |
| Habits 桌面双栏（早晨 / 晚间并排） | ✅ 代码完成，未点验 |
| Calendar 专门的桌面设计 | ✅ 已完成：左侧月历导航（选日 + 当日议程）+ 右侧时间轴，真机截图确认 |
| 窄窗口 / 竖屏布局 | ✅ macOS 最小窗口放宽到 420 × 540，窄于 900 自动切回移动端；该形态高度锁在 904（下限 + 上限），不会再过矮或拉出长空白。已截图核查 |
| 窗口最大化自适应 | ✅ 已移除内容区 1100 限宽，内容区跟随窗口铺满；已截图核查 |
| 弹窗 / 底部抽屉改为桌面对话框 | ✅ 统一 `AnchorSheet.showAdaptive`：手机贴底、桌面居中 Dialog；13 处原生底抽屉已收敛 |
| 个人中心 / 设置等 L 分区页面桌面布局 | ✅ `SettingsPageScaffold` 桌面限宽 760 居中；Profile 已截图核查，其余二级页共用同一壳层 |
| 桌面默认连线上 API | ✅ macOS/Windows/Linux debug 默认 `hostbox.virtheart.com` |
| Windows 平台骨架 | ✅ 已生成（`windows/`，窗口 1200×760、标题 HostBox）；未在 Windows 上构建验证 |
| 签名 / 公证 / 分发 | ⬜ 未做 |

## 3. 已改动文件（Dart）

### `lib/core/login_provider.dart`
- 新增 `LoginProviders.desktop`（空列表）与 `LoginProviders.isDesktop`（macOS / Windows / Linux）。
- `resolve()` 在桌面端直接返回空列表 → Welcome 页第三方按钮区自动隐藏，只留邮箱登录。
- 新增 `debugForceDesktop` 测试钩子：测试宿主是 macOS，断言移动端逻辑时需要显式关掉桌面分支。

### `lib/core/device_label.dart`
- 补 macOS / Windows 分支，设备列表显示「机型 (macOS 版本)」「产品名 (Windows 版本)」。

### `lib/core/notification_permission.dart`
- `permission_handler` 13.0.2 没有 macOS 实现，macOS 改走 `flutter_local_notifications` 的 `MacOSFlutterLocalNotificationsPlugin`。

### `lib/core/local_notifications.dart`
- `InitializationSettings` 补 `macOS: DarwinInitializationSettings(...)`。
- `NotificationDetails` 补 `macOS: DarwinNotificationDetails(...)`，否则 macOS 上 `zonedSchedule` 不生效。

### `lib/features/capture/voice/sherpa_voice_session.dart`
- 新增 `_microphonePermission()`：桌面端跳过 `permission_handler`，由 `record` 首次采集时触发系统授权。

### `lib/app.dart`
- MaterialApp 增加 `builder: _borderlessTitleBarInset`：macOS 下给 `padding` / `viewPadding` 补 30pt 顶部内边距，避让无边框窗口的交通灯。

### 设计画布页：等比缩放居中（横屏不拉伸）
> 注：这是第一版；桌面端现已被 `AuthCanvas` 的左右分栏取代，手机端仍沿用等比缩放。
以下 5 个页面原本是 `x = v/402*w`、`y = v/874*h` 的**双向独立缩放**，窗口一变宽就会横向拉变形。已改为**按短边等比缩放 + 居中**：

- `lib/features/welcome/welcome_page.dart`（另外把渐变背景改为整窗铺满，横屏下不会只盖住中间一条）
- `lib/features/setup/setup_page.dart`
- `lib/features/auth/email_auth_page.dart`
- `lib/features/auth/bind_account_page.dart`
- `lib/features/auth/password_login_page.dart`

### `test/widget_test.dart`
- 「Splash 按后台开关过滤登录入口」在测试里显式设置 `LoginProviders.debugForceDesktop = false`，避免随宿主平台漂移。

### 桌面壳层（新增）
- `lib/core/desktop_layout.dart`：`useDesktopLayout(context)`（桌面平台且宽 ≥ 900）、`kDesktopContentMaxWidth = 760`。
- `lib/widgets/desktop_nav_rail.dart`：左侧导航栏（Logo + 4 个 Tab + 底部「记录」按钮），复用 `AnchorTabSpec`，顶部给交通灯让位。
- `lib/features/home/home_page.dart`：桌面走 `_buildDesktop`（导航栏 + 限宽居中的 IndexedStack，同步横幅放内容区底部）；移动端分支原样不变。

### 桌面布局补充（17:16）
- `lib/widgets/desktop_auth_shell.dart`：`AuthSlot` / `AuthCanvas`——手机仍是 402×874 设计画布；桌面是左品牌面板 + 右流式表单。邮箱登录、密码登录、绑定账号、Setup 四页已改用。欢迎页在 `welcome_page.dart` 里单独做了左右分栏。重置密码页未改。
- `lib/widgets/desktop_nav_rail.dart`：重写为移动端深色胶囊 Tab Bar 的竖向版本（沿用 `AppTabBarColors` / `AppTabBarMetrics`）。
- `lib/core/desktop_layout.dart`：新增 `DesktopDetailHost` / `DesktopDetailController`（右侧详情栏）、`kDesktopWideContentMaxWidth = 1100`。
- `lib/features/home/home_page.dart`：桌面壳层用嵌套 Navigator（子页面 push 留在内容区，不盖住导航）+ 右侧 460 宽详情栏。
- `lib/features/capture/task_detail_page.dart`：`TaskDetailPage.push` 在桌面壳层里改为显示到详情栏；完成 / 跳过时关闭详情栏。
- `today_page.dart` / `inbox_page.dart` / `habits_page.dart` / `calendar_page.dart`：桌面不再给底部悬浮胶囊留位；Today / Inbox / Habits 有桌面双栏分支。
- `lib/core/auth_api.dart`：桌面 debug 包默认连线上 API（原先是 `127.0.0.1:8000`，导致本机登录失败）。

### Calendar 桌面双栏（17:32）
- `lib/features/calendar/calendar_page.dart`：新增 `_buildDesktop()`——标题行下方分两栏：
  - 左侧 340 宽：视图切换（日/周/月）+ 月网格 + 选中日议程；点日期会选中并切到日视图。
  - 右侧：沿用原 `_body()`（DayTimeline / WeekTimeline / MonthBoard），保留横向滑动翻页。
  - 待安排抽屉仍在右侧 Stack 内（`left/right/bottom` 定位），确保拖拽排期的 DragTarget 作用域不被拆散。
  - 移动端分支完全不变。
- 真机验证：登录账号后切到「日历」，左月历 + 右时间轴正常，09:00 任务块与当前时间红线都在位，无遮挡。

### 时间轴任务块标题（17:40）
- `lib/features/calendar/widgets/day_timeline.dart` 的 `_EntryBlock`：标题从 14 号放大到 **16 号 / 600**；
  块高 ≥ 64 时**最多两行、超出才省略**，矮块（30/45 分钟）仍保持一行；
  副标题只在块高 ≥ 90 时显示，避免和换行后的标题挤在一起。
- 踩坑：一开始对所有非 compact 块都开两行，44 高的块里两行 22 = 44，扣掉内边距/描边后溢出 1px，
  导致 17 个日历测试失败；改成按实际块高判断是否换行后恢复 347 passed。

### 窗口自适应（17:44）
- 用户反馈：窗口最大化时 UI 仍是窄条、右侧大片空白；且窗口最小宽高锁死，拉不成竖屏。
- `lib/features/home/home_page.dart` 的 `_desktopContent()`：移除 `Align + ConstrainedBox(maxWidth: kDesktopWideContentMaxWidth)`，
  内容区直接铺满 `Expanded`，由各页自己的桌面双栏按实际宽度排版。
- `macos/Runner/MainFlutterWindow.swift`：最小内容尺寸 `960 × 620` → `420 × 540`；
  拉到 900 以下时 `useDesktopLayout(context)` 自动切回移动端竖屏布局。
- 注意：之前构建的 `HostBox.app` 早于这两处改动，必须重建后才是新效果；已重建并交付核查。
- 17:52 追加窄屏高度限制：`MainFlutterWindow` 设为自身 `NSWindowDelegate`，在 `windowDidResize` 中按内容宽度判断：
  - 宽度 < 900：`contentMaxSize.height = 904`（874 设计高度 + 30pt 交通灯让位），只限高不限宽，避免卡住回桌面布局。
  - 宽度 ≥ 900：恢复无高度上限。
- 18:09 用户反馈窄屏也可以被压得很矮、底部导航压住内容：补上 `contentMinSize.height = 904`，
  即窄屏形态高度上下限都是 904；宽屏仍是 540 下限 + 无上限。实测拖到目标高度 600 时自动停在 904。
- 实测：拖窄后窗口高度稳定在 904，手机布局完整、底部导航没有被拉远；拉回 1317 × 928 后桌面双栏正常铺满。

### 详情栏改为覆盖式抽屉（18:05）
- 用户反馈：点任务后右侧详情栏把主内容压窄，Today 标题/卡片换行溢出；同时右上角 X 和左上角返回箭头重复，且返回箭头在详情栏根路由点了没反应。
- `home_page.dart`：详情栏不再与主内容 `Row` 并排，改成叠在外层 `Stack` 上的右侧抽屉（460 宽 + 左侧投影 + 半透明遮罩，点遮罩关闭）。主内容保持原宽度，不再重排。
- `anchor_controls.dart` 的 `AnchorPageTopBar`：默认返回逻辑改为——详情页内还有子路由就先弹子路由；已是详情栏根路由就 `DesktopDetailController.close()`。手机端行为不变。
- `_DetailPane` 去掉右上角 X，统一用页面自带的返回箭头关闭。
- 踩坑：第一版把 `_desktopContent()` 从 `Expanded` 改成 `Positioned.fill`，结果嵌套 `Navigator` 整块不绘制（只剩导航rail + 深色空白）。已恢复 `Row + Expanded`，只在 Stack 上叠加抽屉，内容恢复正常。
- 实机验证：点任务 → 右侧详情抽屉出现、主内容不再挤成窄条；点详情左上角返回箭头 → 抽屉关闭，Today 双栏恢复。

### 个人中心 / 设置 + 弹层桌面化（18:21）
- `lib/features/profile/widgets/settings_kit.dart`：`SettingsPageScaffold` 桌面端用
  `SizedBox.expand + Center + ConstrainedBox(maxWidth: kDesktopContentMaxWidth)`，单列内容限宽 760 居中；
  移动端分支不变。Profile / Settings / 外观 / 通知 / 安全 / Pro 等 L 分区页面共用这一个壳层。
- `lib/widgets/anchor_sheet.dart`：新增 `AnchorSheet.showAdaptive`，按 `useDesktopLayout` 分流：
  - 手机：`showModalBottomSheet`，保持原贴底抽屉。
  - 桌面：`showDialog` + `Dialog`，限宽 520、四角圆角、点遮罩关闭。
  - `AnchorSheet.show` 桌面端也走 Dialog（无 grabber，最大高度沿用 `height`）。
- 13 处散落的原生 `showModalBottomSheet` 全部改为 `AnchorSheet.showAdaptive`：
  personal_info、full_screen_setting、time_picker、calendar、task_detail、voice_capture、
  check_in、triage、new_project、inbox、priority_matrix、background_guide、oauth_account。
- 踩坑：`SettingsPageScaffold` 第一版只加 `Center + ConstrainedBox`，路由没有铺满，截图捕捉到转场中
  会看到左半边透出上一页；补 `SizedBox.expand()` 后稳定态正常。截图要在转场结束后拍，否则会误判。
- 实机核查：Profile 页完整覆盖内容区、卡片限宽居中、齿轮在右上；Settings 等二级页共用壳层。
- 自动化点击在 WorkBuddy 前台时会打到 WorkBuddy 窗口，齿轮/设置页的二次点击未能在自动化里稳定复现，
  需要人工点一下确认；代码路径与测试已通过。

## 4. 已改动文件（macOS 原生）

### `macos/Runner/DebugProfile.entitlements` / `Release.entitlements`
- `com.apple.security.network.client` — 访问 `hostbox.virtheart.com` 的 API / WebSocket
- `com.apple.security.device.audio-input` — 语音记录
- `com.apple.security.files.user-selected.read-write` — 头像选取

### `macos/Runner/Info.plist`
- `NSMicrophoneUsageDescription`（与 iOS 文案一致）
- `NSAppTransportSecurity → NSAllowsArbitraryLoads`（与 iOS 保持一致）
- `LSApplicationCategoryType = public.app-category.productivity`

### `macos/Runner/Configs/AppInfo.xcconfig`
- `PRODUCT_NAME` = `HostBox`
- `PRODUCT_BUNDLE_IDENTIFIER` = `com.virtheart.hostbox`（与 iOS 对齐）

### `macos/Runner/MainFlutterWindow.swift`
- 横屏窗口：`1200 × 760`，最小 `420 × 540`（原先 `960 × 620` 锁死了宽度，无法拉成竖屏），居中。
- 无边框：`titlebarAppearsTransparent = true` + `titleVisibility = .hidden` +
  `styleMask.insert(.fullSizeContentView)` + `isMovableByWindowBackground = true`。
- 交通灯保留（否则无法关闭 / 最小化），顶部让位由 Flutter 侧的 `_borderlessTitleBarInset` 负责。
- 窄屏（内容宽 < 900）时 `windowDidResize` 把内容高度锁在 904（上下限相同）；宽屏解除高度限制，最小高仍为 540。

## 5. 环境说明（本机）

- Flutter：`~/fvm/default`（3.47.5 stable）
- Xcode 27.2
- **CocoaPods 1.17.0 是用 Homebrew 的 Ruby 4 装的 gem**，不是 brew formula：
  `brew install cocoapods` 失败（`sandbox-exec: sandbox_apply: Operation not permitted`），改用
  `/opt/homebrew/opt/ruby/bin/gem install cocoapods --user-install --no-document`
- 构建前需要补 PATH：
  ```sh
  export PATH="$HOME/.gem/ruby/4.0.0/bin:$PATH"
  ```

### 两个本机专属的坑（换机器可能不需要）

1. **Swift Package Manager 被禁用**：本机 `sandbox-exec` 不可用，`xcodebuild` 解析 SPM 依赖必失败。
   已执行 `flutter config --no-enable-swift-package-manager`，全部走 CocoaPods。
2. **CocoaPods 会探测 iOS 专用的 `Flutter` pod**：`record_darwin` / `sqflite_darwin` /
   `shared_preferences_foundation` 的共享 darwin podspec 里带 `s.ios.dependency 'Flutter'`，
   CocoaPods 排序依赖时会去 trunk 取它，而 trunk 把老版本重定向到 `cdn.jsdelivr.net`，本机访问不了（SSL error）。
   处理：在 `~/.cocoapods/repos/trunk/Specs/c/0/4/Flutter/*` 放了指向本地空 git 仓库的占位 spec。
   结果：`Flutter` 不出现在 `Podfile.lock` 的 DEPENDENCIES 里，只是满足排序阶段的查询。

## 6. 构建 / 验证记录

- 生成骨架：`flutter create --platforms=macos --no-pub .`
  - 注意：该命令会把 `pubspec.lock` 覆盖成空工程的锁文件，已用 `git checkout -- pubspec.lock` 恢复后重新 `flutter pub get`。
  - 若开着 SPM，`flutter create` 会往 `project.pbxproj` 写 SPM 本地包引用，导致 `xcodebuild` 直接失败；本机已关 SPM 并重新生成过一次 `macos/`。
- `flutter pub get`：成功
- `flutter analyze`：No issues found
- `flutter test`：All tests passed（347）
- `flutter build macos --debug`：✅ `Built build/macos/Build/Products/Debug/HostBox.app`
- 启动验证：窗口横屏、无标题栏、渐变铺满、登录入口只有邮箱；交通灯悬浮左上不遮挡内容。
- 登录验证（线上测试账号）：Today 桌面双栏、左侧竖向胶囊导航、Calendar 桌面双栏均已真机确认。
- 回归：`flutter analyze` No issues；`flutter test` 347 passed（临时截图测试已移除）。
- 17:48 因窗口自适应改动晚于上一次构建，重新跑 `flutter analyze`（No issues）、`flutter test`（347 passed）、
  `flutter build macos --debug`（成功，`HostBox.app/Contents/MacOS/HostBox` 与 `flutter_assets` 均已更新）。
  核查前注意 App 包目录本身的时间戳不一定更新，要看内部可执行文件 / 资源。

## 7. 待办（按优先级）

2. **点验已完成但未实机点的页面**：Inbox 两栏、Habits 两栏（Today 详情栏已实机验证：覆盖式抽屉 + 返回关闭）。
3. **Inbox 详情**：Inbox 点任务进的是分流页（Triage，整页展示在内容区内），没有走右侧详情栏。
4. **Windows**：骨架已生成，需在 Windows 机器上 `flutter build windows` 验证；原生侧还需确认 `record` / `sherpa_onnx` / 通知的 Windows 实现。
5. **分发**：Developer ID 签名 + 公证，否则首次打开会被 Gatekeeper 拦截。
6. **图标**：`macos/Runner/Assets.xcassets/AppIcon.appiconset` 仍是 Flutter 默认图标，需替换为 HostBox 图标。
7. **窗口控制**：无边框后没有系统关闭按钮以外的入口，后续可考虑自定义最小化 / 全屏按钮。
