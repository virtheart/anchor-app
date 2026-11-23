import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/search/search_page.dart';
import 'package:anchor_app/features/today/today_page.dart';

final DateTime _now = DateTime(2026, 11, 17, 9, 30);

TaskData _task(
  String id, {
  required String title,
  DateTime? scheduledOn,
  String? scheduledTime,
}) => TaskData(
  id: id,
  title: title,
  description: '',
  priority: 3,
  done: false,
  triaged: true,
  todayGroup: 'later',
  isHighlighted: false,
  scheduledOn: scheduledOn,
  scheduledTime: scheduledTime,
  durationMinutes: 30,
  reminder: 'ten_minutes_before',
  remindAtPlace: false,
  repeatKind: 'never',
  repeatWeekdays: const <int>[],
  repeatEnd: 'never',
  labels: const <String>[],
  position: 0,
  subtasks: const <SubtaskData>[],
);

class _FakeTaskApi implements TaskApi {
  _FakeTaskApi(this.tasks);

  final List<TaskData> tasks;

  @override
  Future<List<ProjectData>> listProjects() async => const <ProjectData>[];

  @override
  Future<List<TaskData>> listTasks() async => List<TaskData>.of(tasks);

  @override
  Future<List<TaskData>> listProjectTasks(String projectId) async =>
      List<TaskData>.of(tasks.where((TaskData t) => t.projectId == projectId));

  @override
  Future<List<TaskData>> setTop3(DateTime day, List<String> taskIds) async =>
      throw UnimplementedError();

  @override
  Future<Top3Annotations> fetchTop3Annotations(DateTime day) async =>
      Top3Annotations.none;

  @override
  Future<TaskData> updateTask(String taskId, Map<String, dynamic> patch) async {
    final int index = tasks.indexWhere((TaskData t) => t.id == taskId);
    final TaskData updated = tasks[index].copyWith(
      done: patch['done'] as bool?,
      scheduledOn: patch.containsKey('scheduled_on')
          ? parseApiDate(patch['scheduled_on'] as String?)
          : null,
      clearSchedule: patch.containsKey('scheduled_on'),
      scheduledTime: patch['scheduled_time'] as String?,
    );
    tasks[index] = updated;
    return updated;
  }

  @override
  Future<TaskData> createTask(Map<String, dynamic> payload) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteTask(String taskId, {String scope = 'this'}) async {}

  @override
  Future<ProjectData> createProject({
    required String name,
    String icon = 'hash',
    String color = 'blue',
    String defaultView = 'list',
    DateTime? dueOn,
  }) async => throw UnimplementedError();

  @override
  Future<ProjectData> updateProject(
    String projectId,
    Map<String, dynamic> patch,
  ) async => throw UnimplementedError();

  @override
  Future<void> deleteProject(String projectId) async {}
}

Widget _app(TaskStore store, Widget home) => TaskStoreScope(
  store: store,
  child: MaterialApp(
    locale: const Locale('en'),
    supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light,
    home: Scaffold(body: home),
  ),
);

Future<TaskStore> _load(WidgetTester tester, List<TaskData> tasks) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final TaskStore store = TaskStore(_FakeTaskApi(tasks), clock: () => _now);
  addTearDown(store.dispose);
  await store.load();
  return store;
}

void main() {
  group('TaskStore.upcomingTasks', () {
    test('只取明天起 7 天内的未完成任务，并按日期时间排序', () async {
      final TaskStore store = TaskStore(
        _FakeTaskApi(<TaskData>[
          _task('today', title: 'Today', scheduledOn: DateTime(2026, 11, 17)),
          _task(
            'tomorrow',
            title: 'Tomorrow',
            scheduledOn: DateTime(2026, 11, 18),
            scheduledTime: '09:00',
          ),
          _task(
            'friday',
            title: 'Friday',
            scheduledOn: DateTime(2026, 11, 20),
            scheduledTime: '14:00',
          ),
          _task(
            'too_far',
            title: 'Too far',
            scheduledOn: DateTime(2026, 11, 25),
          ),
          _task('no_date', title: 'No date'),
        ]),
        clock: () => _now,
      );
      addTearDown(store.dispose);
      await store.load();

      expect(store.upcomingTasks.map((TaskData t) => t.id), <String>[
        'tomorrow',
        'friday',
      ]);
    });
  });

  testWidgets('Today 底部 Upcoming 展示未来任务并可勾选完成', (WidgetTester tester) async {
    final TaskStore store = await _load(tester, <TaskData>[
      _task('today', title: 'Today task', scheduledOn: DateTime(2026, 11, 17)),
      _task(
        'tomorrow',
        title: 'Tomorrow task',
        scheduledOn: DateTime(2026, 11, 18),
        scheduledTime: '09:00',
      ),
      _task('too_far', title: 'Too far', scheduledOn: DateTime(2026, 11, 26)),
    ]);
    await tester.pumpWidget(_app(store, TodayPage()));
    await tester.pumpAndSettle();

    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Tomorrow task'), findsOneWidget);
    expect(find.text('Too far'), findsNothing);

    await tester.tap(find.byKey(const Key('today_upcoming_toggle_tomorrow')));
    await tester.pumpAndSettle();
    expect(store.taskById('tomorrow')!.done, isTrue);
  });

  testWidgets('Search 结果来自真实任务，不再出现示例评论', (WidgetTester tester) async {
    final TaskStore store = await _load(tester, <TaskData>[
      _task('a', title: 'Launch brief', scheduledOn: DateTime(2026, 11, 18)),
      _task('b', title: 'Book vet'),
    ]);
    final InboxStore inbox = InboxStore(remote: store);
    addTearDown(inbox.dispose);

    await tester.pumpWidget(_app(store, SearchPage(store: inbox)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search_field')), 'Launch');
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Launch brief', findRichText: true),
      findsWidgets,
    );
    expect(find.text('Comments'), findsNothing);
    expect(find.text('Book vet'), findsNothing);
  });
}
