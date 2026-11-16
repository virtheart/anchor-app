import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';

/// C08 的 `Files & links` 卡片。
class TaskFilesCard extends StatelessWidget {
  const TaskFilesCard({
    super.key,
    required this.strings,
    required this.files,
    required this.onOpen,
    required this.onAdd,
  });

  static const Key addKey = Key('task_files_add');

  final AppStrings strings;
  final List<TaskFileItem> files;
  final void Function(TaskFileItem file) onOpen;

  /// 顶栏回形针：打开「上传文件 / 添加链接」弹层。
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.borderSubtle),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                strings.captureFilesLinks,
                style: AppTextStyles.headingH4.copyWith(color: c.textPrimary),
              ),
              const Spacer(),
              Semantics(
                button: true,
                label: strings.captureAddFileLink,
                child: GestureDetector(
                  key: TaskFilesCard.addKey,
                  onTap: onAdd,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.attach_file_rounded,
                      size: 20,
                      color: c.textTertiary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (files.isEmpty)
            GestureDetector(
              onTap: onAdd,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                height: 52,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.add_rounded, size: 20, color: c.textTertiary),
                    const SizedBox(width: 12),
                    Text(
                      strings.captureAddFileLink,
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final TaskFileItem file in files)
              Semantics(
                button: true,
                label: _name(file),
                child: GestureDetector(
                  onTap: () => onOpen(file),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    height: 64,
                    child: Row(
                      children: <Widget>[
                        _fileIcon(file, c),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _name(file),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyLargeRegular.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _meta(file),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMediumRegular.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 20,
                          color: c.textTertiary,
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

  String _name(TaskFileItem file) =>
      file.name ?? strings.taskDetailText(file.nameKey);

  String _meta(TaskFileItem file) =>
      file.meta ?? strings.taskDetailText(file.metaKey);

  Widget _fileIcon(TaskFileItem file, AppSemanticColors c) {
    if (file.kind == TaskFileKind.link) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.borderSubtle),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.link_rounded, size: 22, color: c.accentSky),
      );
    }
    if (file.kind == TaskFileKind.pdf) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.accentRed,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          'PDF',
          style: AppTextStyles.labelSmallSemiBold.copyWith(
            color: AppSemanticColors.light.textOnContrast,
          ),
        ),
      );
    }
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.borderSubtle),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.description_outlined, size: 22, color: c.accentSky),
    );
  }
}
