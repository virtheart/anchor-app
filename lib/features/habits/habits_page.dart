import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/widgets/page_placeholder.dart';

/// 习惯：设计稿 G01 Habits，当前只放占位。
class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return PagePlaceholder(text: s.placeholder(s.habitsTitle));
  }
}
