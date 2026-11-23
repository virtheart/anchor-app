import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

enum MemberRole { owner, editor, viewer }

MemberRole parseMemberRole(String? value) => switch (value) {
  'owner' => MemberRole.owner,
  'viewer' => MemberRole.viewer,
  _ => MemberRole.editor,
};

class SharingMemberData {
  const SharingMemberData({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.isMe,
    this.avatarUrl,
    this.joinedAt,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final MemberRole role;
  final bool isMe;
  final DateTime? joinedAt;

  factory SharingMemberData.fromJson(Map<String, dynamic> json) =>
      SharingMemberData(
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String? ?? 'HostBox 用户',
        avatarUrl: json['avatar_url'] as String?,
        role: parseMemberRole(json['role'] as String?),
        isMe: json['is_me'] as bool? ?? false,
        joinedAt: DateTime.tryParse(json['joined_at'] as String? ?? ''),
      );
}

class ProjectMembership {
  const ProjectMembership({required this.myRole, required this.members});

  final MemberRole myRole;
  final List<SharingMemberData> members;

  factory ProjectMembership.fromJson(Map<String, dynamic> json) =>
      ProjectMembership(
        myRole: parseMemberRole(json['my_role'] as String?),
        members: (json['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(SharingMemberData.fromJson)
            .toList(growable: false),
      );
}

class ProjectInvitationData {
  const ProjectInvitationData({
    required this.id,
    required this.email,
    required this.role,
    required this.message,
    this.sentAt,
    this.createdAt,
    this.emailSent = true,
  });

  final String id;
  final String email;
  final MemberRole role;
  final String message;
  final DateTime? sentAt;
  final DateTime? createdAt;
  final bool emailSent;

  factory ProjectInvitationData.fromJson(Map<String, dynamic> json) =>
      ProjectInvitationData(
        id: json['id'] as String,
        email: json['email'] as String? ?? '',
        role: parseMemberRole(json['role'] as String?),
        message: json['message'] as String? ?? '',
        sentAt: DateTime.tryParse(json['sent_at'] as String? ?? ''),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
        emailSent: json['email_sent'] as bool? ?? true,
      );
}

class MyInvitationData {
  const MyInvitationData({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.projectColor,
    required this.inviterName,
    required this.role,
    required this.message,
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String projectName;
  final String projectColor;
  final String inviterName;
  final MemberRole role;
  final String message;
  final DateTime? createdAt;

  factory MyInvitationData.fromJson(Map<String, dynamic> json) =>
      MyInvitationData(
        id: json['id'] as String,
        projectId: json['project_id'] as String,
        projectName: json['project_name'] as String? ?? '',
        projectColor: json['project_color'] as String? ?? 'blue',
        inviterName: json['inviter_name'] as String? ?? 'HostBox 用户',
        role: parseMemberRole(json['role'] as String?),
        message: json['message'] as String? ?? '',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
}

abstract interface class SharingApi {
  Future<ProjectMembership> listMembers(String projectId);

  Future<SharingMemberData> updateMemberRole(
    String projectId,
    String userId,
    MemberRole role,
  );

  Future<void> removeMember(String projectId, String userId);

  Future<List<ProjectInvitationData>> listInvitations(String projectId);

  Future<ProjectInvitationData> createInvitation(
    String projectId, {
    required String email,
    required MemberRole role,
    String message = '',
  });

  Future<ProjectInvitationData?> resendInvitation(
    String projectId,
    String invitationId,
  );

  Future<void> revokeInvitation(String projectId, String invitationId);

  Future<List<MyInvitationData>> listMyInvitations();

  Future<void> acceptInvitation(String invitationId);

  Future<void> declineInvitation(String invitationId);
}

class DioSharingApi implements SharingApi {
  DioSharingApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final TaskAccessTokenSource _session;
  final Dio _dio;

  Never _fail(DioException error) {
    final Response<dynamic>? response = error.response;
    final dynamic data = response?.data;
    String? detail;
    String? code;
    String? feature;
    if (data is Map<String, dynamic>) {
      final dynamic raw = data['detail'];
      if (raw is String) {
        detail = raw;
      } else if (raw is List<dynamic>) {
        detail = raw
            .whereType<Map<String, dynamic>>()
            .map((Map<String, dynamic> item) => item['msg'])
            .whereType<String>()
            .join('；');
      } else if (raw is Map<String, dynamic>) {
        // 结构化错误：{"code":"pro_required","feature":"collaboration","message":"..."}
        detail = raw['message'] as String?;
        code = raw['code'] as String?;
        feature = raw['feature'] as String?;
      }
    }
    if (detail == null && error.type != DioExceptionType.badResponse) {
      detail = '网络连接失败，请稍后重试';
    }
    throw ApiException(
      statusCode: response?.statusCode,
      detail: detail,
      code: code,
      feature: feature,
    );
  }

  Future<Response<dynamic>> _authorized(
    Future<Response<dynamic>> Function(String token) send,
  ) => _session.withAccessToken((String token) async {
    try {
      return await send(token);
    } on DioException catch (error) {
      _fail(error);
    }
  });

  Options _auth(String token) =>
      Options(headers: <String, String>{'Authorization': 'Bearer $token'});

  static List<Map<String, dynamic>> _items(dynamic data) {
    final List<dynamic> items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : data as List<dynamic>? ?? const <dynamic>[];
    return items.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<ProjectMembership> listMembers(String projectId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/projects/$projectId/members',
        options: _auth(token),
      ),
    );
    return ProjectMembership.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<SharingMemberData> updateMemberRole(
    String projectId,
    String userId,
    MemberRole role,
  ) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.patch<dynamic>(
        '/app/projects/$projectId/members/$userId',
        data: <String, dynamic>{'role': role.name},
        options: _auth(token),
      ),
    );
    return SharingMemberData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> removeMember(String projectId, String userId) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/projects/$projectId/members/$userId',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<List<ProjectInvitationData>> listInvitations(String projectId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/projects/$projectId/invitations',
        options: _auth(token),
      ),
    );
    return _items(response.data).map(ProjectInvitationData.fromJson).toList();
  }

  @override
  Future<ProjectInvitationData> createInvitation(
    String projectId, {
    required String email,
    required MemberRole role,
    String message = '',
  }) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/projects/$projectId/invitations',
        data: <String, dynamic>{
          'email': email,
          'role': role.name,
          'message': message,
        },
        options: _auth(token),
      ),
    );
    return ProjectInvitationData.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<ProjectInvitationData?> resendInvitation(
    String projectId,
    String invitationId,
  ) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/projects/$projectId/invitations/$invitationId/resend',
        options: _auth(token),
      ),
    );
    final dynamic data = response.data;
    if (data is! Map<String, dynamic>) return null;
    return ProjectInvitationData.fromJson(data);
  }

  @override
  Future<void> revokeInvitation(String projectId, String invitationId) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/projects/$projectId/invitations/$invitationId',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<List<MyInvitationData>> listMyInvitations() async {
    final Response<dynamic> response = await _authorized(
      (String token) =>
          _dio.get<dynamic>('/app/invitations', options: _auth(token)),
    );
    return _items(response.data).map(MyInvitationData.fromJson).toList();
  }

  @override
  Future<void> acceptInvitation(String invitationId) async {
    await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/invitations/$invitationId/accept',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<void> declineInvitation(String invitationId) async {
    await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/invitations/$invitationId/decline',
        options: _auth(token),
      ),
    );
  }
}
