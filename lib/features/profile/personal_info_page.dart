import 'package:anchor_app/widgets/anchor_sheet.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/widgets/avatar_crop_page.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/user_avatar.dart';

/// 个人信息：当前账号资料，头像可裁剪更换，昵称可直接修改。
class PersonalInfoPage extends StatefulWidget {
  const PersonalInfoPage({super.key});

  static const Key avatarKey = Key('personal_info_avatar');
  static const Key galleryKey = Key('avatar_from_gallery');
  static const Key cameraKey = Key('avatar_from_camera');
  static const Key nameKey = Key('personal_info_name');
  static const Key nameFieldKey = Key('personal_info_name_field');
  static const Key nameSaveKey = Key('personal_info_name_save');

  @override
  State<PersonalInfoPage> createState() => _PersonalInfoPageState();
}

class _PersonalInfoPageState extends State<PersonalInfoPage> {
  final ImagePicker _picker = ImagePicker();

  /// 昵称输入框的 controller 由页面持有，抽屉关闭动画期间还要被重建。
  final TextEditingController _nameController = TextEditingController();
  bool _uploading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _chooseSource() async {
    if (_uploading) return;
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final ImageSource? source = await AnchorSheet.showAdaptive<ImageSource>(
      context: context,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.avatarChangeTitle,
                    style: AppTextStyles.headingH5.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ),
              ListTile(
                key: PersonalInfoPage.galleryKey,
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: c.textPrimary,
                ),
                title: Text(s.avatarFromGallery),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              ListTile(
                key: PersonalInfoPage.cameraKey,
                leading: Icon(
                  Icons.photo_camera_outlined,
                  color: c.textPrimary,
                ),
                title: Text(s.avatarFromCamera),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    await _pickAndUpload(source);
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final AuthRepository auth = AuthScope.of(context);
    final AppStrings s = AppStrings.of(context);
    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
    } catch (_) {
      if (mounted) _toast(s.avatarUploadFailed);
      return;
    }
    if (picked == null || !mounted) return;

    Uint8List bytes = await picked.readAsBytes();
    if (!mounted) return;

    // 先让用户框选构图，取消就整单放弃，不传原图上去。
    final Uint8List? cropped = await AvatarCropPage.show(context, bytes);
    if (cropped == null || !mounted) return;
    bytes = cropped;

    setState(() => _uploading = true);
    try {
      final bool pending = await auth.updateAvatar(
        bytes: bytes,
        filename: 'avatar.png',
      );
      if (mounted) _toast(pending ? s.avatarPending : s.avatarUploaded);
    } on ApiException catch (error) {
      if (mounted) _toast(error.detail ?? s.avatarUploadFailed);
    } catch (_) {
      if (mounted) _toast(s.avatarUploadFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _editName() async {
    final AuthRepository auth = AuthScope.of(context);
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final TextEditingController controller = _nameController
      ..text = auth.displayName
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: auth.displayName.length,
      );
    // 请求在抽屉里发：失败时错误就显示在输入框下方，抽屉不会被关掉。
    await AnchorSheet.showAdaptive<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (BuildContext sheetContext) {
        String? error;
        bool saving = false;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            Future<void> submit() async {
              final String value = controller.text.trim();
              if (value.isEmpty) {
                setSheetState(() => error = s.profileNameEmpty);
                return;
              }
              if (value.runes.length > 24) {
                setSheetState(() => error = s.profileNameTooLong);
                return;
              }
              if (value == auth.displayName) {
                Navigator.of(sheetContext).pop();
                return;
              }
              setSheetState(() {
                saving = true;
                error = null;
              });
              try {
                final bool pending = await auth.updateDisplayName(value);
                if (sheetContext.mounted) {
                  Navigator.of(sheetContext).pop();
                  _toast(
                    pending ? s.profileNamePending : s.profileNameSaved,
                  );
                }
              } on ApiException catch (apiError) {
                if (!sheetContext.mounted) return;
                setSheetState(() {
                  saving = false;
                  error = apiError.detail ?? s.networkErrorTitle;
                });
              } catch (_) {
                if (!sheetContext.mounted) return;
                setSheetState(() {
                  saving = false;
                  error = s.networkErrorTitle;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    s.profileNameEditTitle,
                    style: AppTextStyles.headingH5.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: PersonalInfoPage.nameFieldKey,
                    controller: controller,
                    autofocus: true,
                    maxLength: 24,
                    enabled: !saving,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => submit(),
                    style: AppTextStyles.bodyLargeRegular.copyWith(
                      color: c.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: s.profileNameHint,
                      errorText: error,
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.of(sheetContext).pop(),
                          child: Text(s.cancelLabel),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          key: PersonalInfoPage.nameSaveKey,
                          onPressed: saving ? null : submit,
                          child: saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(s.saveLabel),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final AuthRepository auth = AuthScope.of(context);
    final AppUser? user = auth.user;
    final DateTime? createdAt = user?.createdAt;
    final ModerationQuota? avatarQuota = auth.quotaFor('avatar');
    final PendingReview? avatarReview = auth.pendingFor('avatar');
    final PendingReview? nameReview = auth.pendingFor('display_name');
    final bool avatarManual = avatarReview?.stage == 'manual';
    final bool nameManual = nameReview?.stage == 'manual';

    return SettingsPageScaffold(
      title: s.personalInfo,
      children: <Widget>[
        Column(
          children: <Widget>[
            Stack(
              alignment: Alignment.center,
              children: <Widget>[
                UserAvatar(
                  key: PersonalInfoPage.avatarKey,
                  size: 72,
                  avatarUrl: user?.avatarUrl,
                  showEditBadge: true,
                  pending: avatarReview != null,
                  semanticLabel: s.avatarChangeTitle,
                  onTap: _uploading ? null : _chooseSource,
                ),
                if (_uploading)
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              auth.displayName,
              style: AppTextStyles.headingH5.copyWith(color: c.textPrimary),
            ),
            if (avatarReview != null || nameReview != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                avatarReview != null
                    ? (avatarManual ? s.reviewInManual : s.avatarUnderReview)
                    : (nameManual ? s.reviewInManual : s.nameUnderReview),
                textAlign: TextAlign.center,
                style: AppTextStyles.captionRegular.copyWith(
                  color: c.accentOrange,
                ),
              ),
            ],
            if (avatarQuota != null && !avatarQuota.unlimited) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                (avatarQuota.remaining ?? 0) > 0
                    ? s.avatarQuotaLeft(avatarQuota.remaining ?? 0)
                    : s.avatarQuotaExhausted,
                style: AppTextStyles.captionRegular.copyWith(color: c.textSecondary),
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              key: PersonalInfoPage.nameKey,
              icon: Icons.badge_outlined,
              title: s.personalName,
              value: auth.isPending('display_name')
                  ? '${s.moderationPending} · ${auth.displayName}'
                  : auth.displayName,
              showChevron: true,
              onTap: _editName,
            ),
            SettingsRow(
              icon: Icons.alternate_email,
              title: s.personalEmail,
              value: auth.email ?? s.accountNotBound,
            ),
            SettingsRow(
              icon: Icons.phone_iphone,
              title: s.securityPhone,
              value: auth.phone == null
                  ? s.accountNotBound
                  : s.maskPhone(auth.phone!),
            ),
            SettingsRow(
              icon: Icons.event_outlined,
              title: s.personalSignUp,
              value: createdAt == null
                  ? s.accountNotBound
                  : s.signedUpDate(createdAt),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            s.personalInfoNote,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
