import '../../../shared/models/analyze_response.dart';
import '../../../shared/models/image_input.dart';
import '../data/camera_gateway.dart';

/// Stages of acquiring an image and submitting it for analysis.
sealed class ImageAcquisitionState {
  const ImageAcquisitionState();
}

/// The camera or gallery is being opened, or an image is being checked.
final class AcquisitionLoading extends ImageAcquisitionState {
  const AcquisitionLoading(this.message);

  final String message;
}

/// The live camera preview is available.
final class CameraReady extends ImageAcquisitionState {
  const CameraReady(this.session, {this.isCapturing = false});

  final CameraSession session;
  final bool isCapturing;
}

/// The gallery was closed without choosing an image, or it was discarded.
final class NoImageSelected extends ImageAcquisitionState {
  const NoImageSelected();
}

/// An image could not be acquired.
final class AcquisitionFailure extends ImageAcquisitionState {
  const AcquisitionFailure({
    required this.source,
    required this.title,
    required this.message,
    this.access = CameraAccess.granted,
  });

  /// Source to open again when the user retries.
  final ImageSourceType source;
  final String title;
  final String message;

  /// Camera access at the time of failure.
  final CameraAccess access;
}

/// An image is ready to review, replace, discard, or submit.
final class ImageReady extends ImageAcquisitionState {
  const ImageReady(this.image, {this.error});

  final ImageInput image;

  /// Problem from the last replacement or submission attempt, if any.
  final ImageReadyError? error;
}

/// Problem shown beside an image that is still available.
class ImageReadyError {
  const ImageReadyError({
    required this.title,
    required this.message,
    this.canResubmit = false,
    this.canAnalyze = false,
  });

  final String title;
  final String message;

  /// Whether retrying means submitting the same image again.
  final bool canResubmit;

  /// Whether the image is still usable, although another action failed.
  final bool canAnalyze;
}

/// The image is being uploaded and analyzed.
final class SubmittingImage extends ImageAcquisitionState {
  const SubmittingImage(this.image);

  final ImageInput image;
}

/// The backend returned an analysis for the image.
final class AnalysisComplete extends ImageAcquisitionState {
  const AnalysisComplete(this.image, this.response);

  final ImageInput image;
  final AnalyzeResponse response;
}
