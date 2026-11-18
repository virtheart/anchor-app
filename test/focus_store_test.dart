import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/focus_api.dart';
import 'package:anchor_app/core/focus_store.dart';
import 'package:anchor_app/features/focus/focus_flow_page.dart';
import 'package:anchor_app/features/focus/focus_models.dart';

class _FakeFocusApi implements FocusApi {
  _FakeFocusApi(this.data);

  FocusSummaryData data;
  final List<({String? taskId, int minutes})> calls =
      <({String? taskId, int minutes})>[];
  bool fail = false;

  @override
  Future<FocusSummaryData> summary() async => data;

  @override
  Future<FocusSummaryData> recordSession({
    String? taskId,
    required int minutes,
  }) async {
    if (fail) throw const ApiException(statusCode: 500, detail: 'boom');
    calls.add((taskId: taskId, minutes: minutes));
    data = FocusSummaryData(
      timezone: data.timezone,
      tasksDone: data.tasksDone,
      dayStreak: data.dayStreak,
      focusMinutesToday: data.focusMinutesToday + minutes,
      focusMinutesTotal: data.focusMinutesTotal + minutes,
      focusSessionsTotal: data.focusSessionsTotal + 1,
    );
    return data;
  }
}

FocusSummaryData _summary({
  int tasksDone = 12,
  int streak = 3,
  int today = 0,
  int total = 0,
  int sessions = 0,
}) => FocusSummaryData(
  timezone: 'Asia/Shanghai',
  tasksDone: tasksDone,
  dayStreak: streak,
  focusMinutesToday: today,
  focusMinutesTotal: total,
  focusSessionsTotal: sessions,
);

Future<void> _pumpFlow(WidgetTester tester, FocusStore store) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light,
      home: FocusStoreScope(
        store: store,
        child: FocusFlowPage(
          strings: const AppStrings(Locale('en')),
          task: const FocusTask(title: 'Write brief', taskId: 'task-1'),
          totalSessions: 1,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('recordSession 用服务端回传覆盖汇总，失败时恢复 recording', () async {
    final _FakeFocusApi api = _FakeFocusApi(_summary(total: 50, today: 20));
    final FocusStore store = FocusStore(api: api);
    store.bindUser('user-1');
    await store.refresh();
    expect(store.summary!.focusMinutesToday, 20);

    await store.recordSession(taskId: 'task-1', minutes: 25);
    expect(api.calls.single.taskId, 'task-1');
    expect(api.calls.single.minutes, 25);
    expect(store.summary!.focusMinutesToday, 45);
    expect(store.summary!.focusMinutesTotal, 75);
    expect(store.summary!.focusSessionsTotal, 1);
    expect(store.recording, isFalse);

    api.fail = true;
    await expectLater(
      store.recordSession(taskId: 'task-1', minutes: 5),
      throwsA(isA<ApiException>()),
    );
    expect(store.recording, isFalse);
    expect(store.summary!.focusMinutesToday, 45);
  });

  testWidgets('专注自然结束会上报完整分钟，并显示真实今日累计', (WidgetTester tester) async {
    final _FakeFocusApi api = _FakeFocusApi(_summary(today: 30, total: 120));
    final FocusStore store = FocusStore(api: api);
    store.bindUser('user-1');
    await store.refresh();
    await _pumpFlow(tester, store);

    await tester.tap(find.byKey(FocusFlowPage.startKey));
    await tester.pump();
    await tester.pump(const Duration(minutes: 25));
    await tester.pumpAndSettle();

    expect(api.calls.single.minutes, 25);
    expect(api.calls.single.taskId, 'task-1');
    expect(find.byKey(FocusFlowPage.completeDoneKey), findsOneWidget);
    expect(store.summary!.focusMinutesToday, 55);
    expect(find.textContaining('55 min'), findsOneWidget);
  });

  testWidgets('提前停止按整分钟上报，不足一分钟不上报', (WidgetTester tester) async {
    final _FakeFocusApi api = _FakeFocusApi(_summary());
    final FocusStore store = FocusStore(api: api);
    store.bindUser('user-1');
    await store.refresh();
    await _pumpFlow(tester, store);

    await tester.tap(find.byKey(FocusFlowPage.startKey));
    await tester.pump();
    await tester.pump(const Duration(seconds: 61));

    // 普通点击不会停止，必须按住直到进度圈走满。
    await tester.tap(find.byKey(FocusFlowPage.stopKey));
    await tester.pump();
    expect(find.byKey(FocusFlowPage.completeDoneKey), findsNothing);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byKey(FocusFlowPage.stopKey)),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(FocusFlowPage.stopHoldDuration);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(api.calls.single.minutes, 1);
    expect(find.byKey(FocusFlowPage.completeDoneKey), findsOneWidget);
  });

  testWidgets('专注进行中禁止返回，静音与声音胶囊可点击', (WidgetTester tester) async {
    final _FakeFocusApi api = _FakeFocusApi(_summary());
    final FocusStore store = FocusStore(api: api);
    store.bindUser('user-1');
    await store.refresh();
    await _pumpFlow(tester, store);

    expect(
      tester
          .widget<PopScope<Object?>>(find.byKey(FocusFlowPage.rootGuardKey))
          .canPop,
      isTrue,
      reason: '设置页允许正常返回',
    );

    await tester.tap(find.byKey(FocusFlowPage.startKey));
    await tester.pump();

    expect(
      tester
          .widget<PopScope<Object?>>(find.byKey(FocusFlowPage.rootGuardKey))
          .canPop,
      isFalse,
      reason: '专注中系统返回被拦截',
    );

    expect(find.text('Silenced'), findsOneWidget);
    expect(find.text('Rain 40%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus_silence_pill')));
    await tester.pump();
    expect(find.text('Notifications on'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus_sound_pill')));
    await tester.pumpAndSettle();
    expect(find.text('Focus sound'), findsOneWidget);
  });
}
