import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';

/// 引导第一步：昵称、年龄、性别。
class IdentityTab extends StatelessWidget {
  const IdentityTab({
    super.key,
    required this.strings,
    required this.nickname,
    required this.age,
    required this.gender,
    required this.nicknameError,
    required this.ageError,
    required this.genderError,
    required this.onGender,
    required this.onEdited,
  });

  static const Key nicknameInputKey = Key('setup_nickname_input');
  static const Key ageInputKey = Key('setup_age_input');

  final AppStrings strings;
  final TextEditingController nickname;
  final TextEditingController age;
  final String? gender;
  final String? nicknameError;
  final String? ageError;
  final String? genderError;
  final ValueChanged<String> onGender;
  final VoidCallback onEdited;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 24),
          _label(strings.nicknameLabel, c),
          const SizedBox(height: 8),
          _field(
            key: nicknameInputKey,
            colors: c,
            hasError: nicknameError != null,
            child: TextField(
              controller: nickname,
              textInputAction: TextInputAction.next,
              onChanged: (_) => onEdited(),
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(24),
              ],
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
              decoration: _decoration(strings.nicknameHint, c),
            ),
          ),
          if (nicknameError != null) _error(nicknameError!, c),
          const SizedBox(height: 16),
          _label(strings.ageLabel, c),
          const SizedBox(height: 8),
          _field(
            key: ageInputKey,
            colors: c,
            hasError: ageError != null,
            child: TextField(
              controller: age,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onChanged: (_) => onEdited(),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              style: AppTextStyles.bodyLargeRegular.copyWith(
                color: c.textPrimary,
              ),
              decoration: _decoration(strings.ageHint, c),
            ),
          ),
          if (ageError != null) _error(ageError!, c),
          const SizedBox(height: 16),
          _label(strings.genderLabel, c),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (int i = 0; i < strings.genderOptions.length; i++)
                _GenderChoice(
                  choiceKey: Key('setup_gender_$i'),
                  label: strings.genderOptions[i],
                  selected: gender == strings.genderCodes[i],
                  onTap: () => onGender(strings.genderCodes[i]),
                ),
            ],
          ),
          if (genderError != null) _error(genderError!, c),
        ],
      ),
    );
  }

  Widget _label(String text, AppSemanticColors c) => Text(
    text,
    style: AppTextStyles.bodyMediumMedium.copyWith(color: c.textPrimary),
  );

  Widget _error(String text, AppSemanticColors c) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      style: AppTextStyles.bodySmallRegular.copyWith(color: c.textDanger),
    ),
  );

  Widget _field({
    required Key key,
    required AppSemanticColors colors,
    required bool hasError,
    required Widget child,
  }) {
    return SizedBox(
      key: key,
      height: AppOnboardingMetrics.inputHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppOnboardingMetrics.inputRadius),
          border: Border.all(
            color: hasError ? colors.borderDanger : colors.borderStrong,
            width: 1.5,
          ),
        ),
        // Row 让 TextField 按内容高度垂直居中；直接铺满 56 高的盒子时
        // isDense 会把文字顶到上边缘。
        child: Row(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint, AppSemanticColors c) =>
      InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
          color: c.textDisabled,
        ),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      );
}

class _GenderChoice extends StatelessWidget {
  const _GenderChoice({
    required this.choiceKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key choiceKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Material(
      color: selected ? c.bgPrimary : c.bgSurface,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        key: choiceKey,
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: selected ? c.bgPrimary : c.borderDefault),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelSmallSemiBold.copyWith(
              color: selected ? c.textOnPrimary : c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
