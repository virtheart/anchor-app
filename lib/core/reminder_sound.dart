import 'package:flutter/foundation.dart';

/// 内置铃声目前只打到 Android 的 res/raw；iOS 未上架前隐藏该设置行。
bool get reminderToneSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// 内置提醒音。
///
/// 用 App 自带的音频文件而不是系统铃声选择器：铃声随包发布、各机型一致，
/// 选择界面和文案也完全由 App 控制。Android 端映射到 res/raw 资源，
/// iOS 目前未上架，先沿用系统默认音。
enum ReminderTone {
  chime('chime', 'anchor_tone_chime'),
  soft('soft', 'anchor_tone_soft'),
  bright('bright', 'anchor_tone_bright'),
  deep('deep', 'anchor_tone_deep');

  const ReminderTone(this.key, this.rawResource);

  /// 存进 AppSettings 的规范值。
  final String key;

  /// Android res/raw 里的文件名（不含扩展名）。
  final String rawResource;

  static ReminderTone? fromKey(String key) {
    for (final ReminderTone tone in values) {
      if (tone.key == key) return tone;
    }
    return null;
  }
}

/// 提醒音设置里表示「静音」的特殊值；空串表示系统默认通知音。
const String reminderSoundSilent = 'silent';

bool reminderSoundIsSilent(String stored) => stored == reminderSoundSilent;

/// 设置页可选的规范值顺序：默认、内置铃声、静音。
const List<String> reminderSoundKeys = <String>[
  '',
  'chime',
  'soft',
  'bright',
  'deep',
  reminderSoundSilent,
];

/// 旧版本存的是系统铃声 content:// URI，现在统一回落系统默认音。
String reminderSoundKey(String stored) {
  if (stored.isEmpty || reminderSoundIsSilent(stored)) return stored;
  final ReminderTone? tone = ReminderTone.fromKey(stored);
  return tone?.key ?? '';
}

/// 通知通道 id 的稳定后缀；通道建好后声音不可改，所以每个音各占一个通道。
String reminderSoundChannelSuffix(String stored) {
  if (stored.isEmpty) return '';
  if (reminderSoundIsSilent(stored)) return 'silent';
  final ReminderTone? tone = ReminderTone.fromKey(stored);
  return tone == null ? '' : tone.key;
}
