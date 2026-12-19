import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vision_assist_app/features/analysis/data/analysis_repository.dart';
import 'package:vision_assist_app/features/analysis/providers/analysis_providers.dart';
import 'package:vision_assist_app/features/history/data/analysis_history_repository.dart';
import 'package:vision_assist_app/features/history/domain/analysis_history_entry.dart';
import 'package:vision_assist_app/features/history/providers/analysis_history_providers.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_controller.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_providers.dart';
import 'package:vision_assist_app/features/settings/providers/settings_providers.dart';
import 'package:vision_assist_app/shared/models/analyze_response.dart';
import 'package:vision_assist_app/shared/models/health_response.dart';
import 'package:vision_assist_app/shared/models/image_input.dart';

import '../analysis/analysis_fixtures.dart';
import '../image_acquisition/fakes.dart';

class _RecordingRepository implements AnalysisRepository {
  _RecordingRepository(this.response);

  AnalyzeResponse response;

  @override
  Future<HealthResponse> checkHealth() => throw UnimplementedError();

  @override
  Future<AnalyzeResponse> analyzeImage(
    ImageInput input, {
    CancelToken? cancelToken,
  }) async => response;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
  });

  AnalysisHistoryEntry makeEntry(
    String id, {
    DateTime? createdAt,
    ImageSourceType source = ImageSourceType.gallery,
    String? imagePath = '/tmp/sample.jpg',
    AnalyzeResponse? response,
  }) {
    return AnalysisHistoryEntry(
      id: id,
      createdAt: createdAt ?? DateTime.utc(2026, 12, 20, 10, 30),
      source: source,
      imagePath: imagePath,
      response: response ?? parse(successJson()),
    );
  }

  group('AnalysisHistoryEntry', () {
    test('round-trips JSON cleanly and handles optional imagePath', () {
      final entry = makeEntry('entry-1', imagePath: null);
      final decoded = AnalysisHistoryEntry.fromJson(entry.toJson());
      expect(decoded, equals(entry));
      expect(decoded.imagePath, isNull);
      expect(decoded.sourceLabel, 'Gallery');
      expect(decoded.previewDescription, contains('An electric transit bus'));
    });

    test('rejects invalid id, timestamp, source, or response', () {
      final valid = makeEntry('entry-1').toJson();
      expect(
        () => AnalysisHistoryEntry.fromJson({...valid, 'id': '  '}),
        throwsFormatException,
      );
      expect(
        () => AnalysisHistoryEntry.fromJson({...valid, 'created_at': 'bad'}),
        throwsFormatException,
      );
      expect(
        () => AnalysisHistoryEntry.fromJson({...valid, 'source': 'unknown'}),
        throwsFormatException,
      );
      expect(
        () => AnalysisHistoryEntry.fromJson({...valid, 'response': 'bad'}),
        throwsFormatException,
      );
    });
  });

  group('SharedPreferencesAnalysisHistoryRepository', () {
    test(
      'persists entries newest-first, enforces FIFO cap, deletes, and clears',
      () async {
        final repo = SharedPreferencesAnalysisHistoryRepository(
          prefs: prefs,
          maxEntries: 3,
        );

        await repo.saveEntry(makeEntry('1'));
        await repo.saveEntry(makeEntry('2'));
        await repo.saveEntry(makeEntry('3'));
        final afterFourth = await repo.saveEntry(makeEntry('4'));

        expect(afterFourth.map((e) => e.id).toList(), ['4', '3', '2']);

        // Reloading from fresh repository instance reads persisted bounded history.
        final reloadedRepo = SharedPreferencesAnalysisHistoryRepository(
          prefs: prefs,
          maxEntries: 3,
        );
        expect(reloadedRepo.loadSync().map((e) => e.id).toList(), [
          '4',
          '3',
          '2',
        ]);

        final afterDelete = await reloadedRepo.deleteEntry('3');
        expect(afterDelete.map((e) => e.id).toList(), ['4', '2']);

        final afterClear = await reloadedRepo.clearAll();
        expect(afterClear, isEmpty);
        expect(reloadedRepo.loadSync(), isEmpty);
      },
    );

    test(
      'recovers safely from corrupted JSON and skips invalid items',
      () async {
        await prefs.setString(
          SharedPreferencesAnalysisHistoryRepository.storageKey,
          '{not valid json',
        );
        final repo = SharedPreferencesAnalysisHistoryRepository(prefs: prefs);
        expect(repo.loadSync(), isEmpty);

        final validJson = makeEntry('valid-1').toJson();
        await prefs.setString(
          SharedPreferencesAnalysisHistoryRepository.storageKey,
          jsonEncode([
            {'id': 'broken', 'created_at': 'bad-date'},
            'not-a-map',
            validJson,
          ]),
        );
        final entries = repo.loadSync();
        expect(entries, hasLength(1));
        expect(entries.single.id, 'valid-1');
      },
    );
  });

  group('ImageAcquisitionController history recording', () {
    test('records completed single-shot analyses and skips overall error responses', () async {
      final gallery = FakeGalleryGateway()..path = '/tmp/bus.jpg';
      final files = FakeImageFileService();
      final success = parse(successJson());
      final errorJson = successJson()..['status'] = 'error';
      final errorResponse = parse(errorJson);
      final repo = _RecordingRepository(success);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          galleryGatewayProvider.overrideWithValue(gallery),
          imageFileServiceProvider.overrideWithValue(files),
          analysisRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(imageAcquisitionProvider, (_, _) {});
      addTearDown(sub.close);

      final controller = container.read(imageAcquisitionProvider.notifier);
      await controller.pickFromGallery();
      await controller.submit();
      await Future<void>.delayed(Duration.zero);

      var history = container.read(analysisHistoryProvider);
      expect(history, hasLength(1));
      expect(history.single.source, ImageSourceType.gallery);
      expect(history.single.imagePath, '/tmp/bus.jpg');

      // Error overall status should NOT be saved into history.
      repo.response = errorResponse;
      await controller.pickFromGallery();
      await controller.submit();
      await Future<void>.delayed(Duration.zero);

      history = container.read(analysisHistoryProvider);
      expect(history, hasLength(1));

      // Persisted across a fresh container reading the same SharedPreferences.
      final nextContainer = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(nextContainer.dispose);
      expect(nextContainer.read(analysisHistoryProvider), hasLength(1));
    });
  });
}
