import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/habit_api.dart';
import 'package:anchor_app/features/habits/habit_stats_page.dart';
import 'package:anchor_app/features/habits/habits_data.dart';

/// 统计页的加载态必须跟着 store 通知更新，而不是停在首帧的 spinner。
void main() {
  testWidgets('stats page swaps spinner for real numbers when stats arrive', (
    WidgetTester tester,
  ) async {
    final _FakeHabitApi api = _FakeHabitApi();
    final HabitsStore store = HabitsStore(api: api);
    store.bindUser('user-1');
    await store.ensureLoaded();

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
        home: HabitStatsPage(store: store),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(HabitStatsPage),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    api.statsGate.complete(
      const HabitStatsData(
        ranges: <String, HabitStatsRangeData>{
          'week': HabitStatsRangeData(
            completion: 71,
            delta: 3,
            series: <double>[0.2, 0.4, 0.6, 0.8, 1, 1, 1],
          ),
          'month': HabitStatsRangeData(
            completion: 82,
            delta: 9,
            series: <double>[
              0.3,
              0.5,
              0.4,
              0.7,
              0.6,
              0.9,
              0.8,
              1,
              0.7,
              0.9,
              0.8,
              1,
            ],
          ),
          'year': HabitStatsRangeData(
            completion: 64,
            delta: -2,
            series: <double>[
              0.4,
              0.5,
              0.6,
              0.55,
              0.7,
              0.65,
              0.75,
              0.7,
              0.8,
              0.75,
              0.85,
              0.8,
            ],
          ),
        },
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(HabitStatsPage),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('habit_stats_value')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('habit_stats_value'))).data,
      '82%',
    );
  });
}

class _FakeHabitApi implements HabitApi {
  final Completer<HabitStatsData> statsGate = Completer<HabitStatsData>();

  @override
  Future<HabitOverviewData> overview() async => HabitOverviewData(
    timezone: 'Asia/Shanghai',
    today: DateTime(2026, 11, 17),
    todayIndex: 30,
    week: const <HabitWeekDayData>[],
    habits: const <HabitData>[
      HabitData(
        id: 'h-1',
        name: 'Read',
        icon: 'book',
        section: 'morning',
        cadence: 'every_day',
        goal: 20,
        unit: 'pages',
        progress: 0,
        done: false,
        streak: 0,
        best: 0,
        rate: 50,
        reminderTime: null,
        onCalendar: false,
        heatmap: <int>[],
        logs: <HabitLogData>[],
      ),
    ],
  );

  @override
  Future<HabitStatsData> stats() => statsGate.future;

  @override
  Future<HabitData> createHabit({
    required String name,
    required String icon,
    required String section,
    required String cadence,
    required int goal,
    required String unit,
    String? reminderTime,
    bool onCalendar = false,
  }) => throw UnimplementedError();

  @override
  Future<HabitData> updateHabit(
    String id, {
    String? name,
    String? cadence,
    int? goal,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteHabit(String id) => throw UnimplementedError();

  @override
  Future<HabitData> checkInToday(
    String id, {
    required int value,
    String note = '',
  }) => throw UnimplementedError();
}
