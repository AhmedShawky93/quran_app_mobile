import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How many stars a child has earned on each verse, kept on the device.
///
/// A star is earned by listening to the verse, and a verse stops at five so the
/// count stays a small, satisfying number instead of a score.
class KidsProgressStore extends ChangeNotifier {
  KidsProgressStore._();

  static final KidsProgressStore instance = KidsProgressStore._();

  static const String storageKey = 'kids_progress_v1';
  static const int maxStars = 5;

  final Map<String, int> _stars = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  static String keyFor(int surahId, int verseNumber) => '$surahId:$verseNumber';

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((key, value) {
            final count = (value as num?)?.toInt();
            if (count != null && count > 0) _stars[key.toString()] = count;
          });
        }
      }
    } catch (e) {
      debugPrint('KidsProgressStore could not load: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  int starsFor(int surahId, int verseNumber) => _stars[keyFor(surahId, verseNumber)] ?? 0;

  int get totalStars => _stars.values.fold(0, (sum, value) => sum + value);

  /// One more listen on this verse, capped at [maxStars]. Returns the new count.
  Future<int> recordListen(int surahId, int verseNumber) async {
    await ensureLoaded();
    final key = keyFor(surahId, verseNumber);
    final next = ((_stars[key] ?? 0) + 1).clamp(0, maxStars);
    _stars[key] = next;
    notifyListeners();
    await _save();
    return next;
  }

  Future<void> reset() async {
    _stars.clear();
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, jsonEncode(_stars));
    } catch (e) {
      debugPrint('KidsProgressStore could not save: $e');
    }
  }

  @visibleForTesting
  Future<void> debugReset() async {
    _stars.clear();
    _loaded = false;
    notifyListeners();
  }
}
