import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/analysis_history_entry.dart';

/// Persistence boundary for bounded local single-shot analysis history.
abstract interface class AnalysisHistoryRepository {
  static const int defaultMaxEntries = 20;

  /// Synchronously reads saved entries (newest first), skipping corrupted items.
  List<AnalysisHistoryEntry> loadSync();

  /// Prepends [entry], evicts oldest items beyond retention capacity, and saves.
  Future<List<AnalysisHistoryEntry>> saveEntry(AnalysisHistoryEntry entry);

  /// Removes the entry with [id] and persists the updated list.
  Future<List<AnalysisHistoryEntry>> deleteEntry(String id);

  /// Removes all saved analysis history entries.
  Future<List<AnalysisHistoryEntry>> clearAll();
}

/// [AnalysisHistoryRepository] backed by bounded JSON storage in `shared_preferences`.
///
/// Falls back to a bounded in-memory list when [prefs] is `null` (e.g. in
/// widget tests that do not configure platform preferences).
class SharedPreferencesAnalysisHistoryRepository
    implements AnalysisHistoryRepository {
  SharedPreferencesAnalysisHistoryRepository({
    this._prefs,
    this.maxEntries = AnalysisHistoryRepository.defaultMaxEntries,
  }) : assert(maxEntries > 0, 'maxEntries must be positive');

  static const String storageKey = 'history.entries_v1';

  final SharedPreferences? _prefs;
  final int maxEntries;
  List<AnalysisHistoryEntry> _inMemoryFallback = const <AnalysisHistoryEntry>[];

  @override
  List<AnalysisHistoryEntry> loadSync() {
    final prefs = _prefs;
    if (prefs == null) {
      return _inMemoryFallback;
    }
    return _decodeEntries(prefs.getString(storageKey));
  }

  @override
  Future<List<AnalysisHistoryEntry>> saveEntry(
    AnalysisHistoryEntry entry,
  ) async {
    final current = loadSync();
    final updated = <AnalysisHistoryEntry>[
      entry,
      for (final existing in current)
        if (existing.id != entry.id) existing,
    ];
    final bounded = updated.length > maxEntries
        ? updated.sublist(0, maxEntries)
        : updated;
    await _persist(bounded);
    return List<AnalysisHistoryEntry>.unmodifiable(bounded);
  }

  @override
  Future<List<AnalysisHistoryEntry>> deleteEntry(String id) async {
    final current = loadSync();
    final updated = <AnalysisHistoryEntry>[
      for (final entry in current)
        if (entry.id != id) entry,
    ];
    await _persist(updated);
    return List<AnalysisHistoryEntry>.unmodifiable(updated);
  }

  @override
  Future<List<AnalysisHistoryEntry>> clearAll() async {
    final prefs = _prefs;
    if (prefs == null) {
      _inMemoryFallback = const <AnalysisHistoryEntry>[];
      return _inMemoryFallback;
    }
    await prefs.remove(storageKey);
    return const <AnalysisHistoryEntry>[];
  }

  List<AnalysisHistoryEntry> _decodeEntries(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const <AnalysisHistoryEntry>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) {
        return const <AnalysisHistoryEntry>[];
      }
      final entries = <AnalysisHistoryEntry>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        try {
          entries.add(AnalysisHistoryEntry.fromJson(item));
        } catch (_) {
          // Skip corrupted record instead of discarding valid history.
        }
      }
      final bounded = entries.length > maxEntries
          ? entries.sublist(0, maxEntries)
          : entries;
      return List<AnalysisHistoryEntry>.unmodifiable(bounded);
    } catch (_) {
      return const <AnalysisHistoryEntry>[];
    }
  }

  Future<void> _persist(List<AnalysisHistoryEntry> entries) async {
    final prefs = _prefs;
    if (prefs == null) {
      _inMemoryFallback = List<AnalysisHistoryEntry>.unmodifiable(entries);
      return;
    }
    final payload = jsonEncode([for (final entry in entries) entry.toJson()]);
    await prefs.setString(storageKey, payload);
  }
}
