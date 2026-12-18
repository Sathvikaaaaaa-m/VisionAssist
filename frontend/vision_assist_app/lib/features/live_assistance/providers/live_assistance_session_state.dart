/// Unified UI-facing phase for the periodic live camera assistance workflow.
enum LiveSessionPhase {
  initializingCamera,
  cameraUnavailable,
  ready,
  running,
  analyzing,
  backingOff,
  paused,
  stopped,
}

/// Immutable UI state combining camera, frame scheduling, analysis, and speech.
class LiveAssistanceSessionState {
  const LiveAssistanceSessionState({
    required this.phase,
    required this.statusLabel,
    this.statusDetail,
    this.latestSpokenText,
    this.noticeMessage,
    this.isTransitioning = false,
  });

  final LiveSessionPhase phase;
  final String statusLabel;
  final String? statusDetail;
  final String? latestSpokenText;
  final String? noticeMessage;
  final bool isTransitioning;

  bool get canStart => !isTransitioning && phase == LiveSessionPhase.ready;

  bool get canPause =>
      !isTransitioning &&
      (phase == LiveSessionPhase.running ||
          phase == LiveSessionPhase.analyzing ||
          phase == LiveSessionPhase.backingOff);

  bool get canResume => !isTransitioning && phase == LiveSessionPhase.paused;

  bool get canStop =>
      !isTransitioning &&
      (phase == LiveSessionPhase.running ||
          phase == LiveSessionPhase.analyzing ||
          phase == LiveSessionPhase.backingOff ||
          phase == LiveSessionPhase.paused);

  bool get isSessionActive =>
      phase == LiveSessionPhase.running ||
      phase == LiveSessionPhase.analyzing ||
      phase == LiveSessionPhase.backingOff ||
      phase == LiveSessionPhase.paused;
}
