import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/file_pick_service.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C08 `Files & links` 顶栏回形针：上传本地文件到服务端。
///
/// 链接附件尚未在服务端建模，所以这里只保留真实可用的上传入口。
class AddFileSheet extends StatelessWidget {
  const AddFileSheet({super.key, required this.strings});

  static const Key uploadKey = Key('add_file_upload');

  final AppStrings strings;

  static Future<PickedLocalFile?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => AnchorSheet.show<PickedLocalFile>(
    context,
    height: 240,
    child: AddFileSheet(strings: strings),
  );

  Future<void> _upload(BuildContext context) async {
    final PickedLocalFile? picked = await FilePickService.pick();
    if (!context.mounted) return;
    if (picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.captureFilePickerUnavailable),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop(picked);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            s.captureAddFileLink,
            style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            key: uploadKey,
            onTap: () => _upload(context),
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: c.borderSubtle),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.upload_file_rounded,
                    size: 22,
                    color: c.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.captureUploadFile,
                      style: AppTextStyles.bodyLargeMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    s.captureFileSizeHint,
                    style: AppTextStyles.bodySmallRegular.copyWith(
                      color: c.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
