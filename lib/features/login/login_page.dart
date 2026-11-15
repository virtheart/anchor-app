import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';

/// 登录页占位：等待按设计稿实现，当前只保留一个文字占位。
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text(AppStrings.of(context).loginPlaceholder)),
    );
  }
}
