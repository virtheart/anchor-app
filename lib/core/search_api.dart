import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/task_api.dart';

/// 一条任务搜索结果。
///
/// 服务端只返回展示所需字段；标题已经是最终文案，项目名也带上了颜色 key，
/// 页面不需要再回查 InboxStore 才能渲染。
class SearchTaskHit {
  const SearchTaskHit({
    required this.id,
    required this.title,
    required this.priority,
    this.projectId,
    this.projectName,
    this.projectColor,
    this.done = false,
    this.scheduledOn,
    this.assigneeId,
    this.assigneeName,
  });

  final String id;
  final String title;
  final int priority;
  final String? projectId;
  final String? projectName;
  final String? projectColor;
  final bool done;
  final DateTime? scheduledOn;
  final String? assigneeId;
  final String? assigneeName;

  factory SearchTaskHit.fromJson(Map<String, dynamic> json) => SearchTaskHit(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    priority: (json['priority'] as num?)?.toInt() ?? 4,
    projectId: json['project_id'] as String?,
    projectName: json['project_name'] as String?,
    projectColor: json['project_color'] as String?,
    done: json['done'] as bool? ?? false,
    scheduledOn: DateTime.tryParse(json['scheduled_on'] as String? ?? ''),
    assigneeId: json['assignee_id'] as String?,
    assigneeName: json['assignee_name'] as String?,
  );
}

/// 一条项目搜索结果，带进度计数。
class SearchProjectHit {
  const SearchProjectHit({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.taskCount,
    required this.doneCount,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final int taskCount;
  final int doneCount;

  factory SearchProjectHit.fromJson(Map<String, dynamic> json) =>
      SearchProjectHit(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        icon: json['icon'] as String? ?? 'hash',
        color: json['color'] as String? ?? 'blue',
        taskCount: (json['task_count'] as num?)?.toInt() ?? 0,
        doneCount: (json['done_count'] as num?)?.toInt() ?? 0,
      );
}

class SearchResponse {
  const SearchResponse({
    required this.tasks,
    required this.projects,
    this.source = 'database',
  });

  static const SearchResponse empty = SearchResponse(
    tasks: <SearchTaskHit>[],
    projects: <SearchProjectHit>[],
  );

  final List<SearchTaskHit> tasks;
  final List<SearchProjectHit> projects;

  /// `meilisearch` 或 `database`（后端回退），调试与降级提示用。
  final String source;

  int get total => tasks.length + projects.length;
  bool get isEmpty => total == 0;

  factory SearchResponse.fromJson(Map<String, dynamic> json) => SearchResponse(
    tasks: <SearchTaskHit>[
      for (final dynamic item
          in json['tasks'] as List<dynamic>? ?? const <dynamic>[])
        SearchTaskHit.fromJson(item as Map<String, dynamic>),
    ],
    projects: <SearchProjectHit>[
      for (final dynamic item
          in json['projects'] as List<dynamic>? ?? const <dynamic>[])
        SearchProjectHit.fromJson(item as Map<String, dynamic>),
    ],
    source: json['source'] as String? ?? 'database',
  );
}

abstract interface class SearchApi {
  Future<SearchResponse> search({
    String query = '',
    String? due,
    int? priority,
    bool assigned = false,
    int limit = 20,
  });
}

class DioSearchApi implements SearchApi {
  DioSearchApi(this._session, {String? baseUrl, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: const <String, String>{'Accept': 'application/json'},
            ),
          );

  final TaskAccessTokenSource _session;
  final Dio _dio;

  @override
  Future<SearchResponse> search({
    String query = '',
    String? due,
    int? priority,
    bool assigned = false,
    int limit = 20,
  }) async {
    final Map<String, dynamic> params = <String, dynamic>{'limit': limit};
    final String q = query.trim();
    if (q.isNotEmpty) params['q'] = q;
    if (due != null) params['due'] = due;
    if (priority != null) params['priority'] = priority;
    if (assigned) params['assigned'] = true;

    final Response<dynamic> response = await _session.withAccessToken(
      (String token) async {
        try {
          return await _dio.get<dynamic>(
            '/app/search',
            queryParameters: params,
            options: Options(
              headers: <String, String>{'Authorization': 'Bearer $token'},
            ),
          );
        } on DioException catch (error) {
          final Response<dynamic>? res = error.response;
          final dynamic data = res?.data;
          String? detail;
          if (data is Map<String, dynamic> && data['detail'] is String) {
            detail = data['detail'] as String;
          }
          if (detail == null && error.type != DioExceptionType.badResponse) {
            detail = '网络连接失败，请稍后重试';
          }
          throw ApiException(statusCode: res?.statusCode, detail: detail);
        }
      },
    );
    return SearchResponse.fromJson(response.data as Map<String, dynamic>);
  }
}

/// 让搜索页拿到服务端搜索；单页测试不挂 Scope 时走本地数据。
class SearchApiScope extends InheritedWidget {
  const SearchApiScope({super.key, required this.api, required super.child});

  final SearchApi api;

  static SearchApi? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SearchApiScope>()?.api;

  @override
  bool updateShouldNotify(SearchApiScope oldWidget) => oldWidget.api != api;
}
