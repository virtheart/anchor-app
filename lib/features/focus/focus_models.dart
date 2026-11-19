import 'package:anchor_app/core/app_strings.dart';

/// F05 的六种专注音效。
enum FocusSound { rain, lofi, waves, brownNoise, cafe, off }

extension FocusSoundX on FocusSound {
  String label(AppStrings s) => switch (this) {
    FocusSound.rain => s.focusSoundRain,
    FocusSound.lofi => s.focusSoundLofi,
    FocusSound.waves => s.focusSoundWaves,
    FocusSound.brownNoise => s.focusSoundBrownNoise,
    FocusSound.cafe => s.focusSoundCafe,
    FocusSound.off => s.focusSoundOff,
  };
}

/// F 分区需要的任务摘要；F01 的任务胶囊、F02 的下一项、F04 的任务卡共用。
class FocusTask {
  const FocusTask({
    required this.title,
    this.taskId,
    this.highlighted = false,
    this.timeLabel = '',
    this.projectLabel = '',
    this.priority,
    this.nextSubtask,
    this.subtaskProgress = '',
  });

  final String title;

  /// 后端任务 id；专注块完成后挂到该任务上，任务删除后统计仍保留。
  final String? taskId;
  final bool highlighted;
  final String timeLabel;
  final String projectLabel;

  /// 1–4；P4（None）不显示。
  final int? priority;
  final String? nextSubtask;

  /// `3/4`，F04 任务卡第三段。
  final String subtaskProgress;
}

/// F04 关闭时回传：用户是否顺手把任务标记完成了。
class FocusOutcome {
  const FocusOutcome({this.taskDone = false});

  final bool taskDone;
}
