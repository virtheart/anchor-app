import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/connectivity_monitor.dart';
import 'package:anchor_app/core/connectivity_scope.dart';
import 'package:anchor_app/features/today/widgets/offline_banner.dart';

/// 让 Timer / stream 事件跑完。
Future<void> _tick() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  test('启动即无网络时进入离线，恢复后 restoreCount 只加一次', () async {
    final StreamController<List<ConnectivityResult>> events =
        StreamController<List<ConnectivityResult>>.broadcast();
    final ConnectivityMonitor monitor = ConnectivityMonitor(
      check: () async => <ConnectivityResult>[ConnectivityResult.none],
      changes: () => events.stream,
      settle: Duration.zero,
    );
    addTearDown(() {
      monitor.dispose();
      events.close();
    });

    await monitor.start();
    await _tick();
    // 首帧检测不算「恢复」，不该触发重连。
    expect(monitor.offline, isTrue);
    expect(monitor.restoreCount, 0);

    events.add(<ConnectivityResult>[ConnectivityResult.wifi]);
    await _tick();
    expect(monitor.online, isTrue);
    expect(monitor.restoreCount, 1);

    // 重复上报同样的状态不重复触发。
    events.add(<ConnectivityResult>[ConnectivityResult.wifi]);
    await _tick();
    expect(monitor.restoreCount, 1);
  });

  test('一路掉线又回来：每次恢复都递增', () async {
    final StreamController<List<ConnectivityResult>> events =
        StreamController<List<ConnectivityResult>>.broadcast();
    final ConnectivityMonitor monitor = ConnectivityMonitor(
      check: () async => <ConnectivityResult>[ConnectivityResult.wifi],
      changes: () => events.stream,
      settle: Duration.zero,
    );
    addTearDown(() {
      monitor.dispose();
      events.close();
    });

    await monitor.start();
    events.add(<ConnectivityResult>[ConnectivityResult.none]);
    await _tick();
    expect(monitor.offline, isTrue);
    events.add(<ConnectivityResult>[ConnectivityResult.mobile]);
    await _tick();
    expect(monitor.restoreCount, 1);
  });

  test('横幅上的重试会主动再探一次', () async {
    bool online = false;
    final ConnectivityMonitor monitor = ConnectivityMonitor(
      check: () async => <ConnectivityResult>[
        online ? ConnectivityResult.wifi : ConnectivityResult.none,
      ],
      changes: () => const Stream<List<ConnectivityResult>>.empty(),
      settle: Duration.zero,
    );
    addTearDown(monitor.dispose);

    await monitor.start();
    await _tick();
    expect(monitor.offline, isTrue);

    online = true;
    await monitor.recheck();
    await _tick();
    expect(monitor.online, isTrue);
    expect(monitor.restoreCount, 1);
  });

  testWidgets('离线横幅文案与重试按钮', (WidgetTester tester) async {
    int retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfflineBanner(onRetry: () => retries += 1),
        ),
      ),
    );

    expect(find.byKey(OfflineBanner.bannerKey), findsOneWidget);
    expect(find.text('You are offline'), findsOneWidget);
    expect(
      find.text('Changes are saved here and sync when you reconnect.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('ConnectivityScope 没包时按在线处理', (WidgetTester tester) async {
    late bool offline;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) {
            offline = ConnectivityScope.offlineOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(offline, isFalse);
  });
}
