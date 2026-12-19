import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/analyze_response.dart';
import '../../../shared/models/image_input.dart';
import '../../settings/providers/settings_providers.dart';
import '../data/analysis_history_repository.dart';
import '../domain/analysis_history_entry.dart';

/// Provides bounded local storage for single-shot analysis history.
final analysisHistoryRepositoryProvider = Provider<AnalysisHistoryRepository>((
  ref,
) {
  return SharedPreferencesAnalysisHistoryRepository(
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

/// Reactive list of saved single-shot analysis entries (most recent first).
final analysisHistoryProvider =
    NotifierProvider<AnalysisHistoryController, List<AnalysisHistoryEntry>>(
      AnalysisHistoryController.new,
    );

/// Coordinates recording, deleting, and clearing bounded local analysis history.
class AnalysisHistoryController extends Notifier<List<AnalysisHistoryEntry>> {
  late AnalysisHistoryRepository _repository;
  int _nextSequence = 0;

  @override
  List<AnalysisHistoryEntry> build() {
    _repository = ref.watch(analysisHistoryRepositoryProvider);
    return _repository.loadSync();
  }

  /// Saves a completed single-shot analysis unless its overall status is error.
  Future<void> recordAnalysis({
    required ImageInput image,
    required AnalyzeResponse response,
    DateTime? createdAt,
  }) async {
    if (response.status == AnalyzeOverallStatus.error) {
      return;
    }

    final timestamp = (createdAt ?? DateTime.now()).toUtc();
    final id =
        '${timestamp.microsecondsSinceEpoch}-${_nextSequence++}-${response.requestId}';
    final entry = AnalysisHistoryEntry(
      id: id,
      createdAt: timestamp,
      source: image.source,
      imagePath: image.filePath,
      response: response,
    );

    final optimistic = <AnalysisHistoryEntry>[
      entry,
      for (final existing in state)
        if (existing.id != entry.id) existing,
    ];
    state = List<AnalysisHistoryEntry>.unmodifiable(
      optimistic.length > AnalysisHistoryRepository.defaultMaxEntries
          ? optimistic.sublist(0, AnalysisHistoryRepository.defaultMaxEntries)
          : optimistic,
    );

    final persisted = await _repository.saveEntry(entry);
    if (!ref.mounted) return;
    state = persisted;
  }

  /// Deletes a single entry by [id].
  Future<void> deleteEntry(String id) async {
    state = List<AnalysisHistoryEntry>.unmodifiable([
      for (final existing in state)
        if (existing.id != id) existing,
    ]);
    final persisted = await _repository.deleteEntry(id);
    if (!ref.mounted) return;
    state = persisted;
  }

  /// Removes all saved history entries.
  Future<void> clearAll() async {
    state = const <AnalysisHistoryEntry>[];
    final persisted = await _repository.clearAll();
    if (!ref.mounted) return;
    state = persisted;
  }
}
