import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A private reflection the reader wrote about one verse.
class TadabburNote {
  final int surahId;
  final int verseNumber;
  final String text;
  final DateTime updatedAt;

  const TadabburNote({
    required this.surahId,
    required this.verseNumber,
    required this.text,
    required this.updatedAt,
  });

  String get key => '$surahId:$verseNumber';

  Map<String, dynamic> toJson() => {
        'surahId': surahId,
        'verseNumber': verseNumber,
        'text': text,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TadabburNote.fromJson(Map<String, dynamic> json) => TadabburNote(
        surahId: (json['surahId'] as num?)?.toInt() ?? 0,
        verseNumber: (json['verseNumber'] as num?)?.toInt() ?? 0,
        text: json['text'] as String? ?? '',
        updatedAt:
            DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Notes keyed by verse, kept in shared preferences: one JSON map, so a note
/// is written with a single key and the whole set loads at once.
class TadabburNotesStore extends ChangeNotifier {
  TadabburNotesStore._();

  static final TadabburNotesStore instance = TadabburNotesStore._();

  static const String storageKey = 'tadabbur_notes_v1';

  final Map<String, TadabburNote> _notes = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  /// Notes newest first.
  List<TadabburNote> get notes {
    final list = _notes.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  TadabburNote? noteFor(int surahId, int verseNumber) =>
      _notes['$surahId:$verseNumber'];

  bool hasNote(int surahId, int verseNumber) =>
      _notes.containsKey('$surahId:$verseNumber');

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = json.decode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _notes[entry.key] = TadabburNote.fromJson(entry.value as Map<String, dynamic>);
        }
      }
    } catch (error) {
      debugPrint('TadabburNotesStore: starting empty ($error)');
    }
    notifyListeners();
  }

  Future<void> save(int surahId, int verseNumber, String text) async {
    await ensureLoaded();
    final trimmed = text.trim();
    final key = '$surahId:$verseNumber';
    if (trimmed.isEmpty) {
      await remove(surahId, verseNumber);
      return;
    }
    _notes[key] = TadabburNote(
      surahId: surahId,
      verseNumber: verseNumber,
      text: trimmed,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> remove(int surahId, int verseNumber) async {
    await ensureLoaded();
    if (_notes.remove('$surahId:$verseNumber') == null) return;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = {for (final note in _notes.values) note.key: note.toJson()};
      await prefs.setString(storageKey, json.encode(map));
    } catch (error) {
      debugPrint('TadabburNotesStore: could not save ($error)');
    }
  }

  @visibleForTesting
  Future<void> debugReset() async {
    _notes.clear();
    _loaded = false;
  }
}
