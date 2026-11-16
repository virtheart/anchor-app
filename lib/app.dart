import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/core/task_api.dart';
import 'package:anchor_app/core/task_scope.dart';
import 'package:anchor_app/core/task_store.dart';
import 'package:anchor_app/features/splash/splash_page.dart';

class AnchorTodoApp extends StatefulWidget {
  const AnchorTodoApp({super.key, required this.auth, required this.settings});

  final AuthRepository auth;

  /// L03 Appearance 的 Light / Dark / Auto 会改这里；用 ListenableBuilder
  /// 让 MaterialApp 的 themeMode 跟着刷新，页面内部再按 Theme.brightness 取色。
  final AppSettings settings;

  @override
  State<AnchorTodoApp> createState() => _AnchorTodoAppState();
}

class _AnchorTodoAppState extends State<AnchorTodoApp> {
  late TaskStore _tasks;

  @override
  void initState() {
    super.initState();
    _tasks = TaskStore(DioTaskApi(widget.auth));
    widget.auth.addListener(_syncTaskUser);
    _syncTaskUser();
  }

  @override
  void didUpdateWidget(covariant AnchorTodoApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.auth != widget.auth) {
      oldWidget.auth.removeListener(_syncTaskUser);
      _tasks.dispose();
      _tasks = TaskStore(DioTaskApi(widget.auth));
      widget.auth.addListener(_syncTaskUser);
      _syncTaskUser();
    }
  }

  void _syncTaskUser() => _tasks.bindUser(widget.auth.user?.id);

  @override
  void dispose() {
    widget.auth.removeListener(_syncTaskUser);
    _tasks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      auth: widget.auth,
      child: TaskStoreScope(
        store: _tasks,
        child: AppSettingsScope(
          settings: widget.settings,
          child: ListenableBuilder(
            listenable: widget.settings,
            builder: (BuildContext context, Widget? _) => MaterialApp(
              title: 'Anchor 待办',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: widget.settings.themeMode,
              // L02 的语言：null = 跟随系统；指定时强制该语言。
              locale: widget.settings.locale,
              // 只支持英文与中文；en 放首位，系统为其他语言时兜底到英文。
              supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: SplashPage(auth: widget.auth),
            ),
          ),
        ),
      ),
    );
  }
}
