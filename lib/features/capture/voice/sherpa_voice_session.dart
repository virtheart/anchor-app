import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'package:anchor_app/features/capture/voice/voice_session.dart';

/// 端侧中英双语流式识别（sherpa-onnx + Zipformer）。
///
/// 模型随包内置在 assets 里；首次使用时复制到应用支持目录，因为
/// sherpa-onnx 只接受文件路径，不能直接读 Flutter asset。
abstract final class SherpaAsrModel {
  static const String id = 'x-asr-160ms-zh-en-int8';
  static const String assetDir = 'assets/asr/$id';

  /// 模型包内的四个文件，下载脚本会原样放进 [assetDir]。
  static const List<String> files = <String>[
    'encoder.int8.onnx',
    'decoder.onnx',
    'joiner.int8.onnx',
    'tokens.txt',
  ];

  static sherpa.OnlineRecognizer? _recognizer;
  static Future<sherpa.OnlineRecognizer>? _loading;
  static int _users = 0;

  /// widget 测试里关掉预热：测试不需要真的读一遍 160MB 资源。
  @visibleForTesting
  static bool warmupEnabled = true;

  /// 打开「随时可能点语音」的界面（C01 记录卡、H01 Ask）时提前加载，
  /// 用户按麦克风就不用再等模型初始化。返回的句柄要在界面关闭时 release。
  ///
  /// 预热和正在识别的会话共用同一份引用计数：界面开着时反复点语音只加载一次。
  static AsrPrewarm prewarm() {
    if (!warmupEnabled) return AsrPrewarm._(false);
    final AsrPrewarm handle = AsrPrewarm._(true);
    _users++;
    unawaited(() async {
      try {
        await _ensureLoaded();
      } catch (_) {
        // 预热失败不打扰用户，但要把这次占位退掉，点语音时还能重新加载。
        handle.release();
      }
    }());
    return handle;
  }

  /// C02 打开时才加载模型，关闭后立刻释放：不用语音时不应该常驻
  /// 一百多 MB 的权重和推理线程。多个会话重叠时按引用计数释放。
  static Future<sherpa.OnlineRecognizer> acquire() async {
    _users++;
    try {
      return await _ensureLoaded();
    } catch (_) {
      _users--;
      rethrow;
    }
  }

  static void release() {
    if (_users > 0) _users--;
    if (_users > 0) return;
    final sherpa.OnlineRecognizer? recognizer = _recognizer;
    _recognizer = null;
    recognizer?.free();
  }

  static Future<sherpa.OnlineRecognizer> _ensureLoaded() {
    final sherpa.OnlineRecognizer? ready = _recognizer;
    if (ready != null) return Future<sherpa.OnlineRecognizer>.value(ready);
    return _loading ??= _startLoad();
  }

  static Future<sherpa.OnlineRecognizer> _startLoad() async {
    try {
      return await _loadInternal();
    } finally {
      // 加载中的标记只在真正加载时存在：成功靠 _recognizer 复用，
      // 失败允许下次重试。
      _loading = null;
    }
  }

  static Future<sherpa.OnlineRecognizer> _loadInternal() async {
    final Directory dir = await _ensureFiles();
    sherpa.initBindings();

    final sherpa.OnlineRecognizer recognizer = sherpa.OnlineRecognizer(
      sherpa.OnlineRecognizerConfig(
        feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
        model: sherpa.OnlineModelConfig(
          transducer: sherpa.OnlineTransducerModelConfig(
            encoder: '${dir.path}/encoder.int8.onnx',
            decoder: '${dir.path}/decoder.onnx',
            joiner: '${dir.path}/joiner.int8.onnx',
          ),
          tokens: '${dir.path}/tokens.txt',
          // 手机端两个线程足够跟上 160ms 的流式块，再多只是更耗电。
          numThreads: 2,
          provider: 'cpu',
          debug: false,
          modelType: 'zipformer2',
        ),
        decodingMethod: 'greedy_search',
        // 官方建议关掉内建断句：录音期间持续喂静音，尾部结果会自然刷新；
        // 打开端点检测反而会在停顿处把一句话切成两段。
        enableEndpoint: false,
      ),
    );

    if (_users == 0) {
      // 加载途中界面已经关掉：刚建好的模型没人要，直接回收，不留后台常驻。
      recognizer.free();
      _recognizer = null;
      throw const _LoadCancelled();
    }
    _recognizer = recognizer;
    return recognizer;
  }

  static Future<Directory> _ensureFiles() async {
    final Directory base = await getApplicationSupportDirectory();
    final Directory dir = Directory('${base.path}/asr/$id');
    final File marker = File('${dir.path}/.ready');

    if (await marker.exists()) return dir;

    await dir.create(recursive: true);
    for (final String name in files) {
      final ByteData data = await rootBundle.load('$assetDir/$name');
      final File target = File('${dir.path}/$name');
      final File temp = File('${target.path}.part');
      await temp.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      await temp.rename(target.path);
    }
    // 标记最后写：中途被杀掉时下次会整包重来，不会留下半套模型。
    await marker.writeAsString(id, flush: true);
    return dir;
  }
}

/// 预热占位句柄：界面关闭时 [release]，重复调用安全。
class AsrPrewarm {
  AsrPrewarm._(this._held);

  final bool _held;
  bool _released = false;

  void release() {
    if (!_held || _released) return;
    _released = true;
    SherpaAsrModel.release();
  }
}

class _LoadCancelled implements Exception {
  const _LoadCancelled();
}

class SherpaVoiceSession extends VoiceSession {
  final AudioRecorder _recorder = AudioRecorder();
  final ValueNotifier<double> _level = ValueNotifier<double>(0);
  final BytesBuilder _pending = BytesBuilder(copy: false);

  sherpa.OnlineRecognizer? _recognizer;
  sherpa.OnlineStream? _stream;
  StreamSubscription<Uint8List>? _mic;
  Timer? _ticker;

  VoicePhase _phase = VoicePhase.preparing;
  VoiceError? _error;
  String _current = '';
  Duration _elapsed = Duration.zero;
  DateTime? _listenStartedAt;
  Duration _elapsedBefore = Duration.zero;
  bool _closed = false;
  bool _holdsModel = false;

  /// 后台挂起后重新开始时，新流的结果要接在已识别文字后面。
  String _base = '';
  bool _keepText = false;

  /// 16000Hz 单声道 PCM16：100ms 正好 3200 字节。
  static const int _chunkBytes = 3200;

  @override
  VoicePhase get phase => _phase;

  @override
  String get text => _current;

  @override
  Duration get elapsed => _elapsed;

  @override
  ValueListenable<double> get level => _level;

  @override
  VoiceError? get error => _error;

  @override
  Future<void> start() async {
    if (_closed) return;
    await _stopCapture();

    _error = null;
    _phase = VoicePhase.preparing;
    _notify();

    final PermissionStatus status = await _microphonePermission();
    if (_closed) return;
    if (!status.isGranted) {
      _fail(VoiceError.permissionDenied);
      return;
    }

    _base = '';
    _current = '';
    _elapsed = Duration.zero;
    _elapsedBefore = Duration.zero;
    await _begin();
  }

  /// permission_handler 13 没有 macOS / Windows / Linux 实现，桌面端直接放行，
  /// 由 record 在首次采集时触发系统授权弹窗；未授权时采集失败会走错误分支。
  Future<PermissionStatus> _microphonePermission() async {
    if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
      return PermissionStatus.granted;
    }
    return Permission.microphone.request();
  }

  /// 申请权限之后真正启动采集与识别；后台恢复也走这里。
  Future<void> _begin() async {
    _phase = VoicePhase.preparing;
    _notify();

    final sherpa.OnlineRecognizer recognizer;
    try {
      recognizer = await SherpaAsrModel.acquire();
    } catch (_) {
      _fail(VoiceError.modelFailed);
      return;
    }
    _recognizer = recognizer;
    _holdsModel = true;
    if (_closed) {
      await _stopCapture();
      return;
    }

    try {
      final Stream<Uint8List> mic = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
      );
      if (_closed) {
        await _stopCapture();
        return;
      }
      _stream = recognizer.createStream();
      _pending.clear();
      if (!_keepText) _current = '';
      _keepText = false;
      _mic = mic.listen(
        _onPcm,
        onError: (Object _) => _fail(VoiceError.recorderFailed),
      );
      _listenStartedAt = DateTime.now();
      _phase = VoicePhase.listening;
      _startTicker();
      _notify();
    } catch (_) {
      _fail(VoiceError.recorderFailed);
    }
  }

  @override
  Future<void> togglePause() async {
    if (_phase == VoicePhase.listening) {
      await _recorder.pause();
      final DateTime? startedAt = _listenStartedAt;
      if (startedAt != null) {
        _elapsedBefore += DateTime.now().difference(startedAt);
        _elapsed = _elapsedBefore;
      }
      _listenStartedAt = null;
      _phase = VoicePhase.paused;
      _notify();
    } else if (_phase == VoicePhase.paused) {
      if (_stream != null) {
        await _recorder.resume();
        _listenStartedAt = DateTime.now();
        _phase = VoicePhase.listening;
        _notify();
      } else {
        // 从后台回来时模型已经卸载，这里重新加载并接着说话。
        _keepText = true;
        _base = _current;
        await _begin();
      }
    }
  }

  @override
  Future<void> suspend() async {
    if (_phase != VoicePhase.listening) return;
    final DateTime? startedAt = _listenStartedAt;
    if (startedAt != null) {
      _elapsedBefore += DateTime.now().difference(startedAt);
      _elapsed = _elapsedBefore;
    }
    _listenStartedAt = null;
    _phase = VoicePhase.paused;
    _notify();
    // 后台不再占麦克风和一百多 MB 的模型，回来点了继续再重新加载。
    await _stopCapture();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _ticker?.cancel();
    _ticker = null;
    await _stopCapture();
    await _recorder.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (Timer _) {
      if (_closed || _phase != VoicePhase.listening) return;
      final DateTime? startedAt = _listenStartedAt;
      if (startedAt == null) return;
      final Duration next =
          _elapsedBefore + DateTime.now().difference(startedAt);
      if (next.inSeconds != _elapsed.inSeconds) {
        _elapsed = next;
        _notify();
      }
    });
  }

  void _onPcm(Uint8List data) {
    if (_closed || _phase != VoicePhase.listening || data.isEmpty) return;
    _updateLevel(data);
    _pending.add(data);
    if (_pending.length < _chunkBytes) return;

    final sherpa.OnlineStream? stream = _stream;
    final sherpa.OnlineRecognizer? recognizer = _recognizer;
    if (stream == null || recognizer == null) return;

    stream.acceptWaveform(
      samples: _toFloat32(_pending.takeBytes()),
      sampleRate: 16000,
    );
    while (recognizer.isReady(stream)) {
      recognizer.decode(stream);
    }

    final String tail = recognizer.getResult(stream).text.trim();
    final String text = tail.isEmpty ? _base : '$_base$tail';
    if (text != _current) {
      _current = text;
      _notify();
    }
  }

  Future<void> _stopCapture() async {
    final StreamSubscription<Uint8List>? mic = _mic;
    _mic = null;
    await mic?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {
      // 没开始录音时 stop 会抛，忽略。
    }

    final sherpa.OnlineStream? stream = _stream;
    final sherpa.OnlineRecognizer? recognizer = _recognizer;
    _stream = null;
    if (stream != null && recognizer != null) {
      stream.free();
    }
    _releaseModel();
  }

  void _releaseModel() {
    if (!_holdsModel) return;
    _holdsModel = false;
    _recognizer = null;
    SherpaAsrModel.release();
  }

  void _fail(VoiceError error) {
    if (_closed) return;
    unawaited(_stopCapture());
    _error = error;
    _phase = VoicePhase.error;
    _notify();
  }

  void _notify() {
    if (_closed) return;
    notifyListeners();
  }

  void _updateLevel(Uint8List data) {
    final int count = data.length ~/ 2;
    if (count == 0) return;
    final ByteData pcm = ByteData.sublistView(data);
    double sum = 0;
    for (int i = 0; i < count; i++) {
      final double sample = pcm.getInt16(i * 2, Endian.little) / 32768.0;
      sum += sample * sample;
    }
    final double rms = math.sqrt(sum / count);
    final double db = 20 * math.log(rms <= 0 ? 1e-6 : rms) / math.ln10;
    // -55dB（环境底噪）到 0dB（满幅）映射成 0–1，再做个平滑避免竖条抖。
    final double target = ((db + 55) / 55).clamp(0.0, 1.0);
    _level.value = _level.value * 0.6 + target * 0.4;
  }

  static Float32List _toFloat32(Uint8List bytes) {
    final int count = bytes.length ~/ 2;
    final ByteData pcm = ByteData.sublistView(bytes);
    final Float32List samples = Float32List(count);
    for (int i = 0; i < count; i++) {
      samples[i] = pcm.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return samples;
  }
}
