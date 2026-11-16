import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// B01 / B06 顶部头像问候行（设计稿 Header，402 画布 x=20、y=70、362×44）。
///
/// B01 是「Good morning, Riley」，B06 首次运行是「Welcome, Riley」，
/// 所以日期与问候由外部传入；Ask / 铃铛是纯展示，等 AI 与通知流程接入再挂回调。
class TodayHeader extends StatelessWidget {
  /// 头像入口（L01 Profile）的 key，便于测试定位。
  static const Key avatarKey = Key('today_header_avatar');

  /// 铃铛入口（K03 Notifications）的 key，便于测试定位。
  static const Key notificationsKey = Key('today_header_notifications');

  const TodayHeader({
    super.key,
    required this.strings,
    required this.date,
    required this.greeting,
    this.showNotificationDot = true,
    this.onAsk,
    this.onNotifications,
    this.onAvatar,
  });

  final AppStrings strings;
  final String date;
  final String greeting;
  final bool showNotificationDot;
  final VoidCallback? onAsk;
  final VoidCallback? onNotifications;

  /// L · Profile 的入口：设计稿 B01 左上就是用户头像。
  final VoidCallback? onAvatar;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SizedBox(
      height: 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // 设计稿是用户照片：直接复用 L01 Avatar Photo 导出的资源，
          // 保证 B01 头像与 L01 大头像看起来是同一个人。
          Semantics(
            button: true,
            label: strings.avatarLabel,
            child: GestureDetector(
              key: avatarKey,
              onTap: onAvatar,
              child: ClipOval(
                child: Image.asset(
                  'assets/images/profile_avatar.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  date,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMediumRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                Text(
                  greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLargeMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            label: strings.askLabel,
            child: GestureDetector(
              onTap: onAsk,
              child: Container(
                width: 75,
                height: 40,
                decoration: BoxDecoration(
                  color: c.bgPrimary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.auto_awesome, size: 18, color: c.textOnPrimary),
                    const SizedBox(width: 6),
                    Text(
                      strings.askLabel,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: c.textOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: strings.notificationsLabel,
            child: GestureDetector(
              key: notificationsKey,
              onTap: onNotifications,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      decoration: BoxDecoration(
                        color: c.bgSurface,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.notifications_none,
                        size: 20,
                        color: c.textPrimary,
                      ),
                    ),
                    if (showNotificationDot)
                      Positioned(
                        right: 1,
                        top: 1,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: c.bgDanger,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.bgSurface, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
