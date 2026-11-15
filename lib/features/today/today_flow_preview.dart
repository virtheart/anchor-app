import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// 开发预览入口：把 B03 / B05 / B07 / B08 与 M · States 三页串起来。
///
/// 设计稿没有给这些流程页之间的跳转入口（B03 只在早间首次打开、
/// B05 是首次进入 Today 时的提醒、B07 是状态而非按钮、B08 由 B07 进入），
/// 而当前应用还没有真实的时间 / 网络 / 同步状态，所以这里用一个
/// **长按底部 Today 胶囊**才出现的隐藏菜单提供预览。
/// 它不改变任何设计稿里的视觉，也不需要时可以整文件删除。
class TodayFlowPreview extends StatelessWidget {
  const TodayFlowPreview({super.key, required this.strings});

  static Key keyFor(int index) => Key('flow_preview_$index');

  /// 与 HomePage._openFlowPreview 的 switch 一一对应。
  static const List<IconData> icons = <IconData>[
    Icons.wb_sunny_outlined, // 0 B03 Morning brief
    Icons.history, // 1 B05 Overdue reschedule
    Icons.done_all, // 2 B07 All done
    Icons.nightlight_round, // 3 B08 Evening review
    Icons.wifi_off, // 4 M01 Offline
    Icons.sync_problem, // 5 M02 Sync error
    Icons.hourglass_top, // 6 M03 Loading
  ];

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<String> items = strings.flowPreviewItems;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.flowPreviewTitle,
            style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            strings.flowPreviewNote,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  Container(height: 1, color: c.borderSubtle),
              itemBuilder: (BuildContext context, int index) => Semantics(
                button: true,
                label: items[index],
                child: GestureDetector(
                  key: keyFor(index),
                  onTap: () => Navigator.of(context).pop(index),
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: <Widget>[
                        Icon(icons[index], size: 20, color: c.textPrimary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            items[index],
                            style: AppTextStyles.bodyMediumMedium.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: c.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 长按 Today Tab 后弹出；返回被点条目的下标，取消返回 null。
  static Future<int?> show(
    BuildContext context, {
    required AppStrings strings,
  }) =>
      AnchorSheet.show<int>(
        context,
        height: 600,
        child: TodayFlowPreview(strings: strings),
      );
}
