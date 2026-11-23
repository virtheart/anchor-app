import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

class CommentAuthorData {
  const CommentAuthorData({
    required this.id,
    required this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String displayName;
  final String? avatarUrl;

  factory CommentAuthorData.fromJson(Map<String, dynamic> json) =>
      CommentAuthorData(
        id: json['id'] as String,
        displayName: json['display_name'] as String? ?? 'HostBox 用户',
        avatarUrl: json['avatar_url'] as String?,
      );
}

class TaskCommentData {
  const TaskCommentData({
    required this.id,
    required this.taskId,
    required this.body,
    required this.author,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String body;
  final CommentAuthorData author;
  final DateTime createdAt;

  factory TaskCommentData.fromJson(Map<String, dynamic> json) =>
      TaskCommentData(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        body: json['body'] as String? ?? '',
        author: CommentAuthorData.fromJson(
          json['author'] as Map<String, dynamic>? ?? const <String, dynamic>{},
        ),
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}

class TaskActivityData {
  const TaskActivityData({
    required this.id,
    required this.kind,
    required this.summary,
    required this.createdAt,
    this.actor,
  });

  final String id;
  final String kind;
  final String summary;
  final DateTime createdAt;
  final CommentAuthorData? actor;

  factory TaskActivityData.fromJson(Map<String, dynamic> json) =>
      TaskActivityData(
        id: json['id'] as String,
        kind: json['kind'] as String? ?? 'updated',
        summary: json['summary'] as String? ?? '',
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
        actor: json['actor'] is Map<String, dynamic>
            ? CommentAuthorData.fromJson(json['actor'] as Map<String, dynamic>)
            : null,
      );
}

class TaskAttachmentData {
  const TaskAttachmentData({
    required this.id,
    required this.taskId,
    required this.name,
    required this.contentType,
    required this.sizeBytes,
    required this.downloadPath,
    required this.createdAt,
    this.uploader,
  });

  final String id;
  final String taskId;
  final String name;
  final String contentType;
  final int sizeBytes;
  final String downloadPath;
  final DateTime createdAt;
  final CommentAuthorData? uploader;

  factory TaskAttachmentData.fromJson(Map<String, dynamic> json) =>
      TaskAttachmentData(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        name: json['name'] as String? ?? '附件',
        contentType: json['content_type'] as String? ?? '',
        sizeBytes: json['size_bytes'] as int? ?? 0,
        downloadPath: json['download_path'] as String? ?? '',
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
        uploader: json['uploader'] is Map<String, dynamic>
            ? CommentAuthorData.fromJson(
                json['uploader'] as Map<String, dynamic>,
              )
            : null,
      );
}

abstract interface class CollaborationApi {
  Future<List<TaskCommentData>> listComments(String taskId);

  Future<TaskCommentData> addComment(String taskId, String body);

  Future<void> deleteComment(String taskId, String commentId);

  Future<List<TaskActivityData>> listActivity(String taskId);

  Future<List<TaskAttachmentData>> listAttachments(String taskId);

  Future<TaskAttachmentData> uploadAttachment({
    required String taskId,
    required String name,
    required Uint8List bytes,
  });

  Future<void> deleteAttachment(String attachmentId);

  Future<Uint8List> downloadAttachment(TaskAttachmentData attachment);
}

class DioCollaborationApi implements CollaborationApi {
  DioCollaborationApi(this._session, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 60),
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

  List<Map<String, dynamic>> _list(dynamic data) {
    final List<dynamic> items = data is List<dynamic>
        ? data
        : (data as Map<String, dynamic>?)?['items'] as List<dynamic>? ??
              const <dynamic>[];
    return items.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<List<TaskCommentData>> listComments(String taskId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/tasks/$taskId/comments',
        options: _auth(token),
      ),
    );
    return _list(response.data)
        .map(TaskCommentData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<TaskCommentData> addComment(String taskId, String body) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/tasks/$taskId/comments',
        data: <String, dynamic>{'body': body},
        options: _auth(token),
      ),
    );
    return TaskCommentData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteComment(String taskId, String commentId) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/tasks/$taskId/comments/$commentId',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<List<TaskActivityData>> listActivity(String taskId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/tasks/$taskId/activity',
        options: _auth(token),
      ),
    );
    return _list(response.data)
        .map(TaskActivityData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<TaskAttachmentData>> listAttachments(String taskId) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        '/app/tasks/$taskId/attachments',
        options: _auth(token),
      ),
    );
    return _list(response.data)
        .map(TaskAttachmentData.fromJson)
        .toList(growable: false);
  }

  @override
  Future<TaskAttachmentData> uploadAttachment({
    required String taskId,
    required String name,
    required Uint8List bytes,
  }) async {
    final FormData form = FormData.fromMap(<String, dynamic>{
      'file': MultipartFile.fromBytes(bytes, filename: name),
    });
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.post<dynamic>(
        '/app/tasks/$taskId/attachments',
        data: form,
        options: _auth(token),
      ),
    );
    return TaskAttachmentData.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteAttachment(String attachmentId) async {
    await _authorized(
      (String token) => _dio.delete<dynamic>(
        '/app/attachments/$attachmentId',
        options: _auth(token),
      ),
    );
  }

  @override
  Future<Uint8List> downloadAttachment(TaskAttachmentData attachment) async {
    final Response<dynamic> response = await _authorized(
      (String token) => _dio.get<dynamic>(
        attachment.downloadPath,
        options: Options(
          headers: <String, String>{'Authorization': 'Bearer $token'},
          responseType: ResponseType.bytes,
        ),
      ),
    );
    final dynamic data = response.data;
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    throw const ApiException(detail: '附件下载失败');
  }
}
