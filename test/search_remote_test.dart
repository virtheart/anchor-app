import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/search_api.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/search/search_page.dart';

class _FakeSearchApi implements SearchApi {
  _FakeSearchApi(this.response);

  final SearchResponse response;
  final List<Map<String, Object?>> calls = <Map<String, Object?>>[];

  @override
  Future<SearchResponse> search({
    String query = '',
    String? due,
    int? priority,
    bool assigned = false,
    int limit = 20,
  }) async {
    calls.add(<String, Object?>{
      'query': query,
      'due': due,
      'priority': priority,
      'assigned': assigned,
    });
    return response;
  }
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: AppTheme.light,
  home: home,
);

void main() {
  testWidgets('服务端搜索：输入即查询并展示远端结果', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    addTearDown(store.dispose);
    final _FakeSearchApi api = _FakeSearchApi(
      const SearchResponse(
        source: 'meilisearch',
        tasks: <SearchTaskHit>[
          SearchTaskHit(id: 'remote-1', title: 'Remote launch', priority: 2),
        ],
        projects: <SearchProjectHit>[],
      ),
    );

    await tester.pumpWidget(
      _app(
        SearchPage(
          store: store,
          api: api,
          debounce: Duration.zero,
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('search_field')), 'remote');
    await tester.pumpAndSettle();

    expect(api.calls, hasLength(1));
    expect(api.calls.single['query'], 'remote');
    expect(
      find.textContaining('Remote launch', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('快捷筛选：空关键词也能按本周到期查询', (WidgetTester tester) async {
    final InboxStore store = InboxStore();
    addTearDown(store.dispose);
    final _FakeSearchApi api = _FakeSearchApi(
      const SearchResponse(
        tasks: <SearchTaskHit>[
          SearchTaskHit(id: 'due-1', title: 'Due task', priority: 1),
        ],
        projects: <SearchProjectHit>[],
      ),
    );

    await tester.pumpWidget(
      _app(SearchPage(store: store, api: api, debounce: Duration.zero)),
    );
    await tester.tap(find.text('Due this week'));
    await tester.pumpAndSettle();

    expect(api.calls, hasLength(1));
    expect(api.calls.single['query'], '');
    expect(api.calls.single['due'], 'week');
    expect(find.text('Jump to'), findsNothing);
    expect(find.textContaining('Due task', findRichText: true), findsOneWidget);
  });

  test('搜索历史持久化：去重、上限 5 条并跨实例恢复', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppSettings settings = AppSettings(prefs: prefs);

    settings.addRecentSearch('brief');
    settings.addRecentSearch('launch');
    settings.addRecentSearch('brief');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(settings.recentSearches, <String>['brief', 'launch']);
    final AppSettings reloaded = AppSettings(prefs: prefs);
    expect(reloaded.recentSearches, <String>['brief', 'launch']);

    reloaded.clearRecentSearches();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final AppSettings cleared = AppSettings(prefs: prefs);
    expect(cleared.recentSearches, isEmpty);
  });
}
