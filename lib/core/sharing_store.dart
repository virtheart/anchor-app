import 'package:flutter/foundation.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/sharing_api.dart';

/// 项目成员、待发邀请与「发给我的邀请」的内存快照。
class SharingStore extends ChangeNotifier {
  SharingStore({required this.api});

  final SharingApi api;

  final Map<String, ProjectMembership> _memberships =
      <String, ProjectMembership>{};
  final Map<String, List<ProjectInvitationData>> _invitations =
      <String, List<ProjectInvitationData>>{};
  final Map<String, Future<void>?> _loads = <String, Future<void>>{};
  List<MyInvitationData> _myInvitations = const <MyInvitationData>[];

  String? _userId;
  bool _disposed = false;
  bool _loadedMine = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  ProjectMembership? membershipFor(String projectId) => _memberships[projectId];

  List<ProjectInvitationData> invitationsFor(String projectId) =>
      List<ProjectInvitationData>.unmodifiable(
        _invitations[projectId] ?? const <ProjectInvitationData>[],
      );

  List<MyInvitationData> get myInvitations =>
      List<MyInvitationData>.unmodifiable(_myInvitations);

  bool loading(String projectId) => _loads[projectId] != null;

  void bindUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _memberships.clear();
    _invitations.clear();
    _loads.clear();
    _myInvitations = const <MyInvitationData>[];
    _loadedMine = false;
    _notify();
  }

  Future<void> ensureLoaded() async {
    if (_loadedMine) return;
    await loadMyInvitations();
  }

  Future<void> loadMyInvitations() async {
    try {
      final List<MyInvitationData> invitations = await api.listMyInvitations();
      if (_disposed) return;
      _myInvitations = invitations;
      _loadedMine = true;
      _notify();
    } on ApiException catch (error) {
      debugPrint('SharingStore.loadMyInvitations failed: $error');
    }
  }

  Future<void> loadProject(String projectId, {bool force = false}) {
    final Future<void>? running = _loads[projectId];
    if (running != null) return running;
    if (_memberships.containsKey(projectId) &&
        _invitations.containsKey(projectId) &&
        !force) {
      return Future<void>.value();
    }
    final Future<void> operation = _performLoad(projectId);
    _loads[projectId] = operation;
    return operation.whenComplete(() {
      if (identical(_loads[projectId], operation)) {
        _loads.remove(projectId);
      }
    });
  }

  Future<void> _performLoad(String projectId) async {
    if (_disposed) return;
    _notify();
    try {
      final ProjectMembership membership = await api.listMembers(projectId);
      if (_disposed) return;
      _memberships[projectId] = membership;
      if (membership.myRole == MemberRole.owner) {
        final List<ProjectInvitationData> pending = await api.listInvitations(
          projectId,
        );
        if (_disposed) return;
        _invitations[projectId] = pending;
      } else {
        _invitations[projectId] = const <ProjectInvitationData>[];
      }
    } on ApiException catch (error) {
      debugPrint('SharingStore.loadProject failed: $error');
    } finally {
      _notify();
    }
  }

  Future<SharingMemberData> updateRole(
    String projectId,
    String userId,
    MemberRole role,
  ) async {
    final SharingMemberData updated = await api.updateMemberRole(
      projectId,
      userId,
      role,
    );
    final ProjectMembership? membership = _memberships[projectId];
    if (membership != null) {
      _memberships[projectId] = ProjectMembership(
        myRole: membership.myRole,
        members: <SharingMemberData>[
          for (final SharingMemberData member in membership.members)
            if (member.userId == userId) updated else member,
        ],
      );
      _notify();
    }
    return updated;
  }

  Future<void> removeMember(String projectId, String userId) async {
    await api.removeMember(projectId, userId);
    final ProjectMembership? membership = _memberships[projectId];
    if (membership == null) return;
    _memberships[projectId] = ProjectMembership(
      myRole: membership.myRole,
      members: membership.members
          .where((SharingMemberData member) => member.userId != userId)
          .toList(growable: false),
    );
    _notify();
  }

  /// 发一份邀请；成功后刷新该项目的待接受列表。
  Future<ProjectInvitationData> invite(
    String projectId, {
    required String email,
    required MemberRole role,
    String message = '',
  }) async {
    final ProjectInvitationData created = await api.createInvitation(
      projectId,
      email: email,
      role: role,
      message: message,
    );
    await loadProject(projectId, force: true);
    return created;
  }

  Future<void> resend(String projectId, String invitationId) async {
    await api.resendInvitation(projectId, invitationId);
    await loadProject(projectId, force: true);
  }

  Future<void> revoke(String projectId, String invitationId) async {
    await api.revokeInvitation(projectId, invitationId);
    await loadProject(projectId, force: true);
  }

  Future<void> accept(MyInvitationData invitation) async {
    await api.acceptInvitation(invitation.id);
    _myInvitations = _myInvitations
        .where((MyInvitationData item) => item.id != invitation.id)
        .toList(growable: false);
    _memberships.remove(invitation.projectId);
    _invitations.remove(invitation.projectId);
    _notify();
  }

  Future<void> decline(MyInvitationData invitation) async {
    await api.declineInvitation(invitation.id);
    _myInvitations = _myInvitations
        .where((MyInvitationData item) => item.id != invitation.id)
        .toList(growable: false);
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
