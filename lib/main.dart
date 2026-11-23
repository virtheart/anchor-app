import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'package:anchor_app/app.dart';
import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 档案时区要参与「今天」的判断，先把 IANA 时区库装好，
  // 解析失败时 TaskStore 会回退设备本地。
  tzdata.initializeTimeZones();

  // 全局启动初始化：登录态与 L 分区的设置都依赖本地存储，
  // 必须在渲染第一个页面前完成，否则主题会先闪一下系统默认亮度。
  final prefs = await SharedPreferences.getInstance();
  runApp(
    AnchorTodoApp(
      auth: AuthRepository(prefs),
      settings: AppSettings(prefs: prefs),
    ),
  );
}
