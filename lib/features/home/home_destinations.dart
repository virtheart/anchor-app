import 'package:flutter/widgets.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/features/calendar/calendar_page.dart';
import 'package:anchor_app/features/habits/habits_page.dart';
import 'package:anchor_app/features/inbox/inbox_page.dart';
import 'package:anchor_app/features/today/today_page.dart';
import 'package:anchor_app/widgets/anchor_tab_spec.dart';

/// 一个导航目标 = 一个底部 Tab 的描述 + 该 Tab 的页面构造器。
///
/// 描述和页面绑在一起：增删、换序 Tab 只改 [homeDestinations] 一处；
/// AnchorTabBar 不认识任何具体页面，整组组件可被其它页面复用。
class HomeDestination {
  const HomeDestination({required this.tab, required this.page});

  final AnchorTabSpec tab;
  final WidgetBuilder page;
}

String _nav(String name) => 'assets/icons/nav/$name.png';

/// 主页面导航配置的唯一来源（顺序即 Tab 顺序）。
///
/// 图标是单色透明 PNG：未激活用描边版、激活用实心版，颜色由组件按设计 token
/// 运行时着色，所以这里只负责「哪个 Tab 用哪张图、跳哪个页」。
List<HomeDestination> homeDestinations(AppStrings s) => <HomeDestination>[
      HomeDestination(
        tab: AnchorTabSpec(
          label: s.todayTitle,
          icon: _nav('today'),
          activeIcon: _nav('today_fill'),
        ),
        page: (_) => const TodayPage(),
      ),
      HomeDestination(
        tab: AnchorTabSpec(
          label: s.inboxTitle,
          icon: _nav('inbox'),
          activeIcon: _nav('inbox_fill'),
        ),
        page: (_) => const InboxPage(),
      ),
      HomeDestination(
        tab: AnchorTabSpec(
          label: s.calendarTitle,
          icon: _nav('calendar'),
          activeIcon: _nav('calendar_fill'),
        ),
        page: (_) => const CalendarPage(),
      ),
      HomeDestination(
        tab: AnchorTabSpec(
          label: s.habitsTitle,
          icon: _nav('habits'),
          activeIcon: _nav('habits_fill'),
        ),
        page: (_) => const HabitsPage(),
      ),
    ];
