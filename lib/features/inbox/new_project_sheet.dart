import 'package:anchor_app/widgets/anchor_sheet.dart';
import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/inbox/inbox_data.dart';

/// D06 New project sheet。
///
/// 设计稿是一个覆盖在 D03 之上的底部弹层（高 640 / 874、顶部圆角 28），
/// 字段顺序：名称 → 颜色 8 选 1 → 图标 7 选 1 → 默认视图 / 共享范围 →
/// Create project。创建后返回 [InboxProject]，调用方直接 push D04。
class NewProjectSheet extends StatefulWidget {
  const NewProjectSheet({super.key, required this.store});

  final InboxStore store;

  /// 弹层高度：设计稿 640/874 ≈ 73%，小屏按 80% 兜底，避免被键盘切断。
  static Future<InboxProject?> show(
    BuildContext context, {
    required InboxStore store,
  }) => AnchorSheet.showAdaptive<InboxProject>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => NewProjectSheet(store: store),
  );

  @override
  State<NewProjectSheet> createState() => _NewProjectSheetState();
}

class _NewProjectSheetState extends State<NewProjectSheet> {
  final TextEditingController _name = TextEditingController();
  final FocusNode _focus = FocusNode();

  InboxProjectColor _color = InboxProjectColor.green;
  InboxProjectIcon _icon = InboxProjectIcon.home;
  // 与新建后的默认视图保持一致（设计稿 D04 的首屏是 List）。
  InboxProjectView _view = InboxProjectView.list;
  bool _shared = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // 设计稿是「已输入」状态：进入即聚焦，直接可以打字。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final String name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    final AppStrings s = AppStrings.of(context);
    setState(() => _saving = true);
    try {
      final InboxProject project = await widget.store.createProject(
        name: name,
        color: _color,
        icon: _icon,
        view: _view,
        shareWith: _shared ? 'team' : null,
      );
      if (mounted) Navigator.of(context).pop(project);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.networkErrorTitle),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double height = MediaQuery.sizeOf(context).height;
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Container(
        height: height * 0.73,
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: <Widget>[
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: Row(
                children: <Widget>[
                  const SizedBox(width: 20),
                  Semantics(
                    button: true,
                    label: s.newProjectCancel,
                    child: GestureDetector(
                      key: const Key('new_project_cancel'),
                      onTap: () => Navigator.of(context).pop(),
                      behavior: HitTestBehavior.opaque,
                      child: Text(
                        s.newProjectCancel,
                        style: AppTextStyles.bodyLargeRegular.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        s.newProjectTitle,
                        style: AppTextStyles.headingH5.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 72),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                children: <Widget>[
                  _NameField(
                    controller: _name,
                    focusNode: _focus,
                    icon: _icon,
                    hint: s.newProjectNameHint,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    s.newProjectColor,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ColorRow(
                    value: _color,
                    onChanged: (InboxProjectColor v) =>
                        setState(() => _color = v),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    s.newProjectIcon,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _IconRow(
                    value: _icon,
                    onChanged: (InboxProjectIcon v) =>
                        setState(() => _icon = v),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: c.borderSubtle),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Column(
                      children: <Widget>[
                        _SettingRow(
                          icon: Icons.grid_view,
                          label: s.newProjectDefaultView,
                          value: switch (_view) {
                            InboxProjectView.list => s.projectViewList,
                            InboxProjectView.board => s.projectViewBoard,
                            InboxProjectView.timeline => s.projectViewTimeline,
                          },
                          onTap: () async {
                            final InboxProjectView? next =
                                await _ViewPickerSheet.show(
                                  context,
                                  current: _view,
                                );
                            if (next != null) setState(() => _view = next);
                          },
                        ),
                        // 接入真实项目后，成员通过项目页邀请；创建时不再伪造
                        // 一个只改本地状态、不会被服务端采纳的共享开关。
                        if (!widget.store.attached) ...[
                          Divider(height: 1, color: c.borderSubtle),
                          _SettingRow(
                            icon: Icons.people_outline,
                            label: s.newProjectShareWith,
                            value: _shared
                                ? s.notificationsAssigned
                                : s.newProjectJustMe,
                            onTap: () => setState(() => _shared = !_shared),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.viewPaddingOf(context).bottom + 16,
              ),
              child: Semantics(
                button: true,
                label: s.newProjectCreate,
                child: GestureDetector(
                  key: const Key('new_project_create'),
                  onTap: _saving ? null : _create,
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _saving ? c.bgSubtle : c.bgPrimary,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      s.newProjectCreate,
                      style: AppTextStyles.headingH5.copyWith(
                        color: _saving ? c.textTertiary : c.textOnPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.focusNode,
    required this.icon,
    required this.hint,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final InboxProjectIcon icon;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: focusNode.hasFocus ? c.borderFocus : c.borderSubtle,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: c.borderDefault),
            ),
            alignment: Alignment.center,
            child: Icon(icon.data, size: 18, color: c.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              key: const Key('new_project_name'),
              controller: controller,
              focusNode: focusNode,
              cursorColor: c.textPrimary,
              style: AppTextStyles.bodyLargeMedium.copyWith(
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: AppTextStyles.bodyLargeRegular.copyWith(
                  color: c.textTertiary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.value, required this.onChanged});

  final InboxProjectColor value;
  final ValueChanged<InboxProjectColor> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 38,
      child: Row(
        // 8 个 38 的圆用 spaceBetween 均分：写死 8 的右间距会超宽 6px。
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          for (final InboxProjectColor color in InboxProjectColor.values)
            Semantics(
              button: true,
              selected: color == value,
              label: color.name,
              child: GestureDetector(
                key: Key('new_project_color_${color.name}'),
                onTap: () => onChanged(color),
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: color == value
                        ? Border.all(color: c.textPrimary)
                        : null,
                  ),
                  child: Container(
                    width: color == value ? 30 : 32,
                    height: color == value ? 30 : 32,
                    decoration: BoxDecoration(
                      color: color.colorOf(c),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IconRow extends StatelessWidget {
  const _IconRow({required this.value, required this.onChanged});

  final InboxProjectIcon value;
  final ValueChanged<InboxProjectIcon> onChanged;

  /// 设计稿只画了 7 个可选图标（不含 #）。
  static const List<InboxProjectIcon> options = <InboxProjectIcon>[
    InboxProjectIcon.home,
    InboxProjectIcon.briefcase,
    InboxProjectIcon.rocket,
    InboxProjectIcon.heart,
    InboxProjectIcon.book,
    InboxProjectIcon.plane,
    InboxProjectIcon.gift,
  ];

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return SizedBox(
      height: 44,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          for (final InboxProjectIcon icon in options)
            Semantics(
              button: true,
              selected: icon == value,
              label: icon.name,
              child: GestureDetector(
                key: Key('new_project_icon_${icon.name}'),
                onTap: () => onChanged(icon),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: icon == value ? c.bgSurface : c.bgSubtle,
                    borderRadius: BorderRadius.circular(13),
                    border: icon == value
                        ? Border.all(color: c.borderDefault)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon.data,
                    size: 20,
                    color: icon == value ? c.textPrimary : c.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Semantics(
      button: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: c.textPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMediumMedium.copyWith(
                    color: c.textPrimary,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.chevron_right, size: 20, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// 默认视图选择（与 L 分区的选项抽屉同规格，但只有三项）。
class _ViewPickerSheet extends StatelessWidget {
  const _ViewPickerSheet({required this.current});

  final InboxProjectView current;

  static Future<InboxProjectView?> show(
    BuildContext context, {
    required InboxProjectView current,
  }) => AnchorSheet.showAdaptive<InboxProjectView>(
    context: context,
    backgroundColor: AppSemanticColors.of(context).bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
    ),
    builder: (BuildContext ctx) => _ViewPickerSheet(current: current),
  );

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<(InboxProjectView, String)> items = <(InboxProjectView, String)>[
      (InboxProjectView.list, s.projectViewList),
      (InboxProjectView.board, s.projectViewBoard),
      (InboxProjectView.timeline, s.projectViewTimeline),
    ];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (InboxProjectView view, String label) in items)
              Semantics(
                button: true,
                selected: view == current,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(view),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.borderSubtle)),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            label,
                            style: AppTextStyles.bodyLargeRegular.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        if (view == current)
                          Icon(Icons.check, size: 20, color: c.textPrimary),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
