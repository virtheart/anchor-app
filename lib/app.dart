import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/splash/splash_page.dart';

class AnchorTodoApp extends StatelessWidget {
  const AnchorTodoApp({super.key, required this.auth, required this.settings});

  final AuthRepository auth;

  /// L03 Appearance 的 Light / Dark / Auto 会改这里；用 ListenableBuilder
  /// 让 MaterialApp 的 themeMode 跟着刷新，页面内部再按 Theme.brightness 取色。
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      auth: auth,
      child: AppSettingsScope(
        settings: settings,
        child: ListenableBuilder(
          listenable: settings,
          builder: (BuildContext context, Widget? _) => MaterialApp(
            title: 'Anchor 待办',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            // L02 的语言：null = 跟随系统；指定时强制该语言。
            locale: settings.locale,
            // 只支持英文与中文；en 放首位，系统为其他语言时兜底到英文。
            supportedLocales: const <Locale>[Locale('en'), Locale('zh')],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: SplashPage(auth: auth),
          ),
        ),
      ),
    );
  }
}
