import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/core/auth_api.dart';
import 'package:anchor_app/core/auth_repository.dart';
import 'package:anchor_app/core/auth_scope.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/user_avatar.dart';

/// 个人信息：当前账号资料，头像可点击更换。
class PersonalInfoPage extends StatefulWidget {
  const PersonalInfoPage({super.key});

  static const Key avatarKey = Key('personal_info_avatar');
  static const Key galleryKey = Key('avatar_from_gallery');
  static const Key cameraKey = Key('avatar_from_camera');

  @override
  State<PersonalInfoPage> createState() => _PersonalInfoPageState();
}

class _PersonalInfoPageState extends State<PersonalInfoPage> {
  final ImagePicker _picker = ImagePicker();
  bool _uploading = false;

  Future<void> _chooseSource() async {
    if (_uploading) return;
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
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
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      if (mounted) _toast(s.avatarUploadFailed);
      return;
    }
    if (picked == null || !mounted) return;

    final Uint8List bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _uploading = true);
    try {
      await auth.updateAvatar(bytes: bytes, filename: picked.name);
      if (mounted) _toast(s.avatarUploaded);
    } on ApiException catch (error) {
      if (mounted) _toast(error.detail ?? s.avatarUploadFailed);
    } catch (_) {
      if (mounted) _toast(s.avatarUploadFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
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

    return SettingsPageScaffold(
      title: s.personalInfo,
      children: <Widget>[
        SizedBox(
          height: 124,
          child: Column(
            children: <Widget>[
              Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  UserAvatar(
                    key: PersonalInfoPage.avatarKey,
                    size: 72,
                    avatarUrl: user?.avatarUrl,
                    showEditBadge: true,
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
            ],
          ),
        ),
        SettingsSection(
          label: '',
          showLabel: false,
          rows: <Widget>[
            SettingsRow(
              icon: Icons.badge_outlined,
              title: s.personalName,
              value: auth.displayName,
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
