import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../analysis/providers/analysis_providers.dart';
import '../data/camera_gateway.dart';
import '../data/gallery_gateway.dart';
import '../data/image_file_service.dart';

/// Provides access to the device camera.
final cameraGatewayProvider = Provider<CameraGateway>((ref) {
  return const PluginCameraGateway();
});

/// Provides access to the device gallery.
final galleryGatewayProvider = Provider<GalleryGateway>((ref) {
  return PluginGalleryGateway();
});

/// Provides image validation using the shared API limits.
final imageFileServiceProvider = Provider<ImageFileService>((ref) {
  return ImageFileService(ref.watch(apiConfigProvider));
});
