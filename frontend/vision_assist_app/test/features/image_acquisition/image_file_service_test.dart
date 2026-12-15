import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/core/config/api_config.dart';
import 'package:vision_assist_app/core/errors/api_exceptions.dart';
import 'package:vision_assist_app/features/image_acquisition/data/image_file_service.dart';
import 'package:vision_assist_app/shared/models/image_input.dart';

const _jpeg = <int>[0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10];
const _png = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
const _webp = <int>[
  0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, //
  0x57, 0x45, 0x42, 0x50,
];

void main() {
  late Directory tempDir;
  const service = ImageFileService(ApiConfig(maxUploadSizeBytes: 64));

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('visionassist_image_test_');
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  String writeFile(String name, List<int> bytes) {
    final file = File('${tempDir.path}${Platform.pathSeparator}$name')
      ..writeAsBytesSync(bytes);
    return file.path;
  }

  Matcher failsWith(String errorCode) {
    return throwsA(
      isA<RequestValidationException>().having(
        (exc) => exc.errorCode,
        'errorCode',
        errorCode,
      ),
    );
  }

  group('ImageFileService.prepare', () {
    for (final (name, bytes, mimeType) in [
      ('a.jpg', _jpeg, 'image/jpeg'),
      ('a.png', _png, 'image/png'),
      ('a.webp', _webp, 'image/webp'),
    ]) {
      test('accepts $mimeType', () async {
        final path = writeFile(name, bytes);
        final image = await service.prepare(
          path,
          source: ImageSourceType.gallery,
        );

        expect(image.filePath, path);
        expect(image.mimeType, mimeType);
        expect(image.sizeBytes, bytes.length);
        expect(image.source, ImageSourceType.gallery);
      });
    }

    test('uses file content when the extension is wrong', () async {
      final image = await service.prepare(
        writeFile('scaled_photo.heic', _jpeg),
        source: ImageSourceType.gallery,
      );

      expect(image.mimeType, 'image/jpeg');
      expect(image.fileName, 'scene.jpg');
    });

    test('rejects unsupported content with an image extension', () async {
      await expectLater(
        service.prepare(
          writeFile('fake.jpg', 'not an image'.codeUnits),
          source: ImageSourceType.gallery,
        ),
        failsWith('unsupported_media_type'),
      );
    });

    test('rejects missing, empty, and oversized files', () async {
      const source = ImageSourceType.gallery;
      await expectLater(
        service.prepare('${tempDir.path}/missing.jpg', source: source),
        failsWith('missing_file'),
      );
      await expectLater(
        service.prepare(writeFile('empty.jpg', []), source: source),
        failsWith('empty_file'),
      );
      await expectLater(
        service.prepare(
          writeFile('large.jpg', [..._jpeg, ...List.filled(64, 0)]),
          source: source,
        ),
        failsWith('payload_too_large'),
      );
    });
  });

  test('deleteCapture removes camera photos, not gallery images', () async {
    final photo = writeFile('photo.jpg', _jpeg);
    final selected = writeFile('selected.jpg', _jpeg);

    await service.deleteCapture(
      ImageInput(
        filePath: photo,
        fileName: 'scene.jpg',
        source: ImageSourceType.camera,
      ),
    );
    await service.deleteCapture(
      ImageInput(
        filePath: selected,
        fileName: 'scene.jpg',
        source: ImageSourceType.gallery,
      ),
    );

    expect(File(photo).existsSync(), isFalse);
    expect(File(selected).existsSync(), isTrue);
  });
}
