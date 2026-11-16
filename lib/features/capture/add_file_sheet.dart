import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/capture/file_pick_service.dart';
import 'package:anchor_app/features/capture/task_detail_data.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// C08 `Files & links` 顶栏回形针：上传本地文件或粘贴链接。
class AddFileSheet extends StatefulWidget {
  const AddFileSheet({super.key, required this.strings});

  static const Key uploadKey = Key('add_file_upload');
  static const Key linkKey = Key('add_file_link');
  static const Key urlFieldKey = Key('add_file_url');
  static const Key submitLinkKey = Key('add_file_submit_link');

  final AppStrings strings;

  static Future<TaskFileItem?> show(
    BuildContext context, {
    required AppStrings strings,
  }) => AnchorSheet.show<TaskFileItem>(
    context,
    height: 400,
    child: AddFileSheet(strings: strings),
  );

  @override
  State<AddFileSheet> createState() => _AddFileSheetState();
}

class _AddFileSheetState extends State<AddFileSheet> {
  final TextEditingController _link = TextEditingController();
  bool _linkOpen = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    final PickedLocalFile? picked = await FilePickService.pick();
    if (!mounted) return;
    if (picked == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.strings.captureFilePickerUnavailable),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).pop(
      TaskFileItem(
        name: picked.name,
        meta: widget.strings.captureFileMeta(picked.size),
        kind: picked.name.toLowerCase().endsWith('.pdf')
            ? TaskFileKind.pdf
            : TaskFileKind.docs,
      ),
    );
  }

  void _submitLink() {
    final String raw = _link.text.trim();
    final Uri? uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty) return;
    Navigator.of(context).pop(
      TaskFileItem(
        name: raw,
        meta: widget.strings.captureLinkMeta,
        kind: TaskFileKind.link,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SingleChildScrollView(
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
          _actionRow(
            key: AddFileSheet.uploadKey,
            icon: Icons.attach_file_rounded,
            label: s.captureUploadFile,
            onTap: _upload,
          ),
          const SizedBox(height: 8),
          _actionRow(
            key: AddFileSheet.linkKey,
            icon: Icons.link_rounded,
            label: s.captureAddLink,
            onTap: () => setState(() => _linkOpen = true),
          ),
          if (_linkOpen) ...<Widget>[
            const SizedBox(height: 12),
            TextField(
              key: AddFileSheet.urlFieldKey,
              controller: _link,
              autofocus: true,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submitLink(),
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: c.bgSubtle,
                hintText: s.captureLinkHint,
                hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textTertiary,
                ),
                prefixIcon: Icon(
                  Icons.link_rounded,
                  size: 20,
                  color: c.textTertiary,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnchorActionButton(
              key: AddFileSheet.submitLinkKey,
              label: s.captureAdd,
              onTap: _submitLink,
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionRow({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: key,
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: c.bgSubtle,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: c.textPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyLargeRegular.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: c.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
