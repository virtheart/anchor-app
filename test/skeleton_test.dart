import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/widgets/today_skeleton.dart';
import 'package:anchor_app/widgets/anchor_skeleton.dart';

Future<void> _pumpAt(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('首页骨架屏不溢出，并有"正在同步"提示', (WidgetTester tester) async {
    await _pumpAt(tester, const TodaySkeleton(top: 70, bottom: 120));
    // 溢出会在布局阶段抛异常，pump 一次就能暴露。
    expect(tester.takeException(), isNull);
    expect(find.byKey(TodaySkeleton.skeletonKey), findsOneWidget);
    expect(find.text('Syncing your day'), findsOneWidget);
  });

  testWidgets('列表骨架屏按行数渲染', (WidgetTester tester) async {
    await _pumpAt(
      tester,
      const Padding(
        padding: EdgeInsets.all(20),
        child: SkeletonList(rows: 3, rowHeight: 64),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(SkeletonShimmer), findsOneWidget);
  });

  testWidgets('深色主题下骨架屏同样可用', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: TodaySkeleton(top: 70, bottom: 120),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
