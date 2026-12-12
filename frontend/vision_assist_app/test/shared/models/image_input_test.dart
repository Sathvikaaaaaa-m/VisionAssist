import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/shared/models/image_input.dart';

void main() {
  group('ImageInput', () {
    test('constructs valid camera and gallery inputs with equality', () {
      const cameraInput = ImageInput(
        filePath: '/tmp/capture.jpg',
        fileName: 'capture.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: 204800,
        width: 1920,
        height: 1080,
        source: ImageSourceType.camera,
      );

      const sameInput = ImageInput(
        filePath: '/tmp/capture.jpg',
        fileName: 'capture.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: 204800,
        width: 1920,
        height: 1080,
        source: ImageSourceType.camera,
      );

      const galleryInput = ImageInput(
        filePath: '/tmp/picked.png',
        fileName: 'picked.png',
        source: ImageSourceType.gallery,
      );

      expect(cameraInput, equals(sameInput));
      expect(cameraInput.hashCode, equals(sameInput.hashCode));
      expect(cameraInput.source, ImageSourceType.camera);
      expect(galleryInput.source, ImageSourceType.gallery);
      expect(galleryInput.mimeType, isNull);
      expect(galleryInput.sizeBytes, isNull);
      expect(galleryInput.width, isNull);
      expect(galleryInput.height, isNull);
    });
  });
}
