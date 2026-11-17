import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_app/core/sharing_api.dart';
import 'package:anchor_app/core/sharing_scope.dart';
import 'package:anchor_app/core/sharing_store.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';
import 'package:anchor_app/features/sharing/shared_projects_page.dart';

SharingMemberData _member(
  String id, {
  String? name,
  MemberRole role = MemberRole.editor,
  bool isMe = false,
}) => SharingMemberData(
  userId: id,
  displayName: name ?? id,
  role: role,
  isMe: isMe,
  joinedAt: DateTime(2026, 11, 10),
);

ProjectInvitationData _invitation(
  String id,
  String email, {
  MemberRole role = MemberRole.editor,
}) => ProjectInvitationData(
  id: id,
  email: email,
  role: role,
  message: '',
  createdAt: DateTime.now().subtract(const Duration(days: 2)),
);

MyInvitationData _mine(String id, String project) => MyInvitationData(
  id: id,
  projectId: 'p-$id',
  projectName: project,
  projectColor: 'blue',
  inviterName: 'Riley Carter',
  role: MemberRole.editor,
  message: 'Join us',
  createdAt: DateTime(2026, 11, 16),
);

class _FakeSharingApi implements SharingApi {
  _FakeSharingApi({
    this.myRole = MemberRole.owner,
    List<SharingMemberData>? members,
    List<ProjectInvitationData>? invitations,
    List<MyInvitationData>? mine,
  }) : members = members ?? <SharingMemberData>[_member('me', isMe: true)],
       invitations = invitations ?? <ProjectInvitationData>[],
       mine = mine ?? <MyInvitationData>[];

  MemberRole myRole;
  final List<SharingMemberData> members;
  final List<ProjectInvitationData> invitations;
  final List<MyInvitationData> mine;

  int memberLoads = 0;
  int invitationLoads = 0;
  int resends = 0;
  int revokes = 0;

  @override
  Future<ProjectMembership> listMembers(String projectId) async {
    memberLoads += 1;
    return ProjectMembership(
      myRole: myRole,
      members: List<SharingMemberData>.of(members),
    );
  }

  @override
  Future<SharingMemberData> updateMemberRole(
    String projectId,
    String userId,
    MemberRole role,
  ) async {
    final int index = members.indexWhere(
      (SharingMemberData member) => member.userId == userId,
    );
    final SharingMemberData current = members[index];
    final SharingMemberData updated = SharingMemberData(
      userId: current.userId,
      displayName: current.displayName,
      role: role,
      isMe: current.isMe,
      joinedAt: current.joinedAt,
    );
    members[index] = updated;
    return updated;
  }

  @override
  Future<void> removeMember(String projectId, String userId) async {
    members.removeWhere((SharingMemberData member) => member.userId == userId);
  }

  @override
  Future<List<ProjectInvitationData>> listInvitations(String projectId) async {
    invitationLoads += 1;
    return List<ProjectInvitationData>.of(invitations);
  }

  @override
  Future<ProjectInvitationData> createInvitation(
    String projectId, {
    required String email,
    required MemberRole role,
    String message = '',
  }) async {
    final ProjectInvitationData created = ProjectInvitationData(
      id: 'inv-${invitations.length + 1}',
      email: email,
      role: role,
      message: message,
      createdAt: DateTime.now(),
    );
    invitations.add(created);
    return created;
  }

  @override
  Future<ProjectInvitationData?> resendInvitation(
    String projectId,
    String invitationId,
  ) async {
    resends += 1;
    return invitations.firstWhere(
      (ProjectInvitationData item) => item.id == invitationId,
    );
  }

  @override
  Future<void> revokeInvitation(String projectId, String invitationId) async {
    revokes += 1;
    invitations.removeWhere(
      (ProjectInvitationData item) => item.id == invitationId,
    );
  }

  @override
  Future<List<MyInvitationData>> listMyInvitations() async =>
      List<MyInvitationData>.of(mine);

  @override
  Future<void> acceptInvitation(String invitationId) async {
    mine.removeWhere((MyInvitationData item) => item.id == invitationId);
  }

  @override
  Future<void> declineInvitation(String invitationId) async {
    mine.removeWhere((MyInvitationData item) => item.id == invitationId);
  }
}

Future<void> _pumpPage(WidgetTester tester, Widget home) async {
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
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('SharingStore', () {
    test('owner 载入成员与待接受邀请，非 owner 不查邀请', () async {
      final _FakeSharingApi api = _FakeSharingApi(
        members: <SharingMemberData>[
          _member('me', isMe: true, role: MemberRole.owner),
          _member('b', name: 'Ben'),
        ],
        invitations: <ProjectInvitationData>[_invitation('i1', 'a@b.co')],
      );
      final SharingStore store = SharingStore(api: api);
      addTearDown(store.dispose);

      await store.loadProject('p1');

      expect(store.membershipFor('p1')!.members, hasLength(2));
      expect(store.invitationsFor('p1').single.email, 'a@b.co');
      expect(api.invitationLoads, 1);
    });

    test('editor 打开项目只取成员，不请求待接受邀请', () async {
      final _FakeSharingApi api = _FakeSharingApi(myRole: MemberRole.editor);
      final SharingStore store = SharingStore(api: api);
      addTearDown(store.dispose);

      await store.loadProject('p1');

      expect(store.membershipFor('p1')!.myRole, MemberRole.editor);
      expect(api.invitationLoads, 0);
    });

    test('邀请、重发、改角色都同步到快照', () async {
      final _FakeSharingApi api = _FakeSharingApi(
        members: <SharingMemberData>[
          _member('me', isMe: true, role: MemberRole.owner),
          _member('b', name: 'Ben'),
        ],
      );
      final SharingStore store = SharingStore(api: api);
      addTearDown(store.dispose);
      await store.loadProject('p1');

      await store.invite('p1', email: 'new@x.co', role: MemberRole.viewer);
      expect(store.invitationsFor('p1').single.email, 'new@x.co');

      final String invitationId = store.invitationsFor('p1').single.id;
      await store.resend('p1', invitationId);
      expect(api.resends, 1);

      await store.updateRole('p1', 'b', MemberRole.viewer);
      final SharingMemberData updated = store
          .membershipFor('p1')!
          .members
          .firstWhere((SharingMemberData m) => m.userId == 'b');
      expect(updated.role, MemberRole.viewer);

      await store.removeMember('p1', 'b');
      expect(store.membershipFor('p1')!.members, hasLength(1));
    });

    test('接受邀请后移除邀请并清掉该项目的成员缓存', () async {
      final _FakeSharingApi api = _FakeSharingApi(
        mine: <MyInvitationData>[_mine('i1', 'Studio')],
      );
      final SharingStore store = SharingStore(api: api);
      addTearDown(store.dispose);
      await store.loadMyInvitations();
      await store.loadProject('p-i1');
      expect(store.myInvitations, hasLength(1));

      await store.accept(store.myInvitations.single);

      expect(store.myInvitations, isEmpty);
      expect(store.membershipFor('p-i1'), isNull);
    });
  });

  testWidgets('Shared projects 页展示并接受真实邀请', (WidgetTester tester) async {
    final _FakeSharingApi api = _FakeSharingApi(
      mine: <MyInvitationData>[_mine('i1', 'Studio')],
    );
    final SharingStore sharing = SharingStore(api: api);
    addTearDown(sharing.dispose);
    final InboxStore inbox = InboxStore();
    addTearDown(inbox.dispose);

    await _pumpPage(
      tester,
      SharingScope(
        store: sharing,
        child: SharedProjectsPage(store: inbox),
      ),
    );

    expect(find.text('Invitations'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('shared_invitation_i1')),
        matching: find.text('Studio'),
      ),
      findsOneWidget,
    );
    expect(find.text('Riley Carter invited you as Editor'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shared_invitation_accept_i1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shared_invitation_i1')), findsNothing);
    expect(find.text('Invitations'), findsNothing);
    expect(find.byType(SharedProjectsPage), findsOneWidget);
  });
}
