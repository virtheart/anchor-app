import 'package:flutter/foundation.dart';

/// C02 语音记录的运行状态。
enum VoicePhase { preparing, listening, paused, error }

/// 语音记录会话：C02 只依赖这层接口，真机走 sherpa-onnx，测试可注入假实现。
abstract class VoiceSession extends ChangeNotifier {
  VoicePhase get phase;

  /// 已经识别出的实时文字（含已断句提交的部分）。
  String get text;

  /// 已说话时长；暂停期间不再增长。
  Duration get elapsed;

  /// 实时音量（0–1），供声波显示。
  ValueListenable<double> get level;

  /// 出错时的本地化文案 key，UI 负责翻译。
  VoiceError? get error;

  Future<void> start();

  Future<void> togglePause();

  /// 切到后台时调用：停录音并卸载模型，保留已识别文字和时长。
  Future<void> suspend();

  /// 停止录音并释放资源；可以重复调用。
  Future<void> close();
}

enum VoiceError { permissionDenied, modelFailed, recorderFailed }
