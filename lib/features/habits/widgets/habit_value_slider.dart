import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_theme.dart';

/// 数值滑块：G02 的「每日目标」与 G04 打卡弹层共用。
///
/// 为什么要有它：像「走 8000 步」「读 100 页」这种量级，靠加减号一次 500 步
/// 要点十几次才到目标，体验很差；滑块可以一拖到位。
///
/// 滑块是**连续**的，不做阶梯吸附 —— 目标可能是 9878 这种数，每 500 一档的
/// 滑块永远拖不到。拖动只负责粗调（回传取整的整数），要精确到个位就点中间
/// 那个数字直接输入（见 `EditableValueField`），加减号留作步进微调。
class HabitValueSlider extends StatelessWidget {
  const HabitValueSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    final double safeMax = max <= min ? min + 1.0 : max.toDouble();

    return SizedBox(
      height: 48,
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: 4,
          activeTrackColor: c.bgPrimary,
          inactiveTrackColor: c.borderDefault,
          thumbColor: c.bgPrimary,
          overlayShape: SliderComponentShape.noOverlay,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
          trackShape: const RoundedRectSliderTrackShape(),
          showValueIndicator: ShowValueIndicator.never,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: Slider(
          value: value.clamp(min, max).toDouble(),
          min: min.toDouble(),
          max: safeMax,
          onChanged: (double v) => onChanged(v.round().clamp(min, max)),
          semanticFormatterCallback: (double v) => '${v.round()}',
        ),
      ),
    );
  }
}

/// 可点击编辑的数值：平时是普通文本，点一下变成数字输入框。
///
/// 滑块拖到大概位置，剩下几位靠这里填 —— 比如直接敲 9878。
/// 失焦或按回车提交，值会被夹在 [min] 与 [max] 之间；输入非法时保留原值。
class EditableValueField extends StatefulWidget {
  const EditableValueField({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.style,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final TextStyle style;
  final ValueChanged<int> onChanged;

  @override
  State<EditableValueField> createState() => _EditableValueFieldState();
}

class _EditableValueFieldState extends State<EditableValueField> {
  final TextEditingController _controller = TextEditingController();
  bool _editing = false;

  /// 输入框固定 key：同一屏最多一个数字在编辑（测试靠它定位）。
  static const Key inputKey = Key('value_input');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start() {
    _controller.text = '${widget.value}';
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    setState(() => _editing = true);
  }

  void _commit() {
    if (!_editing) return;
    final int parsed = int.tryParse(_controller.text.trim()) ?? widget.value;
    setState(() => _editing = false);
    widget.onChanged(parsed.clamp(widget.min, widget.max));
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      // 输入框宽度按位数自适应：固定 132 会把右边的「/ 目标」顶到按钮上。
      final int digits = _controller.text.isEmpty ? 1 : _controller.text.length;
      final double fontSize = widget.style.fontSize ?? 16;
      final double width = (digits * fontSize * 0.62 + 26).clamp(52.0, 132.0);
      return SizedBox(
        width: width,
        child: TextField(
          key: inputKey,
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: widget.style,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _commit(),
          onTapOutside: (_) => _commit(),
        ),
      );
    }
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: _start,
        behavior: HitTestBehavior.opaque,
        // 数字本身很窄（“0”只有二十几像素），给一个最小宽高，点起来才不费劲；
        // 但别给太大，否则数字和右边的「/ 目标」之间会空出一块。
        child: Container(
          constraints: const BoxConstraints(minWidth: 40, maxWidth: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${widget.value}', style: widget.style),
          ),
        ),
      ),
    );
  }
}
