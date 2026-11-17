import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:anchor_app/core/reminder_sound.dart';

/// 全屏提醒页内的来电式铃声：走系统闹钟音量、循环播放。
///
/// 通知通道的声音在部分 ROM 的锁屏 / 全屏场景会被静音，页面内播放
/// 才能保证用户一定听得到。
class AlarmRingtone {
  const AlarmRingtone._();

  static const MethodChannel _channel = MethodChannel('anchor_app/background');

  static Future<void> start({required String soundUri}) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    if (reminderSoundIsSilent(soundUri)) return;
    // 没选铃声时通道只响一次系统提示音；提醒页再循环一遍内置铃音，
    // 保证半睡状态下也一定听得到。
    final ReminderTone tone =
        ReminderTone.fromKey(soundUri) ?? ReminderTone.chime;
    try {
      await _channel.invokeMethod<bool>('startAlarmSound', <String, Object?>{
        'resource': tone.rawResource,
      });
    } on MissingPluginException {
      // 测试环境没有原生通道。
    } on PlatformException catch (error) {
      debugPrint('AlarmRingtone.start failed: $error');
    }
  }

  static Future<void> stop() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('stopAlarmSound');
    } on MissingPluginException {
      // 测试环境没有原生通道。
    } on PlatformException catch (error) {
      debugPrint('AlarmRingtone.stop failed: $error');
    }
  }
}
