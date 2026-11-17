import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/collaboration_api.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/auth/email_auth_page.dart';
import 'package:anchor_app/features/auth/password_login_page.dart';
import 'package:anchor_app/features/auth/widgets/email_step.dart';
import 'package:anchor_app/features/capture/task_activity_page.dart';
import 'package:anchor_app/features/capture/task_detail_page.dart';
import 'package:anchor_app/features/home/home_page.dart';
import 'package:anchor_app/main.dart' as app;

/// M12 真机链路：任务动态 / 评论 / 附件全部走真实后端。
///
/// `flutter test integration_test/m12_collaboration_test.dart -d device-id
/// --dart-define=E2E_EMAIL=... --dart-define=E2E_PASSWORD=...
/// --dart-define=ANCHOR_API_BASE_URL=http://127.0.0.1:8000/api`
const String _email = String.fromEnvironment('E2E_EMAIL');
const String _password = String.fromEnvironment('E2E_PASSWORD');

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

AuthRepository _auth(WidgetTester tester) =>
    AuthScope.of(tester.element(find.byType(HomePage)));

Future<void> _login(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await _waitForFinder(tester, find.byIcon(Icons.mail_outline));
  await tester.tap(find.byIcon(Icons.mail_outline));
  await tester.pumpAndSettle();
  expect(find.byType(EmailAuthPage), findsOneWidget);

  await tester.enterText(find.byKey(EmailStep.inputKey), _email);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(EmailStep.usePasswordKey));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(PasswordLoginPage.passwordInputKey),
    _password,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(PasswordLoginPage.submitKey));
  await _waitForFinder(tester, find.byType(HomePage));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M12 real collaboration: activity, comments, attachments', (
    WidgetTester tester,
  ) async {
    expect(_email, isNotEmpty, reason: 'pass --dart-define=E2E_EMAIL');
    expect(_password, isNotEmpty, reason: 'pass --dart-define=E2E_PASSWORD');

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await app.main();
    await _login(tester);

    final TaskStore tasks = _tasks(tester);
    final AuthRepository auth = _auth(tester);
    final CollaborationApi api = DioCollaborationApi(auth);
    await _waitFor(tester, () => tasks.loaded, reason: 'task store first load');

    final String title =
        'M12 E2E ${DateTime.now().millisecondsSinceEpoch.toString()}';
    final String commentBody =
        'M12 comment ${DateTime.now().millisecondsSinceEpoch.toString()}';

    String taskId = '';
    try {
      // 1) 真实建任务，Today 立刻出现。
      final TaskData created = await tasks.createTask(
        title: title,
        scheduledOn: tasks.today,
        isTriaged: true,
      );
      taskId = created.id;
      await _waitForFinder(tester, find.text(title));

      // 2) 进详情 → 动态，发送评论。
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      await _waitForFinder(tester, find.byType(TaskDetailPage));
      await tester.tap(find.byKey(TaskDetailPage.moreKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TaskDetailPage.moreActivityKey));
      await tester.pumpAndSettle();
      await _waitForFinder(tester, find.byType(TaskActivityPage));

      await tester.enterText(
        find.byKey(TaskActivityPage.commentFieldKey),
        commentBody,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TaskActivityPage.sendKey));
      await _waitForFinder(tester, find.text(commentBody));

      final List<TaskCommentData> comments = await api.listComments(taskId);
      expect(comments.map((TaskCommentData c) => c.body), contains(commentBody));

      // 3) 长按自己的评论删除，服务端同步消失。
      final AppStrings s = AppStrings.of(
        tester.element(find.byType(TaskActivityPage)),
      );
      await tester.longPress(find.text(commentBody));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.captureDelete));
      await _waitFor(
        tester,
        () => find.text(commentBody).evaluate().isEmpty,
        reason: 'comment removed from UI',
      );
      expect(await api.listComments(taskId), isEmpty);

      // 4) 附件 API 往返：上传 → 列表 → 下载 → 删除。
      final Uint8List bytes = Uint8List.fromList(
        List<int>.generate(64, (int i) => i),
      );
      final TaskAttachmentData uploaded = await api.uploadAttachment(
        taskId: taskId,
        name: 'm12-e2e.bin',
        bytes: bytes,
      );
      expect(uploaded.name, 'm12-e2e.bin');
      expect(uploaded.sizeBytes, 64);

      final List<TaskAttachmentData> listed = await api.listAttachments(taskId);
      expect(listed.map((TaskAttachmentData a) => a.id), contains(uploaded.id));

      final Uint8List downloaded = await api.downloadAttachment(uploaded);
      expect(downloaded, bytes);

      await api.deleteAttachment(uploaded.id);
      expect(await api.listAttachments(taskId), isEmpty);
    } finally {
      if (taskId.isNotEmpty) {
        try {
          await tasks.deleteTask(taskId);
        } catch (_) {}
      }
    }
  });
}
