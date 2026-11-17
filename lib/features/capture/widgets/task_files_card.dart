import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/collaboration_api.dart';

/// C08 的 `Files & links` 卡片：展示服务端附件。
class TaskFilesCard extends StatelessWidget {
  const TaskFilesCard({
    super.key,
    required this.strings,
    required this.files,
    required this.onOpen,
    required this.onAdd,
    required this.onDelete,
    required this.onRetry,
    this.loading = false,
    this.uploading = false,
    this.failed = false,
  });

  static const Key addKey = Key('task_files_add');
  static const Key retryKey = Key('task_files_retry');

  final AppStrings strings;
  final List<TaskAttachmentData> files;
  final void Function(TaskAttachmentData file) onOpen;
  final VoidCallback onAdd;
  final void Function(TaskAttachmentData file) onDelete;
  final VoidCallback onRetry;
  final bool loading;
  final bool uploading;
  final bool failed;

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
              if (uploading)
                const Padding(
                  padding: EdgeInsets.all(6),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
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
          if (loading)
            const SizedBox(
              height: 52,
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (failed)
            SizedBox(
              height: 52,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      strings.captureActivityLoadFailed,
                      style: AppTextStyles.bodyMediumRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  TextButton(
                    key: TaskFilesCard.retryKey,
                    onPressed: onRetry,
                    child: Text(strings.taskDetailText('retry')),
                  ),
                ],
              ),
            )
          else if (files.isEmpty && !uploading)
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
            for (final TaskAttachmentData file in files)
              Semantics(
                button: true,
                label: file.name,
                child: GestureDetector(
                  onTap: () => onOpen(file),
                  onLongPress: () => onDelete(file),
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
                                file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyLargeRegular.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                strings.captureAttachmentMeta(
                                  file.sizeBytes,
                                  file.uploader?.displayName,
                                ),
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
                          Icons.file_download_outlined,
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

  Widget _fileIcon(TaskAttachmentData file, AppSemanticColors c) {
    final String type = file.contentType.toLowerCase();
    if (type.startsWith('image/')) {
      return _badge(c, Icons.image_outlined);
    }
    if (type == 'application/pdf') {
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
    return _badge(c, Icons.description_outlined);
  }

  Widget _badge(AppSemanticColors c, IconData icon) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: c.bgSubtle,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: c.borderSubtle),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: 22, color: c.accentSky),
  );
}
