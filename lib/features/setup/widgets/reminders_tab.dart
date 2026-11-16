import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// A11 Notifications permission 的预览区：三条通知样例。
/// 纯展示，没有交互；底部两个按钮由 SetupPage 负责。
class RemindersTab extends StatelessWidget {
  const RemindersTab({super.key, required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final List<List<String>> rows = strings.reminderPreviews;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            for (int i = 0; i < rows.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 10),
              _PreviewCard(row: rows[i], height: i == 0 ? 78 : 64),
            ],
          ],
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.row, required this.height});

  /// [title, time, body]
  final List<String> row;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.xxl - 2),
        border: Border.all(color: c.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.highlightMarker,
              borderRadius: BorderRadius.circular(AppRadius.md - 1),
            ),
            // 黄色块上的勾号两态都是 ink（highlight/on-marker）。
            child: Icon(Icons.check, size: 20, color: c.highlightOnMarker),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        row[0],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMediumMedium.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      row[1],
                      style: AppTextStyles.labelSmall.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
                Text(
                  row[2],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionRegular.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
