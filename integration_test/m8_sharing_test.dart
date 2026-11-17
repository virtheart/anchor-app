import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/features/inbox/browse_page.dart';
import 'package:anchor_app/features/inbox/project_page.dart';
import 'package:anchor_app/features/profile/profile_page.dart';
import 'package:anchor_app/features/profile/settings_page.dart';
import 'package:anchor_app/features/sharing/assign_task_sheet.dart';
import 'package:anchor_app/features/sharing/members_page.dart';
import 'package:anchor_app/features/sharing/shared_projects_page.dart';
import 'package:anchor_app/features/today/widgets/today_header.dart';
import 'package:anchor_app/main.dart' as app;
import 'package:anchor_app/widgets/anchor_dialog.dart';
import 'package:anchor_app/widgets/anchor_tab_item.dart';

/// M8 真机链路：
/// Owner 登录 → 项目成员/Pending 真实数据 → 把任务分配给 Editor；
/// 退出登录 → Editor 登录 → 共享项目可见 → Editor 反向分配任务；
/// Editor 打开成员页没有邀请入口。
///
/// `flutter test integration_test/m8_sharing_test.dart -d device
/// --dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...
/// --dart-define=E2E_PEER_EMAIL=... --dart-define=E2E_PEER_PASSWORD=...
/// --dart-define=E2E_OWNER_ID=... --dart-define=E2E_PEER_ID=...
/// --dart-define=E2E_PROJECT_ID=... --dart-define=E2E_PROJECT_NAME=...
/// --dart-define=E2E_TASK_ID=... --dart-define=E2E_TASK_TITLE=...
/// --dart-define=E2E_OWNER_NAME=... --dart-define=E2E_PEER_NAME=...
/// --dart-define=E2E_PENDING_EMAIL=...`
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');
const String _peerEmail = String.fromEnvironment('E2E_PEER_EMAIL');
const String _peerPassword = String.fromEnvironment('E2E_PEER_PASSWORD');
const String _ownerId = String.fromEnvironment('E2E_OWNER_ID');
const String _peerId = String.fromEnvironment('E2E_PEER_ID');
const String _projectId = String.fromEnvironment('E2E_PROJECT_ID');
const String _projectName = String.fromEnvironment('E2E_PROJECT_NAME');
const String _taskId = String.fromEnvironment('E2E_TASK_ID');
const String _taskTitle = String.fromEnvironment('E2E_TASK_TITLE');
const String _ownerName = String.fromEnvironment('E2E_OWNER_NAME');
const String _peerName = String.fromEnvironment('E2E_PEER_NAME');
const String _pendingEmail = String.fromEnvironment('E2E_PENDING_EMAIL');

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 30),
  required String reason,
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condition()) return;
  }
  fail('Timed out waiting for $reason');
}

Future<void> _waitForFinder(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) => _waitFor(
  tester,
  () => finder.evaluate().isNotEmpty,
  timeout: timeout,
  reason: finder.describeMatch(Plurality.one),
);

TaskStore _tasks(WidgetTester tester) =>
    TaskStoreScope.of(tester.element(find.byType(HomePage)));

Future<void> _login(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.pump(const Duration(seconds: 2));
  await _waitForFinder(tester, find.byIcon(Icons.mail_outline));
  await tester.tap(find.byIcon(Icons.mail_outline));
  await tester.pumpAndSettle();
  expect(find.byType(EmailAuthPage), findsOneWidget);
  await tester.enterText(find.byKey(EmailStep.inputKey), email);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(EmailStep.usePasswordKey));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(PasswordLoginPage.passwordInputKey),
    password,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(PasswordLoginPage.submitKey));
  await _waitForFinder(tester, find.byType(HomePage));
}

Future<void> _openProjectFromInbox(WidgetTester tester) async {
  await tester.tap(find.byKey(AnchorTabItem.keyFor(1)));
  await tester.pumpAndSettle();
  await _waitForFinder(tester, find.byKey(const Key('inbox_menu')));
  await tester.tap(find.byKey(const Key('inbox_menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('inbox_menu_browse')));
  await tester.pumpAndSettle();
  await _waitForFinder(tester, find.byType(BrowsePage));
  expect(find.text(_projectName), findsOneWidget);
  await tester.tap(find.byKey(Key('project_row_$_projectId')));
  await tester.pumpAndSettle();
  await _waitForFinder(tester, find.byType(ProjectPage));
  await _waitForFinder(tester, find.text(_taskTitle));
}

Future<void> _assignViaSheet(WidgetTester tester, String memberId) async {
  await tester.tap(find.text(_taskTitle));
  await tester.pumpAndSettle();
  await _waitForFinder(tester, find.byKey(AssignTaskSheet.assignKey));
  await tester.tap(find.byKey(Key('sharing_assign_member_$memberId')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(AssignTaskSheet.assignKey));
  await _waitFor(
    tester,
    () => find.byKey(AssignTaskSheet.assignKey).evaluate().isEmpty,
    reason: 'assign sheet dismissed',
  );
  ScaffoldMessenger.of(tester.element(find.byType(ProjectPage)))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
}

Future<void> _openMembers(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('project_members')));
  await tester.pumpAndSettle();
  await _waitForFinder(tester, find.byType(MembersPage));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M8 sharing: owner invites, editor joins and edits', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');
    expect(_projectId, isNotEmpty, reason: 'pass --dart-define=E2E_PROJECT_ID');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester, email: _email, password: _password);

    final TaskStore tasks = _tasks(tester);
    await _waitFor(tester, () => tasks.loaded, reason: 'task store first load');
    await _waitFor(
      tester,
      () => tasks.projectById(_projectId) != null,
      reason: 'project loaded from server',
    );

    await _openProjectFromInbox(tester);

    // Owner：成员页是真实两人名单 + 真实 pending 邀请，且能打开邀请入口。
    await _openMembers(tester);
    await _waitForFinder(tester, find.byKey(Key('sharing_member_$_ownerId')));
    await _waitForFinder(tester, find.byKey(Key('sharing_member_$_peerId')));
    expect(find.byKey(MembersPage.inviteKey), findsOneWidget);
    expect(find.text(_pendingEmail), findsOneWidget);
    final AppStrings s = AppStrings.of(
      tester.element(find.byType(MembersPage)),
    );
    expect(find.text(s.sharingYou(_ownerName)), findsOneWidget);
    expect(find.text(_peerName), findsOneWidget);

    Navigator.of(tester.element(find.byType(MembersPage))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ProjectPage), findsOneWidget);

    // Owner 把任务分配给 Editor：写回服务端后列表元数据同步。
    await _assignViaSheet(tester, _peerId);
    await _waitFor(
      tester,
      () => tasks.taskById(_taskId)?.assigneeId == _peerId,
      reason: 'assignee persisted through API',
    );
    expect(tasks.taskById(_taskId)!.assigneeName, _peerName);

    // 退出登录，换 Editor 账号。
    Navigator.of(tester.element(find.byType(ProjectPage))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(BrowsePage))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorTabItem.keyFor(0)));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byKey(TodayHeader.avatarKey));
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(ProfilePage));
    await tester.tap(find.byKey(ProfilePage.settingsGearKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byKey(SettingsPage.signOutKey));
    await tester.scrollUntilVisible(
      find.byKey(SettingsPage.signOutKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(SettingsPage.signOutKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AnchorDialog.primaryKey));
    await _waitFor(
      tester,
      () => find.byType(HomePage).evaluate().isEmpty,
      timeout: const Duration(seconds: 15),
      reason: 'signed out back to welcome',
    );
    // 退出后回到欢迎/登录流，再以 Editor 身份登录。
    await _login(tester, email: _peerEmail, password: _peerPassword);

    final TaskStore peerTasks = _tasks(tester);
    await _waitFor(
      tester,
      () => peerTasks.loaded,
      reason: 'peer task store load',
    );
    await _waitFor(
      tester,
      () => peerTasks.projectById(_projectId) != null,
      reason: 'shared project visible to peer',
    );

    // Editor 从个人页的「共享项目」进入项目，看到 Owner 的任务。
    await tester.tap(find.byKey(TodayHeader.avatarKey));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(ProfilePage));
    final AppStrings ps = AppStrings.of(
      tester.element(find.byType(ProfilePage)),
    );
    await tester.scrollUntilVisible(
      find.text(ps.profileSharedProjects),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(ps.profileSharedProjects));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(SharedProjectsPage));
    await _waitForFinder(tester, find.byKey(Key('shared_project_$_projectId')));
    await tester.tap(find.byKey(Key('shared_project_$_projectId')));
    await tester.pumpAndSettle();
    await _waitForFinder(tester, find.byType(ProjectPage));
    await _waitForFinder(tester, find.text(_taskTitle));

    // Editor 也能就地分配，说明共享任务写权限真实生效。
    await _assignViaSheet(tester, _ownerId);
    await _waitFor(
      tester,
      () => peerTasks.taskById(_taskId)?.assigneeId == _ownerId,
      reason: 'editor assignment persisted',
    );

    // Editor 打开成员页：两人可见，但没有 Owner 专属的邀请按钮。
    await _openMembers(tester);
    await _waitForFinder(tester, find.byKey(Key('sharing_member_$_ownerId')));
    await _waitForFinder(tester, find.byKey(Key('sharing_member_$_peerId')));
    expect(find.byKey(MembersPage.inviteKey), findsNothing);
    expect(find.text(_pendingEmail), findsNothing);
  });
}
