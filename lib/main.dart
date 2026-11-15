import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anchor_app/app.dart';
import 'package:anchor_app/core/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 全局启动初始化：登录态依赖本地存储，必须在渲染第一个页面前完成。
  final prefs = await SharedPreferences.getInstance();
  runApp(AnchorTodoApp(auth: AuthRepository(prefs)));
}
