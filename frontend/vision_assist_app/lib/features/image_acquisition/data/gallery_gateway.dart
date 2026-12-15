import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Raised when the device gallery cannot be opened or read.
class GalleryGatewayException implements Exception {
  const GalleryGatewayException(this.message);

  final String message;

  @override
  String toString() => 'GalleryGatewayException: $message';
}

/// Plugin-independent access to the device gallery.
abstract interface class GalleryGateway {
  /// Lets the user choose one image and returns its local file path.
  ///
  /// Returns `null` when the user cancels. Throws a [GalleryGatewayException]
  /// when the gallery is unavailable or access is denied.
  Future<String?> pickImage();
}

/// [GalleryGateway] backed by the `image_picker` plugin.
class PluginGalleryGateway implements GalleryGateway {
  PluginGalleryGateway({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  /// Longest side after resizing. At most 16.8 megapixels, which keeps large
  /// phone photos under the backend's 25 megapixel limit.
  static const double _maxDimension = 4096;

  final ImagePicker _picker;

  @override
  Future<String?> pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      return image?.path;
    } on PlatformException catch (exc) {
      throw GalleryGatewayException(
        exc.code == 'photo_access_denied'
            ? 'Photo access is turned off. Allow it in system settings, then '
                  'try again.'
            : 'The gallery could not be opened. Please try again.',
      );
    }
  }
}
