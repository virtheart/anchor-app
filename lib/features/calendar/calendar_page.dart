import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/widgets/page_placeholder.dart';

/// 日历：设计稿 E01 Calendar - Day，当前只放占位。
class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return PagePlaceholder(text: s.placeholder(s.calendarTitle));
  }
}
