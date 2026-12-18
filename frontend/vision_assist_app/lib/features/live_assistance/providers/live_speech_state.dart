/// Status of continuous spoken scene updates during live assistance.
enum LiveSpeechStatus { idle, speaking, paused, stopped, failed }

/// Priority assigned to a formatted live scene update.
enum SceneChangePriority {
  /// New near object or changed object composition; pre-empts active speech.
  high,

  /// Updated wording for a continuing scene; waits for active speech to finish.
  normal,
}

/// Candidate spoken scene update derived from an analysis response.
class LiveSpokenUpdate {
  const LiveSpokenUpdate({
    required this.text,
    required this.normalizedText,
    required this.frameSequence,
    required this.priority,
    required this.objectCounts,
    required this.nearLabels,
  });

  final String text;
  final String normalizedText;
  final int frameSequence;
  final SceneChangePriority priority;
  final Map<String, int> objectCounts;
  final Set<String> nearLabels;
}

/// Immutable observable state of [LiveSpeechController].
class LiveSpeechState {
  const LiveSpeechState({
    this.status = LiveSpeechStatus.idle,
    this.lastSpokenText,
    this.lastSpokenFrameSequence,
    this.pendingText,
    this.spokenCount = 0,
    this.suppressedCount = 0,
    this.failureCount = 0,
    this.lastErrorMessage,
  });

  final LiveSpeechStatus status;
  final String? lastSpokenText;
  final int? lastSpokenFrameSequence;

  /// Next concise update waiting for the current utterance to complete.
  final String? pendingText;

  final int spokenCount;

  /// Number of updates suppressed (identical wording or uninformative frames).
  final int suppressedCount;
  final int failureCount;
  final String? lastErrorMessage;

  LiveSpeechState copyWith({
    LiveSpeechStatus? status,
    String? lastSpokenText,
    int? lastSpokenFrameSequence,
    String? pendingText,
    bool clearPending = false,
    int? spokenCount,
    int? suppressedCount,
    int? failureCount,
    String? lastErrorMessage,
    bool clearError = false,
  }) {
    return LiveSpeechState(
      status: status ?? this.status,
      lastSpokenText: lastSpokenText ?? this.lastSpokenText,
      lastSpokenFrameSequence:
          lastSpokenFrameSequence ?? this.lastSpokenFrameSequence,
      pendingText: clearPending ? null : (pendingText ?? this.pendingText),
      spokenCount: spokenCount ?? this.spokenCount,
      suppressedCount: suppressedCount ?? this.suppressedCount,
      failureCount: failureCount ?? this.failureCount,
      lastErrorMessage: clearError
          ? null
          : (lastErrorMessage ?? this.lastErrorMessage),
    );
  }
}
