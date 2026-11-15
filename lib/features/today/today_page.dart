import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/widgets/page_placeholder.dart';

/// 今天：设计稿 B01 Today，当前只放占位。
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return PagePlaceholder(text: s.placeholder(s.todayTitle));
  }
}
