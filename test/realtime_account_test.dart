import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/membership_api.dart';
import 'package:anchor_app/core/membership_store.dart';
import 'package:anchor_app/core/notification_api.dart';
import 'package:anchor_app/features/search/search_data.dart';

class _FakeMembershipApi implements MembershipApi {
  _FakeMembershipApi(this.data);

  MembershipData data;
  int fetches = 0;

  @override
  Future<MembershipData> fetch() async {
    fetches += 1;
    return data;
  }

  @override
  Future<MembershipRedeemResult> redeem(String code) async =>
      MembershipRedeemResult(membership: data, message: 'ok');
}

class _FakeNotificationApi implements NotificationApi {
  @override
  Future<NotificationFeed> list({int limit = 100}) async =>
      const NotificationFeed(items: <NotificationData>[], unreadCount: 0);

  @override
  Future<void> markRead(String id) async {}

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> clear() async {}
}

MembershipData _free() => MembershipData(
  plan: 'free',
  planName: 'HostBox Free',
  active: false,
  assistantDailyLimit: 5,
  assistantUsedToday: 2,
);

void main() {
  final DateTime now = DateTime(2026, 11, 19, 9);

  group('实时消息', () {
    test('account 消息只往上抛，不自己改本地通知状态', () {
      final List<Map<String, dynamic>> accounts = <Map<String, dynamic>>[];
      final NotificationsStore store = NotificationsStore(
        items: const <AppNotification>[],
        clock: () => now,
        onAccount: accounts.add,
      );
      addTearDown(store.dispose);

      store.handleSocketMessage(<String, dynamic>{
        'type': 'account',
        'reason': 'membership_grant',
        'user': <String, dynamic>{'id': 'u1', 'display_name': 'Riley'},
        'membership': <String, dynamic>{'plan': 'pro', 'active': true},
      });

      expect(accounts, hasLength(1));
      expect(accounts.single['reason'], 'membership_grant');
      expect(store.unreadCount, 0);
    });

    test('通知入库并回调 onIncoming，重复 id 只收一次', () {
      final List<AppNotification> incoming = <AppNotification>[];
      final NotificationsStore store = NotificationsStore(
        items: const <AppNotification>[],
        clock: () => now,
        onIncoming: incoming.add,
      );
      addTearDown(store.dispose);

      final Map<String, dynamic> message = <String, dynamic>{
        'type': 'notification',
        'notification': <String, dynamic>{
          'id': 'n1',
          'kind': 'membership',
          'title': 'Pro 会员已开通',
          'body': '有效期至 2026-12-19',
          'scheduled_for': '2026-11-19T01:00:00Z',
          'created_at': '2026-11-19T01:00:00Z',
          'read_at': null,
        },
      };
      store.handleSocketMessage(message);
      store.handleSocketMessage(message);

      expect(incoming, hasLength(1));
      expect(incoming.single.kind, NotificationKind.membership);
      expect(store.items, hasLength(1));
      expect(store.items.first.titleKey, 'membership_granted_title');
    });

    test('ready 交给上层补齐离线期间的状态', () {
      int ready = 0;
      final NotificationsStore store = NotificationsStore(
        api: _FakeNotificationApi(),
        clock: () => now,
        onReady: () => ready += 1,
      );
      addTearDown(store.dispose);

      store.handleSocketMessage(<String, dynamic>{
        'type': 'ready',
        'unread_count': 3,
      });

      expect(ready, 1);
      expect(store.unreadCount, 3);
    });

    test('会员标题按语言本地化', () {
      expect(
        AppStrings(
          const Locale('zh'),
        ).notificationTitle('membership_granted_title'),
        'Pro 会员已开通',
      );
      expect(
        AppStrings(
          const Locale('en'),
        ).notificationTitle('membership_granted_title'),
        'Pro unlocked',
      );
    });
  });

  group('会员状态覆盖', () {
    test('推送只带关键字段时保留兑换记录与今日用量', () async {
      final _FakeMembershipApi api = _FakeMembershipApi(_free());
      final MembershipStore store = MembershipStore(api: api);
      addTearDown(store.dispose);
      store.bindUser('u1');
      await store.ensureLoaded();
      expect(store.isPro, isFalse);
      expect(store.data!.assistantUsedToday, 2);

      store.applyRemote(<String, dynamic>{
        'plan': 'pro',
        'plan_name': 'HostBox Pro',
        'active': true,
        'expires_at': '2026-12-19T00:00:00Z',
        'assistant_daily_limit': 200,
        'pro_daily_limit': 200,
      });

      expect(store.isPro, isTrue);
      expect(store.data!.planName, 'HostBox Pro');
      expect(store.data!.expiresAt, isNotNull);
      // 推送没带今日用量，沿用本地值，不能清成 0。
      expect(store.data!.assistantUsedToday, 2);
      expect(api.fetches, 1);
    });

    test('未登录时忽略推送', () {
      final MembershipStore store = MembershipStore(
        api: _FakeMembershipApi(_free()),
      );
      addTearDown(store.dispose);

      store.applyRemote(<String, dynamic>{'plan': 'pro', 'active': true});
      expect(store.data, isNull);
    });
  });
}
