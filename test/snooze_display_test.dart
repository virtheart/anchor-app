import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/local_notifications.dart';
import 'package:anchor_app/core/local_reminder_scope.dart';
import 'package:anchor_app/features/today/today_data.dart';
import 'package:anchor_app/features/today/today_task.dart';
import 'package:anchor_app/features/today/widgets/task_card.dart';

void main() {
  testWidgets('任务卡显示已保存的稍后提醒', (WidgetTester tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final TodayTask task = todaySampleTasks().first;
    final DateTime when = DateTime.now().add(const Duration(minutes: 10));
    final LocalReminder reminder = LocalReminder(
      id: 7,
      when: when,
      title: 'T',
      body: 'B',
      taskId: task.id,
    );
    // 用持久化数据构造，避免在假时钟里等插件初始化。
    SharedPreferences.setMockInitialValues(<String, Object>{
      'anchor.snoozes': <String>[jsonEncode(reminder.toJson())],
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final LocalNotificationService service = LocalNotificationService(
      prefs: prefs,
    );
    addTearDown(service.dispose);

    const AppStrings s = AppStrings(Locale('zh'));
    await tester.pumpWidget(
      LocalReminderScope(
        service: service,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: TaskCard(task: task, strings: s, onToggle: () {}),
          ),
        ),
      ),
    );

    expect(find.textContaining('已延后'), findsOneWidget);
    expect(
      find.textContaining(s.time(TimeOfDay.fromDateTime(when))),
      findsOneWidget,
    );
  });
}
