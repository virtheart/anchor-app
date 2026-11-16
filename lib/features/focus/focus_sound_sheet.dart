import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/focus/focus_models.dart';
import 'package:anchor_app/widgets/anchor_sheet.dart';

/// 音效 + 音量的实时回传；父页面持有状态，弹层里改完立即生效。
class FocusSoundSelection {
  const FocusSoundSelection({required this.sound, required this.volume});

  final FocusSound sound;
  final double volume;
}

/// F05 Focus sound：3×2 音效宫格 + 音量滑杆。
class FocusSoundSheet extends StatefulWidget {
  const FocusSoundSheet({
    super.key,
    required this.strings,
    required this.sound,
    required this.volume,
    required this.onChanged,
  });

  static const Key sliderKey = Key('focus_sound_slider');

  final AppStrings strings;
  final FocusSound sound;
  final double volume;
  final ValueChanged<FocusSoundSelection> onChanged;

  static Future<void> show(
    BuildContext context, {
    required AppStrings strings,
    required FocusSound sound,
    required double volume,
    required ValueChanged<FocusSoundSelection> onChanged,
  }) => AnchorSheet.show<void>(
    context,
    height: 470,
    child: FocusSoundSheet(
      strings: strings,
      sound: sound,
      volume: volume,
      onChanged: onChanged,
    ),
  );

  @override
  State<FocusSoundSheet> createState() => _FocusSoundSheetState();
}

class _FocusSoundSheetState extends State<FocusSoundSheet> {
  late FocusSound _sound = widget.sound;
  late double _volume = widget.volume;

  void _select(FocusSound sound) {
    setState(() => _sound = sound);
    widget.onChanged(FocusSoundSelection(sound: sound, volume: _volume));
  }

  void _volumeChanged(double value) {
    setState(() => _volume = value);
    widget.onChanged(FocusSoundSelection(sound: _sound, volume: _volume));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = widget.strings;
    final AppSemanticColors c = AppSemanticColors.of(context);
    final List<FocusSound> sounds = FocusSound.values;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Text(
              s.focusSoundSheetTitle,
              style: AppTextStyles.headingH3.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(height: 18),
          for (int row = 0; row < 2; row++) ...<Widget>[
            if (row > 0) const SizedBox(height: 8),
            Row(
              children: <Widget>[
                for (int col = 0; col < 3; col++) ...<Widget>[
                  if (col > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _soundCard(
                      key: Key('focus_sound_${sounds[row * 3 + col].name}'),
                      sound: sounds[row * 3 + col],
                      c: c,
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Icon(Icons.volume_off_rounded, size: 20, color: c.textTertiary),
              const SizedBox(width: 8),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    activeTrackColor: c.bgPrimary,
                    inactiveTrackColor: c.bgSubtle,
                    thumbColor: c.bgSurface,
                    overlayColor: Colors.transparent,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 9,
                    ),
                    trackShape: const RoundedRectSliderTrackShape(),
                  ),
                  child: Slider(
                    key: FocusSoundSheet.sliderKey,
                    value: _volume,
                    onChanged: _volumeChanged,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.volume_up_rounded,
                size: 20,
                color: c.textTertiary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _soundCard({
    required Key key,
    required FocusSound sound,
    required AppSemanticColors c,
  }) {
    final bool selected = _sound == sound;
    final Color foreground = selected ? c.textOnPrimary : c.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: sound.label(widget.strings),
      child: GestureDetector(
        key: key,
        onTap: () => _select(sound),
        child: Container(
          height: 88,
          decoration: BoxDecoration(
            color: selected ? c.bgPrimary : c.bgSubtle,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(_icon(sound), size: 24, color: foreground),
              const SizedBox(height: 8),
              Text(
                sound.label(widget.strings),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMediumRegular.copyWith(
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _icon(FocusSound sound) => switch (sound) {
    FocusSound.rain => Icons.grain_rounded,
    FocusSound.lofi => Icons.music_note_rounded,
    FocusSound.waves => Icons.waves_rounded,
    FocusSound.brownNoise => Icons.wifi_rounded,
    FocusSound.cafe => Icons.local_cafe_rounded,
    FocusSound.off => Icons.volume_off_rounded,
  };
}
