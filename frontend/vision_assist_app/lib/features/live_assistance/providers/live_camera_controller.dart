import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../image_acquisition/data/camera_gateway.dart';
import '../../image_acquisition/providers/image_acquisition_providers.dart';
import 'live_camera_state.dart';
import 'live_capture_config.dart';

/// Manages the live camera preview lifecycle independently of AI analysis.
final liveCameraProvider =
    NotifierProvider.autoDispose<LiveCameraController, LiveCameraState>(
      LiveCameraController.new,
    );

/// Coordinates camera permissions, preview initialization, pause/resume
/// lifecycle transitions, and hardware error recovery for live assistance.
class LiveCameraController extends Notifier<LiveCameraState> {
  static const _initializingState = LiveCameraLoading(
    'Starting live camera...',
  );

  CameraSession? _session;

  /// Tracks the latest start/suspend operation to discard stale async results.
  int _operation = 0;
  bool _isSuspended = false;
  bool _resumeOnForeground = false;
  bool _isRequestingAccess = false;
  bool _isOpening = false;

  /// Active camera session, or `null` when camera is closed or suspended.
  CameraSession? get activeSession => _session;

  @override
  LiveCameraState build() {
    ref.onDispose(() => unawaited(_releaseCamera()));
    return const LiveCameraLoading('Getting ready...');
  }

  /// Checks/requests camera permission and opens the live camera preview.
  Future<void> start() async {
    if (_isRequestingAccess) {
      return;
    }

    final gateway = ref.read(cameraGatewayProvider);
    final operation = ++_operation;
    _resumeOnForeground = false;
    state = _initializingState;

    await _releaseCamera();
    if (!_isCurrent(operation)) return;
    if (_isSuspended) {
      _resumeOnForeground = true;
      return;
    }

    try {
      final access = await _requestAccess(gateway);
      if (!_isCurrent(operation)) return;

      if (access != CameraAccess.granted) {
        state = _accessError(access);
        return;
      }
      if (_isSuspended) {
        _resumeOnForeground = true;
        return;
      }

      final session = await _openSession(gateway);
      if (!_isCurrent(operation)) {
        await _disposeSafely(session);
        return;
      }

      _session = session;
      state = LiveCameraReady(session);
    } on CameraGatewayException catch (exc) {
      await _releaseCamera();
      _fail(operation, title: 'Camera unavailable', message: exc.message);
    } catch (_) {
      await _releaseCamera();
      _fail(
        operation,
        title: 'Camera unavailable',
        message: 'The live camera could not be started. Try again.',
      );
    }
  }

  /// Opens system application settings so the user can grant camera permission.
  Future<void> openSettings() => ref.read(cameraGatewayProvider).openSettings();

  /// Releases camera resources immediately and transitions to [LiveCameraStopped].
  Future<void> stop() async {
    _operation++;
    _resumeOnForeground = false;
    _isOpening = false;
    await _releaseCamera();
    if (ref.mounted) {
      state = const LiveCameraStopped();
    }
  }

  /// Releases camera resources when the application moves to the background.
  Future<void> suspend() async {
    if (_isSuspended) return;
    _isSuspended = true;

    // Permission prompts can briefly pause the activity; do not tear down or
    // re-trigger permission prompts while awaiting the user's permission answer.
    if (_isRequestingAccess) return;

    if (state is LiveCameraReady || _isOpening) {
      _resumeOnForeground = true;
      _operation++;
      _isOpening = false;
      state = _initializingState;
      await _releaseCamera();
    }
  }

  /// Reinitializes the camera when returning to foreground or after settings.
  Future<void> resume() async {
    if (!_isSuspended) return;
    _isSuspended = false;

    if (_resumeOnForeground) {
      _resumeOnForeground = false;
      await start();
      return;
    }

    final current = state;
    if (current is LiveCameraError && current.isPermissionIssue) {
      final operation = _operation;
      final hasAccess = await ref.read(cameraGatewayProvider).hasAccess();
      if (hasAccess && _isCurrent(operation)) {
        await start();
      }
    }
  }

  Future<CameraAccess> _requestAccess(CameraGateway gateway) async {
    _isRequestingAccess = true;
    try {
      return await gateway.requestAccess();
    } finally {
      _isRequestingAccess = false;
    }
  }

  Future<CameraSession> _openSession(CameraGateway gateway) async {
    _isOpening = true;
    final quality = ref.read(liveCaptureConfigProvider).cameraQuality;
    try {
      return await gateway.open(quality: quality);
    } finally {
      _isOpening = false;
    }
  }

  bool _isCurrent(int operation) => ref.mounted && operation == _operation;

  void _fail(int operation, {required String title, required String message}) {
    if (_isCurrent(operation)) {
      state = LiveCameraError(title: title, message: message);
    }
  }

  Future<void> _releaseCamera() async {
    final session = _session;
    _session = null;
    await _disposeSafely(session);
  }

  static Future<void> _disposeSafely(CameraSession? session) async {
    try {
      await session?.dispose();
    } catch (_) {
      // Ignore disposal errors from an already-closed or disconnected camera.
    }
  }

  static LiveCameraError _accessError(CameraAccess access) {
    return LiveCameraError(
      title: 'Camera access needed',
      message: access == CameraAccess.blocked
          ? 'Camera access is turned off. Open settings and allow the camera '
                'to use live assistance.'
          : 'VisionAssist needs camera access to display the live preview '
                'for visual assistance.',
      access: access,
    );
  }
}
