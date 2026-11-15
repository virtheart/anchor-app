import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/widgets/page_placeholder.dart';

/// 收件箱：设计稿 D01 Inbox，当前只放占位。
class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    return PagePlaceholder(text: s.placeholder(s.inboxTitle));
  }
}
