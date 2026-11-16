import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/app_settings.dart';
import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/profile/widgets/settings_kit.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// 密保手机：查看当前绑定号（只显示前 3 后 4），换号走底部抽屉。
///
/// 没有短信服务，本地保存即可；校验规则按国内 11 位手机号收口。
class SecurityPhonePage extends StatelessWidget {
  const SecurityPhonePage({super.key});

  static const Key currentRowKey = Key('security_phone_current_row');
  static const Key changeRowKey = Key('security_phone_change_row');

  Future<void> _change(BuildContext context) async {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final String? phone = await SecurityPhoneSheet.show(
      context,
      initial: settings.securityPhone,
    );
    if (phone == null || !context.mounted) return;
    settings.setSecurityPhone(phone);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.securityPhoneSaved),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSettings settings = AppSettingsScope.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    // SettingsPageScaffold 本身不带 Scaffold，SnackBar 需要一个宿主才能渲染。
    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SettingsPageScaffold(
        title: s.securityPhone,
        children: <Widget>[
          SettingsSection(
            label: '',
            showLabel: false,
            rows: <Widget>[
              SettingsRow(
                key: currentRowKey,
                icon: Icons.phone_iphone,
                title: s.securityPhoneCurrent,
                value: s.maskPhone(settings.securityPhone),
              ),
              SettingsRow(
                key: changeRowKey,
                icon: Icons.sync_alt,
                title: s.securityPhoneChange,
                showChevron: true,
                onTap: () => _change(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              s.securityPhoneNote,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SecurityPhoneSheet extends StatefulWidget {
  const SecurityPhoneSheet({super.key, required this.initial});

  static const Key inputKey = Key('security_phone_input');
  static const Key errorKey = Key('security_phone_error');
  static const Key saveKey = Key('security_phone_save');

  final String initial;

  static Future<String?> show(
    BuildContext context, {
    required String initial,
  }) => AnchorSheet.show<String>(
    context,
    height: 372,
    child: SecurityPhoneSheet(initial: initial),
  );

  @override
  State<SecurityPhoneSheet> createState() => _SecurityPhoneSheetState();
}

class _SecurityPhoneSheetState extends State<SecurityPhoneSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final AppStrings s = AppStrings.of(context);
    final String digits = _controller.text.replaceAll(RegExp(r'\D'), '');
    if (!RegExp(r'^1\d{10}$').hasMatch(digits)) {
      setState(() => _error = s.securityPhoneInvalid);
      return;
    }
    Navigator.of(context).pop(digits);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: <Widget>[
        Text(
          s.securityPhoneSheetTitle,
          style: AppTextStyles.headingH1.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          s.securityPhoneNote,
          style: AppTextStyles.bodyLargeRegular.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: AppOnboardingMetrics.inputHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(
                AppOnboardingMetrics.inputRadius,
              ),
              border: Border.all(
                color: _error == null ? c.borderStrong : c.borderDanger,
                width: 1.5,
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      key: SecurityPhoneSheet.inputKey,
                      controller: _controller,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _save(),
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      style: AppTextStyles.bodyLargeRegular.copyWith(
                        color: c.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: s.securityPhoneHint,
                        hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                          color: c.textDisabled,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              key: SecurityPhoneSheet.errorKey,
              style: AppTextStyles.bodySmallRegular.copyWith(
                color: c.textDanger,
              ),
            ),
          ),
        const SizedBox(height: 20),
        AnchorActionButton(
          key: SecurityPhoneSheet.saveKey,
          label: s.securityPhoneChange,
          onTap: _save,
        ),
      ],
    );
  }
}
