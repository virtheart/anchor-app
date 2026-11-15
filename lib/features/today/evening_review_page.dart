import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/widgets/review_stat_card.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// B08 Evening review（node 2010:1059 / 2044:6517）的 3 步流程。
///
/// 设计稿只画了 3 段进度条里的第 1 步「How did today feel?」：
/// 情绪四选（默认 Good）、Wins、Carry to tomorrow 两条开关、Back / Next。
/// 第 2 / 3 步在设计稿中缺页，这里按同一套颜色 / 圆角 / 字号 / 组件补全
/// （明天先做什么 → 收尾），文案全部集中在 AppStrings，产品可随时替换。
class EveningReviewPage extends StatefulWidget {
  const EveningReviewPage({
    super.key,
    this.initialStep = 0,
    this.onClose,
    this.onFinish,
  });

  static const Key closeKey = Key('evening_close');
  static const Key backKey = Key('evening_back');
  static const Key nextKey = Key('evening_next');

  /// 预览 / 深链用：0 = 今天感受，1 = 明天，2 = 收尾。
  final int initialStep;
  final VoidCallback? onClose;
  final VoidCallback? onFinish;

  @override
  State<EveningReviewPage> createState() => _EveningReviewPageState();
}

class _EveningReviewPageState extends State<EveningReviewPage> {
  static const int _stepCount = 3;
  static const List<IconData> _moodIcons = <IconData>[
    Icons.sentiment_dissatisfied_outlined,
    Icons.sentiment_neutral_outlined,
    Icons.sentiment_satisfied,
    Icons.bolt_outlined,
  ];
  static const List<String> _winKeys = <String>[
    'draft_q4',
    'review_homepage',
    'book_dentist',
  ];
  static const List<String> _carryKeys = <String>[
    'send_invoice',
    'pay_electricity',
  ];

  late int _step = widget.initialStep.clamp(0, _stepCount - 1);
  int _mood = 2; // 设计稿默认选中 Good
  final List<bool> _carry = <bool>[true, false];
  final List<bool> _picks = <bool>[true, true, false];
  bool _carryEnabled = true;

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      _close();
    }
  }

  void _next() {
    if (_step < _stepCount - 1) {
      setState(() => _step++);
    } else if (widget.onFinish != null) {
      widget.onFinish!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppStrings.of(context);
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double systemTop = MediaQuery.viewPaddingOf(context).top;
    final double top = systemTop > 0 ? systemTop + 8 : 62;
    final double systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final double bottom = systemBottom > 0
        ? systemBottom + 8
        : AppSplashMetrics.homeIndicatorHeight;

    final String nextLabel = switch (_step) {
      0 => s.nextTomorrowLabel,
      1 => s.nextWrapUpLabel,
      _ => s.closeDayLabel,
    };

    return Material(
      color: c.bgCanvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          top,
          AppSpacing.screenMargin,
          bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _TopBar(strings: s, colors: c, onClose: _close),
            const SizedBox(height: 12),
            FlowStepBar(total: _stepCount, current: _step),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: switch (_step) {
                  0 => _FeelStep(
                      strings: s,
                      colors: c,
                      mood: _mood,
                      carry: _carry,
                      onMood: (int i) => setState(() => _mood = i),
                      onCarry: (int i, bool v) =>
                          setState(() => _carry[i] = v),
                    ),
                  1 => _TomorrowStep(
                      strings: s,
                      colors: c,
                      picks: _picks,
                      carryEnabled: _carryEnabled,
                      onPick: (int i, bool v) => setState(() => _picks[i] = v),
                      onCarryEnabled: (bool v) =>
                          setState(() => _carryEnabled = v),
                    ),
                  _ => _WrapStep(strings: s, colors: c),
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                SizedBox(
                  width: 85,
                  child: AnchorActionButton(
                    key: EveningReviewPage.backKey,
                    label: s.backLabel,
                    outlined: true,
                    onTap: _back,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AnchorActionButton(
                    key: EveningReviewPage.nextKey,
                    label: nextLabel,
                    icon: _step == _stepCount - 1
                        ? Icons.check
                        : Icons.arrow_forward,
                    onTap: _next,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 顶栏：左关闭、居中标题、右时间（设计稿 6:40 PM）。
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.strings,
    required this.colors,
    required this.onClose,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: strings.closeLabel,
                child: GestureDetector(
                  key: EveningReviewPage.closeKey,
                  onTap: onClose,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.bgSurface,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.close, size: 20, color: colors.textPrimary),
                  ),
                ),
              ),
            ),
            Text(
              strings.eveningReviewTitle,
              style: AppTextStyles.bodyLargeMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                strings.eveningTime,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
}

/// Step 1：严格照设计稿（Mood / Wins / Carry to tomorrow）。
class _FeelStep extends StatelessWidget {
  const _FeelStep({
    required this.strings,
    required this.colors,
    required this.mood,
    required this.carry,
    required this.onMood,
    required this.onCarry,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final int mood;
  final List<bool> carry;
  final ValueChanged<int> onMood;
  final void Function(int, bool) onCarry;

  @override
  Widget build(BuildContext context) => Column(
        key: const Key('evening_step_0'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.feelTitle,
            style: AppTextStyles.headingH3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 76,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < 4; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _MoodTile(
                      colors: colors,
                      icon: _EveningReviewPageState._moodIcons[i],
                      label: strings.feelOptions[i],
                      selected: mood == i,
                      onTap: () => onMood(i),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _WhiteCard(
            colors: colors,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        strings.winsLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingH5.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      strings.doneCount(7),
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final String key
                    in _EveningReviewPageState._winKeys) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: <Widget>[
                        _SmallCheck(colors: colors),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            strings.taskTitle(key),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmallRegular.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _WhiteCard(
            colors: colors,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        strings.carryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingH5.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      strings.leftCount(2),
                      style: AppTextStyles.bodySmallRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (int i = 0; i < 2; i++) ...<Widget>[
                  if (i > 0)
                    Container(height: 1, color: colors.borderSubtle),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                strings.taskTitle(
                                  _EveningReviewPageState._carryKeys[i],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMediumRegular.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                              Text(
                                strings.carryDetails[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMediumRegular.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _AnchorSwitch(
                          colors: colors,
                          value: carry[i],
                          onChanged: (bool v) => onCarry(i, v),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
}

/// Step 2 / 3：设计稿缺页，按同一套 token 补全。
class _TomorrowStep extends StatelessWidget {
  const _TomorrowStep({
    required this.strings,
    required this.colors,
    required this.picks,
    required this.carryEnabled,
    required this.onPick,
    required this.onCarryEnabled,
  });

  final AppStrings strings;
  final AppSemanticColors colors;
  final List<bool> picks;
  final bool carryEnabled;
  final void Function(int, bool) onPick;
  final ValueChanged<bool> onCarryEnabled;

  @override
  Widget build(BuildContext context) => Column(
        key: const Key('evening_step_1'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.tomorrowTitle,
            style: AppTextStyles.headingH3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            strings.tomorrowHint,
            style: AppTextStyles.bodyMediumRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          _WhiteCard(
            colors: colors,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  strings.tomorrowHas(6),
                  style: AppTextStyles.headingH5.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < strings.tomorrowTasks.length; i++) ...<Widget>[
                  if (i > 0)
                    Container(height: 1, color: colors.borderSubtle),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: <Widget>[
                        GestureDetector(
                          onTap: () => onPick(i, !picks[i]),
                          child: _SmallCheck(
                            colors: colors,
                            checked: picks[i],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                strings.tomorrowTasks[i][0],
                                style: AppTextStyles.bodyMediumMedium.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                              Text(
                                strings.tomorrowTasks[i][1],
                                style: AppTextStyles.bodySmallRegular.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _WhiteCard(
            colors: colors,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    strings.carrySwitchLabel,
                    style: AppTextStyles.bodyMediumMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                _AnchorSwitch(
                  colors: colors,
                  value: carryEnabled,
                  onChanged: onCarryEnabled,
                ),
              ],
            ),
          ),
        ],
      );
}

class _WrapStep extends StatelessWidget {
  const _WrapStep({required this.strings, required this.colors});

  final AppStrings strings;
  final AppSemanticColors colors;

  @override
  Widget build(BuildContext context) => Column(
        key: const Key('evening_step_2'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.wrapTitle,
            style: AppTextStyles.headingH3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 20),
          ReviewStatRow(
            values: const <String>['2h 10m', '3/3', '12'],
            labels: <String>[strings.focusLabel, strings.topThreeLabel, strings.streakDays],
          ),
          const SizedBox(height: 16),
          _WhiteCard(
            colors: colors,
            child: Text(
              strings.wrapSubtitle,
              style: AppTextStyles.bodyMediumRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      );
}

/// B08 里的白卡统一规格：圆角 20、内边距 16。
class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.colors, required this.child});

  final AppSemanticColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: child,
      );
}

class _MoodTile extends StatelessWidget {
  const _MoodTile({
    required this.colors,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppSemanticColors colors;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = selected ? colors.bgPrimary : colors.bgSurface;
    final Color foreground =
        selected ? colors.textOnPrimary : colors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 24, color: foreground),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppTextStyles.bodySmallRegular.copyWith(
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallCheck extends StatelessWidget {
  const _SmallCheck({required this.colors, this.checked = true});

  final AppSemanticColors colors;
  final bool checked;

  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: checked ? colors.bgPrimary : null,
          shape: BoxShape.circle,
          border: Border.all(
            color: checked ? colors.bgPrimary : colors.borderStrong,
          ),
        ),
        alignment: Alignment.center,
        child: checked
            ? Icon(Icons.check, size: 12, color: colors.textOnPrimary)
            : null,
      );
}

/// 设计稿的开关：52×32 胶囊，选中深色轨道 + 反色圆点，未选中灰轨道 + 白点。
class _AnchorSwitch extends StatelessWidget {
  const _AnchorSwitch({
    required this.colors,
    required this.value,
    required this.onChanged,
  });

  final AppSemanticColors colors;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        child: GestureDetector(
          onTap: () => onChanged(!value),
          child: Container(
            width: 52,
            height: 32,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? colors.bgPrimary : colors.bgMuted,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            alignment:
                value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: value
                    ? colors.textOnPrimary
                    : AppSemanticColors.light.bgSurface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      );
}
