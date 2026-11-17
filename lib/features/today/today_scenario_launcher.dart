/// 从通知中心打开 Today 的简报 / 晚间回顾。
///
/// 这两个页面依赖 Today 当前的排序、专注统计和逾期数据，由 TodayPage 在
/// 挂载时注册；通知中心只负责先把路由栈退回首页再调用。
class TodayScenarioLauncher {
  TodayScenarioLauncher._();

  static Future<bool> Function()? openMorningBrief;
  static Future<bool> Function()? openEveningReview;

  static void register({
    required Future<bool> Function() morningBrief,
    required Future<bool> Function() eveningReview,
  }) {
    openMorningBrief = morningBrief;
    openEveningReview = eveningReview;
  }

  static void unregister() {
    openMorningBrief = null;
    openEveningReview = null;
  }
}
