import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reciter_model.dart';

/// The reciter the reader chose for the whole app, kept on the device so every
/// new session starts with their voice.
class FavouriteReciterStore extends ChangeNotifier {
  FavouriteReciterStore._();

  static final FavouriteReciterStore instance = FavouriteReciterStore._();

  static const String storageKey = 'favourite_reciter_v1';

  int? _reciterId;
  bool _loaded = false;

  int? get reciterId => _reciterId;

  bool get isLoaded => _loaded;

  ReciterModel? get reciter {
    final id = _reciterId;
    if (id == null) return null;
    for (final reciter in ReciterModel.defaultReciters) {
      if (reciter.id == id) return reciter;
    }
    return null;
  }

  bool isFavourite(int id) => _reciterId == id;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _reciterId = prefs.getInt(storageKey);
    } catch (e) {
      debugPrint('FavouriteReciterStore could not load: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setFavourite(int id) async {
    await ensureLoaded();
    _reciterId = id;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(storageKey, id);
    } catch (e) {
      debugPrint('FavouriteReciterStore could not save: $e');
    }
  }

  Future<void> clear() async {
    await ensureLoaded();
    _reciterId = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(storageKey);
    } catch (e) {
      debugPrint('FavouriteReciterStore could not clear: $e');
    }
  }

  @visibleForTesting
  Future<void> debugReset() async {
    _reciterId = null;
    _loaded = false;
    notifyListeners();
  }
}
