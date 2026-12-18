import '../../image_acquisition/data/camera_gateway.dart';

/// Current state of the live camera preview and lifecycle controller.
sealed class LiveCameraState {
  const LiveCameraState();
}

/// Waiting for permissions or camera hardware initialization.
final class LiveCameraLoading extends LiveCameraState {
  const LiveCameraLoading(this.message);

  final String message;
}

/// Live camera preview is initialized and active.
final class LiveCameraReady extends LiveCameraState {
  const LiveCameraReady(this.session);

  final CameraSession session;
}

/// Live camera preview and session resources were stopped by the user.
final class LiveCameraStopped extends LiveCameraState {
  const LiveCameraStopped();
}

/// Live camera could not start due to missing permission or hardware error.
final class LiveCameraError extends LiveCameraState {
  const LiveCameraError({
    required this.title,
    required this.message,
    this.access = CameraAccess.granted,
  });

  final String title;
  final String message;
  final CameraAccess access;

  /// Whether failure was caused by missing camera permission rather than hardware.
  bool get isPermissionIssue => access != CameraAccess.granted;
}
