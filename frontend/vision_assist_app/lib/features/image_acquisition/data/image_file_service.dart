import 'dart:io';

import '../../../core/config/api_config.dart';
import '../../../core/errors/api_exceptions.dart';
import '../../../shared/models/image_input.dart';

/// Validates local image files and converts them to [ImageInput].
class ImageFileService {
  const ImageFileService(this._config);

  final ApiConfig _config;

  /// Checks the file at [path] and builds the input for analysis.
  ///
  /// The format is read from the file's leading bytes, because gallery apps can
  /// return files whose extension does not match their content.
  ///
  /// Throws a [RequestValidationException] when the file cannot be used.
  Future<ImageInput> prepare(
    String path, {
    required ImageSourceType source,
  }) async {
    final int sizeBytes;
    final List<int> header;
    try {
      final file = File(path);
      if (!await file.exists()) {
        throw const RequestValidationException(
          errorCode: 'missing_file',
          message: 'This image is no longer available. Choose another one.',
        );
      }
      sizeBytes = await file.length();
      // Read only the 12-byte magic header without allocating a file stream.
      final raf = await file.open();
      try {
        header = await raf.read(12);
      } finally {
        await raf.close();
      }
    } on FileSystemException {
      throw const RequestValidationException(
        errorCode: 'unreadable_file',
        message: 'This image could not be opened. Choose another one.',
      );
    }

    if (sizeBytes == 0) {
      throw const RequestValidationException(
        errorCode: 'empty_file',
        message: 'This image file is empty. Choose another one.',
      );
    }
    if (sizeBytes > _config.maxUploadSizeBytes) {
      final maxMb = _config.maxUploadSizeBytes ~/ (1024 * 1024);
      throw RequestValidationException(
        errorCode: 'payload_too_large',
        message: 'This image is larger than $maxMb MB. Choose a smaller one.',
      );
    }

    final format = _detectFormat(header);
    if (format == null || !_config.allowedMimeTypes.contains(format.mimeType)) {
      throw const RequestValidationException(
        errorCode: 'unsupported_media_type',
        message: 'This file type is not supported. Use JPEG, PNG, or WebP.',
      );
    }

    return ImageInput(
      filePath: path,
      fileName: 'scene.${format.extension}',
      mimeType: format.mimeType,
      sizeBytes: sizeBytes,
      source: source,
    );
  }

  /// Deletes a photo captured by the app. Gallery images are never deleted.
  Future<void> deleteCapture(ImageInput image) async {
    if (image.source != ImageSourceType.camera) {
      return;
    }
    try {
      await File(image.filePath).delete();
    } on FileSystemException {
      // The photo is in the app cache, which Android also clears by itself.
    }
  }

  ({String mimeType, String extension})? _detectFormat(List<int> header) {
    bool matches(List<int> signature, [int offset = 0]) {
      if (header.length < offset + signature.length) {
        return false;
      }
      for (var i = 0; i < signature.length; i++) {
        if (header[offset + i] != signature[i]) {
          return false;
        }
      }
      return true;
    }

    if (matches(const [0xFF, 0xD8, 0xFF])) {
      return (mimeType: 'image/jpeg', extension: 'jpg');
    }
    if (matches(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return (mimeType: 'image/png', extension: 'png');
    }
    // "RIFF", four size bytes, then "WEBP".
    if (matches(const [0x52, 0x49, 0x46, 0x46]) &&
        matches(const [0x57, 0x45, 0x42, 0x50], 8)) {
      return (mimeType: 'image/webp', extension: 'webp');
    }
    return null;
  }
}
