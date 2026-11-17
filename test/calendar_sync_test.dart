import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/calendar_sync.dart';
import 'package:anchor_app/core/task_api.dart';

class _FakeEvent {
  _FakeEvent(this.id, this.calendarId, this.title, this.start, this.end);

  final String id;
  final String calendarId;
  final String title;
  final DateTime start;
  final DateTime end;
}

class _FakeAdapter implements DeviceCalendarAdapter {
  bool granted = true;
  final Map<String, String> byName = <String, String>{};
  final Map<String, _FakeEvent> events = <String, _FakeEvent>{};
  int _seq = 0;

  @override
  Future<bool> requestFullAccess() async => granted;

  @override
  Future<List<CalendarSyncRef>> listCalendars() async => <CalendarSyncRef>[
    for (final MapEntry<String, String> entry in byName.entries)
      CalendarSyncRef(id: entry.value, name: entry.key, readOnly: false),
  ];

  @override
  Future<String> createCalendar(String name) async {
    final String id = 'cal${++_seq}';
    byName[name] = id;
    return id;
  }

  @override
  Future<String> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool allDay,
    required String description,
  }) async {
    final String id = 'ev${++_seq}';
    events[id] = _FakeEvent(id, calendarId, title, start, end);
    return id;
  }

  @override
  Future<void> updateEvent({
    required String instanceId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool allDay,
    required String description,
  }) async {
    final _FakeEvent event = events[instanceId]!;
    events[instanceId] = _FakeEvent(
      event.id,
      event.calendarId,
      title,
      start,
      end,
    );
  }

  @override
  Future<void> deleteEvent(String instanceId) async {
    events.remove(instanceId);
  }

  @override
  Future<void> openSystemSettings() async {}
}

TaskData _task(String id, {DateTime? on, bool done = false}) => TaskData(
  id: id,
  title: 'Task $id',
  description: '',
  priority: 3,
  done: done,
  triaged: true,
  todayGroup: 'later',
  isHighlighted: false,
  scheduledOn: on,
  reminder: 'ten_minutes_before',
  remindAtPlace: false,
  repeatKind: 'never',
  repeatWeekdays: const <int>[],
  repeatEnd: 'never',
  labels: const <String>[],
  position: 0,
  subtasks: const <SubtaskData>[],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime today = DateTime.now();
  final DateTime day = DateTime(today.year, today.month, today.day);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('开启同步创建专用日历并写入已排期任务', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeAdapter adapter = _FakeAdapter();
    final CalendarSyncService service = CalendarSyncService(
      preferences: prefs,
      adapter: adapter,
      platformSupportedOverride: true,
    );

    final CalendarSyncResult result = await service.enable(<TaskData>[
      _task('a', on: day),
      _task('done', on: day, done: true),
      _task('inbox'),
    ]);

    expect(result.ok, isTrue);
    expect(result.created, 1);
    expect(adapter.byName.containsKey(calendarSyncCalendarName), isTrue);
    expect(adapter.events, hasLength(1));
    expect(adapter.events.values.single.title, 'Task a');
    expect(service.trackedCount, 1);
    service.dispose();
  });

  test('改期复用同一个系统事件', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeAdapter adapter = _FakeAdapter();
    final CalendarSyncService service = CalendarSyncService(
      preferences: prefs,
      adapter: adapter,
      platformSupportedOverride: true,
    );

    await service.sync(<TaskData>[_task('a', on: day)], force: true);
    final String eventId = adapter.events.keys.single;

    final CalendarSyncResult moved = await service.sync(<TaskData>[
      _task('a', on: day.add(const Duration(days: 1))),
    ], force: true);

    expect(moved.updated, 1);
    expect(adapter.events, hasLength(1));
    expect(adapter.events.containsKey(eventId), isTrue);
    expect(
      adapter.events[eventId]!.start,
      DateTime(day.year, day.month, day.day).add(const Duration(days: 1)),
    );
    service.dispose();
  });

  test('节流窗口内完成的任务会在窗口结束后补跑并删除事件', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeAdapter adapter = _FakeAdapter();
    final CalendarSyncService service = CalendarSyncService(
      preferences: prefs,
      adapter: adapter,
      autoInterval: const Duration(milliseconds: 120),
      platformSupportedOverride: true,
    );

    await service.sync(<TaskData>[_task('a', on: day)], force: true);
    expect(adapter.events, hasLength(1));

    // 立即完成，落在节流窗口内：不能丢，必须补跑。
    await service.sync(<TaskData>[_task('a', on: day, done: true)]);
    expect(adapter.events, hasLength(1));

    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(adapter.events, isEmpty);
    service.dispose();
  });

  test('关闭同步会取消排队中的补跑', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeAdapter adapter = _FakeAdapter();
    final CalendarSyncService service = CalendarSyncService(
      preferences: prefs,
      adapter: adapter,
      autoInterval: const Duration(milliseconds: 120),
      platformSupportedOverride: true,
    );

    await service.sync(<TaskData>[_task('a', on: day)], force: true);
    expect(adapter.events, hasLength(1));

    // 这次变化被节流，进入补跑队列；随后立刻关闭同步。
    await service.sync(<TaskData>[_task('a', on: day, done: true)]);
    await service.disable();
    expect(adapter.events, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(adapter.events, isEmpty);
    service.dispose();
  });

  test('关闭同步删除已写入的事件并清空映射', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final _FakeAdapter adapter = _FakeAdapter();
    final CalendarSyncService service = CalendarSyncService(
      preferences: prefs,
      adapter: adapter,
      platformSupportedOverride: true,
    );

    await service.enable(<TaskData>[_task('a', on: day)]);
    expect(adapter.events, hasLength(1));

    await service.disable();
    expect(adapter.events, isEmpty);
    expect(service.trackedCount, 0);
    expect(service.calendarId, isNull);
    service.dispose();
  });
}
