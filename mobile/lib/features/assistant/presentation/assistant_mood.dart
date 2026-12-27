import 'dart:async';

import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_controller.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:flutter/foundation.dart';

/// What the robot shows, worked out from the assistant: it thinks while the
/// document is read, the summary is written or an answer is awaited; it succeeds
/// (a happy hop and sparks) for a moment when the summary arrives and answers
/// (happy, mouth moving) for a moment when an answer arrives; it is worried when
/// a step failed; otherwise it is calm.
class AssistantMoodTracker extends ChangeNotifier {
  AssistantMoodTracker(
    this.controller, {
    this.flash = const Duration(seconds: 3),
  }) {
    _stage = controller.stage;
    _messages = controller.messages.length;
    controller.addListener(_onChanged);
  }

  final AssistantController controller;

  /// How long the answering expression stays.
  final Duration flash;

  late AssistantStage _stage;
  late int _messages;
  bool _flashing = false;
  RobotMood _flashMood = RobotMood.responding;
  Timer? _timer;
  bool _disposed = false;

  RobotMood get mood {
    switch (controller.stage) {
      case AssistantStage.failed:
        return RobotMood.error;
      case AssistantStage.preparing:
      case AssistantStage.summarizing:
        return RobotMood.thinking;
      case AssistantStage.start:
        return RobotMood.idle;
      case AssistantStage.chat:
        if (controller.asking) return RobotMood.thinking;
        if (controller.canRetryAsk) return RobotMood.error;
        return _flashing ? _flashMood : RobotMood.idle;
    }
  }

  void _onChanged() {
    final stage = controller.stage;
    final messages = controller.messages;
    final summaryArrived =
        stage == AssistantStage.chat && _stage == AssistantStage.summarizing;
    final answerArrived =
        messages.length > _messages &&
        messages.isNotEmpty &&
        messages.last.role == AssistantRole.assistant;
    _stage = stage;
    _messages = messages.length;
    if (summaryArrived) {
      _flash(RobotMood.success);
    } else if (answerArrived) {
      _flash(RobotMood.responding);
    }
    if (!_disposed) notifyListeners();
  }

  void _flash(RobotMood mood) {
    _flashMood = mood;
    _flashing = true;
    _timer?.cancel();
    _timer = Timer(flash, () {
      _flashing = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    controller.removeListener(_onChanged);
    super.dispose();
  }
}
