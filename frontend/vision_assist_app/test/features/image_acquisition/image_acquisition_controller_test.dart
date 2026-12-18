import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/core/errors/api_exceptions.dart';
import 'package:vision_assist_app/features/analysis/providers/analysis_providers.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/data/gallery_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_controller.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_providers.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_state.dart';
import 'package:vision_assist_app/shared/models/analyze_response.dart';
import 'package:vision_assist_app/shared/models/image_input.dart';

import 'fakes.dart';

void main() {
  late FakeCameraGateway camera;
  late FakeGalleryGateway gallery;
  late FakeImageFileService files;
  late FakeAnalysisRepository repository;
  late ProviderContainer container;
  late ImageAcquisitionController controller;

  setUp(() {
    camera = FakeCameraGateway();
    gallery = FakeGalleryGateway();
    files = FakeImageFileService();
    repository = FakeAnalysisRepository();
    container = ProviderContainer(
      overrides: [
        cameraGatewayProvider.overrideWithValue(camera),
        galleryGatewayProvider.overrideWithValue(gallery),
        imageFileServiceProvider.overrideWithValue(files),
        analysisRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(imageAcquisitionProvider, (_, _) {});
    controller = container.read(imageAcquisitionProvider.notifier);
  });

  ImageAcquisitionState state() => container.read(imageAcquisitionProvider);

  group('camera', () {
    test('opens, captures a photo, and releases the camera', () async {
      await controller.start(ImageSourceType.camera);
      expect(state(), isA<CameraReady>());
      expect(camera.lastOpenedQuality, CameraQuality.high);

      await controller.capture();
      final ready = state() as ImageReady;
      expect(ready.image.source, ImageSourceType.camera);
      expect(camera.sessions.single.disposeCount, 1);
    });

    test('deletes raw capture when validation rejects captured file', () async {
      await controller.startCamera();
      files.error = const RequestValidationException(
        errorCode: 'empty_file',
        message: 'Empty photo.',
      );

      await controller.capture();

      expect(state(), isA<AcquisitionFailure>());
      expect(files.deletedPaths, ['/fake/photo.jpg']);
    });

    for (final access in [CameraAccess.denied, CameraAccess.blocked]) {
      test('reports ${access.name} access without opening', () async {
        camera.access = access;
        await controller.startCamera();

        expect((state() as AcquisitionFailure).access, access);
        expect(camera.sessions, isEmpty);
      });
    }

    test('reports initialization and capture failures', () async {
      camera.openError = const CameraGatewayException('Camera is busy.');
      await controller.startCamera();
      expect((state() as AcquisitionFailure).message, 'Camera is busy.');

      camera.openError = null;
      await controller.startCamera();
      camera.sessions.single.captureError = const CameraGatewayException(
        'Capture failed.',
      );
      await controller.capture();
      expect((state() as AcquisitionFailure).message, 'Capture failed.');
      expect(camera.sessions.single.disposeCount, 1);
    });

    test('retake deletes the previous photo and reopens the camera', () async {
      await controller.startCamera();
      await controller.capture();
      await controller.startCamera();

      expect(files.deletedPaths, ['/fake/photo.jpg']);
      expect(state(), isA<CameraReady>());
      expect(camera.sessions, hasLength(2));
    });

    test('releases the camera in the background and reopens it', () async {
      await controller.startCamera();
      await controller.suspend();
      expect(camera.sessions.single.disposeCount, 1);
      expect(state(), isA<AcquisitionLoading>());

      await controller.resume();
      expect(state(), isA<CameraReady>());
      expect(camera.sessions, hasLength(2));
    });

    test('opens after access is allowed in system settings', () async {
      camera.access = CameraAccess.blocked;
      await controller.startCamera();
      await controller.openSettings();
      expect(camera.settingsOpened, 1);

      await controller.suspend();
      camera.access = CameraAccess.granted;
      await controller.resume();
      expect(state(), isA<CameraReady>());
    });

    test('releases the camera when the screen closes', () async {
      await controller.startCamera();
      container.dispose();
      expect(camera.sessions.single.disposeCount, 1);
    });

    test('releases a camera that opens after the screen closes', () async {
      camera.openGate = Completer<void>();
      final opening = controller.startCamera();
      await pumpEventQueue();
      container.dispose();
      camera.openGate!.complete();
      await opening;

      expect(camera.sessions.single.disposeCount, 1);
    });
  });

  group('gallery', () {
    test('selects an image', () async {
      await controller.start(ImageSourceType.gallery);
      final ready = state() as ImageReady;
      expect(ready.image.filePath, '/fake/gallery.png');
      expect(ready.image.source, ImageSourceType.gallery);
    });

    test('cancelling leaves no image selected', () async {
      gallery.path = null;
      await controller.pickFromGallery();
      expect(state(), isA<NoImageSelected>());
    });

    test('reports gallery and validation failures', () async {
      gallery.error = const GalleryGatewayException('Access is off.');
      await controller.pickFromGallery();
      expect((state() as AcquisitionFailure).message, 'Access is off.');

      gallery.error = null;
      files.error = const RequestValidationException(
        errorCode: 'unsupported_media_type',
        message: 'Unsupported.',
      );
      await controller.pickFromGallery();
      expect((state() as AcquisitionFailure).message, 'Unsupported.');
    });

    test('keeps the current photo until a replacement is valid', () async {
      await controller.startCamera();
      await controller.capture();

      gallery.path = null;
      await controller.pickFromGallery();
      expect((state() as ImageReady).image.filePath, '/fake/photo.jpg');

      gallery
        ..path = '/fake/gallery.png'
        ..error = const GalleryGatewayException('Failed.');
      await controller.pickFromGallery();
      final failed = state() as ImageReady;
      expect(failed.image.filePath, '/fake/photo.jpg');
      expect(failed.error?.canAnalyze, isTrue);
      expect(files.deletedPaths, isEmpty);

      gallery.error = null;
      await controller.pickFromGallery();
      expect((state() as ImageReady).image.filePath, '/fake/gallery.png');
      expect(files.deletedPaths, ['/fake/photo.jpg']);
    });
  });

  test('discard removes the image and deletes a captured photo', () async {
    await controller.startCamera();
    await controller.capture();
    await controller.discard();

    expect(state(), isA<NoImageSelected>());
    expect(files.deletedPaths, ['/fake/photo.jpg']);
  });

  group('submission', () {
    test('sends the image through the shared repository once', () async {
      await controller.pickFromGallery();
      repository.gate = Completer<void>();
      final first = controller.submit();
      final second = controller.submit();
      expect(state(), isA<SubmittingImage>());

      repository.gate!.complete();
      await Future.wait([first, second]);
      expect(repository.submitted, hasLength(1));
      expect(state(), isA<AnalysisComplete>());
    });

    test('keeps the image and allows a retry after an API failure', () async {
      await controller.pickFromGallery();
      repository.error = const NetworkConnectionException();
      await controller.submit();

      final failed = state() as ImageReady;
      expect(
        failed.error?.message,
        'Unable to connect to the VisionAssist server.',
      );
      expect(failed.error?.canResubmit, isTrue);

      repository.error = null;
      await controller.submit();
      expect(state(), isA<AnalysisComplete>());
    });

    test('includes the server wait time when the service is busy', () async {
      await controller.pickFromGallery();
      repository.error = const HttpApiException(
        statusCode: 503,
        errorCode: 'service_busy',
        message: 'Busy.',
        retryAfter: Duration(seconds: 5),
      );
      await controller.submit();

      final error = (state() as ImageReady).error;
      expect(error?.message, contains('Wait about 5 seconds'));
      expect(error?.canResubmit, isTrue);
    });

    test('allows retrying HTTP 408 request timeouts', () async {
      await controller.pickFromGallery();
      repository.error = const HttpApiException(
        statusCode: 408,
        errorCode: 'request_timeout',
        message: 'Timed out.',
      );
      await controller.submit();

      final error = (state() as ImageReady).error;
      expect(error?.canResubmit, isTrue);
    });

    test('does not offer to resend an image the server rejected', () async {
      await controller.pickFromGallery();
      repository.error = const HttpApiException(
        statusCode: 400,
        errorCode: 'invalid_image',
        message: 'Uploaded file is corrupted or not a valid image.',
      );
      await controller.submit();

      final error = (state() as ImageReady).error;
      expect(error?.canResubmit, isFalse);
      expect(error?.canAnalyze, isFalse);
    });

    test('treats an error status in a 200 response as a failure', () async {
      await controller.pickFromGallery();
      repository.response = analyzeResponse(status: AnalyzeOverallStatus.error);
      await controller.submit();
      expect((state() as ImageReady).error?.canResubmit, isTrue);
    });

    test('ignores a response that arrives after the screen closes', () async {
      await controller.pickFromGallery();
      repository.gate = Completer<void>();
      final submission = controller.submit();
      container.dispose();
      repository.gate!.complete();
      await expectLater(submission, completes);
    });
  });
}
