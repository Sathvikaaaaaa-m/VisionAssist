import '../../../shared/models/analyze_response.dart';

/// Lifecycle state of periodic live frame analysis orchestration.
enum LiveAnalysisStatus {
  /// Waiting to start.
  idle,

  /// Session active and waiting for the next sampled frame.
  ready,

  /// Actively uploading and waiting on a single `POST /analyze` request.
  analyzing,

  /// Waiting after a `503 service_busy` backoff response before retrying.
  backingOff,

  /// Live analysis paused (in-flight request cancelled, no new submissions).
  paused,

  /// Session stopped cleanly and all resources released.
  stopped,
}

/// Immutable state exposed by [LiveAnalysisController].
class LiveAnalysisState {
  const LiveAnalysisState({
    this.status = LiveAnalysisStatus.idle,
    this.latestResponse,
    this.latestFrameSequence,
    this.activeFrameSequence,
    this.completedCount = 0,
    this.failureCount = 0,
    this.cancelledCount = 0,
    this.retryAfter,
    this.lastErrorMessage,
  });

  final LiveAnalysisStatus status;

  /// Most recent successful/partial response delivered in frame-sequence order.
  final AnalyzeResponse? latestResponse;

  /// Sequence number of the frame that produced [latestResponse].
  final int? latestFrameSequence;

  /// Sequence number of the frame currently being analyzed, if any.
  final int? activeFrameSequence;

  final int completedCount;
  final int failureCount;
  final int cancelledCount;

  /// Backoff duration when [status] is [LiveAnalysisStatus.backingOff].
  final Duration? retryAfter;

  /// Recoverable error message from the latest failed request, cleared on next success.
  final String? lastErrorMessage;

  /// Whether the live analysis session is currently running (idle, uploading, or backing off).
  bool get isActive => switch (status) {
    LiveAnalysisStatus.ready ||
    LiveAnalysisStatus.analyzing ||
    LiveAnalysisStatus.backingOff => true,
    LiveAnalysisStatus.idle ||
    LiveAnalysisStatus.paused ||
    LiveAnalysisStatus.stopped => false,
  };

  LiveAnalysisState copyWith({
    LiveAnalysisStatus? status,
    AnalyzeResponse? latestResponse,
    bool clearLatestResponse = false,
    int? latestFrameSequence,
    int? activeFrameSequence,
    bool clearActiveFrame = false,
    int? completedCount,
    int? failureCount,
    int? cancelledCount,
    Duration? retryAfter,
    bool clearRetryAfter = false,
    String? lastErrorMessage,
    bool clearError = false,
  }) {
    return LiveAnalysisState(
      status: status ?? this.status,
      latestResponse: clearLatestResponse
          ? null
          : (latestResponse ?? this.latestResponse),
      latestFrameSequence: clearLatestResponse
          ? null
          : (latestFrameSequence ?? this.latestFrameSequence),
      activeFrameSequence: clearActiveFrame
          ? null
          : (activeFrameSequence ?? this.activeFrameSequence),
      completedCount: completedCount ?? this.completedCount,
      failureCount: failureCount ?? this.failureCount,
      cancelledCount: cancelledCount ?? this.cancelledCount,
      retryAfter: clearRetryAfter ? null : (retryAfter ?? this.retryAfter),
      lastErrorMessage: clearError
          ? null
          : (lastErrorMessage ?? this.lastErrorMessage),
    );
  }
}
