import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

/// Outcome of requesting access to the device camera.
enum CameraAccess {
  granted,

  /// Denied, but the user can be asked again.
  denied,

  /// Denied permanently or by policy. Only system settings can change it.
  blocked,
}

/// Capture resolution profile requested from [CameraGateway.open].
enum CameraQuality {
  /// High resolution (`ResolutionPreset.veryHigh`) for single-shot captures
  /// and readable small text.
  high,

  /// Balanced medium resolution (`ResolutionPreset.medium`, ~480p) tuned for
  /// periodic live assistance frames to reduce upload size, memory, and CPU
  /// inference latency.
  liveBalanced,

  /// Low resolution (`ResolutionPreset.low`) for constrained connections.
  low,
}

/// Raised when the camera cannot be opened or used.
class CameraGatewayException implements Exception {
  const CameraGatewayException(this.message);

  final String message;

  @override
  String toString() => 'CameraGatewayException: $message';
}

/// An open camera that must be released with [dispose].
abstract interface class CameraSession {
  /// Builds the live camera preview.
  Widget buildPreview();

  /// Captures a still photo and returns its local file path.
  Future<String> capture();

  Future<void> dispose();
}

/// Plugin-independent access to the camera and its permission.
abstract interface class CameraGateway {
  /// Reports whether access is already granted, without prompting the user.
  Future<bool> hasAccess();

  /// Prompts for camera access when needed.
  Future<CameraAccess> requestAccess();

  /// Opens the system settings page for this app.
  Future<void> openSettings();

  /// Opens the rear camera, or the first available camera if there is none.
  ///
  /// Throws a [CameraGatewayException] when no camera can be opened.
  Future<CameraSession> open({CameraQuality quality = CameraQuality.high});
}

/// [CameraGateway] backed by the `camera` and `permission_handler` plugins.
class PluginCameraGateway implements CameraGateway {
  const PluginCameraGateway();

  @override
  Future<bool> hasAccess() => Permission.camera.isGranted;

  @override
  Future<CameraAccess> requestAccess() async {
    final status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) {
      return CameraAccess.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return CameraAccess.blocked;
    }
    return CameraAccess.denied;
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  @override
  Future<CameraSession> open({
    CameraQuality quality = CameraQuality.high,
  }) async {
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const CameraGatewayException(
          'No camera was found on this device.',
        );
      }
      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        _resolutionPresetFor(quality),
        enableAudio: false,
      );
      await controller.initialize();
      return _PluginCameraSession(controller);
    } on CameraException {
      await controller?.dispose();
      throw const CameraGatewayException(
        'The camera could not be started. Close other apps that may be using '
        'it, then try again.',
      );
    } on PlatformException {
      await controller?.dispose();
      throw const CameraGatewayException(
        'The camera could not be started on this device. Try again.',
      );
    }
  }

  static ResolutionPreset _resolutionPresetFor(CameraQuality quality) {
    return switch (quality) {
      CameraQuality.high => ResolutionPreset.veryHigh,
      CameraQuality.liveBalanced => ResolutionPreset.medium,
      CameraQuality.low => ResolutionPreset.low,
    };
  }
}

class _PluginCameraSession implements CameraSession {
  _PluginCameraSession(this._controller);

  final CameraController _controller;

  @override
  Widget buildPreview() => CameraPreview(_controller);

  @override
  Future<String> capture() async {
    try {
      final photo = await _controller.takePicture();
      return photo.path;
    } on CameraException {
      throw const CameraGatewayException(
        'The photo could not be captured. Please try again.',
      );
    } on PlatformException {
      throw const CameraGatewayException(
        'The camera failed while capturing a frame. Please try again.',
      );
    }
  }

  @override
  Future<void> dispose() => _controller.dispose();
}
