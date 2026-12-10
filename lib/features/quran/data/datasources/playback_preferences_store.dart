import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The listening habits that should survive a restart: the recitation speed and
/// whether the verse repeats. Nobody wants to set them again every session.
class PlaybackPreferencesStore extends ChangeNotifier {
  PlaybackPreferencesStore._();

  static final PlaybackPreferencesStore instance = PlaybackPreferencesStore._();

  static const String speedKey = 'playback_speed_v1';
  static const String repeatKey = 'playback_repeat_v1';

  static const List<double> allowedSpeeds = [0.75, 1.0, 1.25, 1.5];

  double _speed = 1.0;
  bool _repeat = false;
  bool _loaded = false;

  double get speed => _speed;

  bool get repeat => _repeat;

  bool get isLoaded => _loaded;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final speed = prefs.getDouble(speedKey);
      if (speed != null && allowedSpeeds.contains(speed)) _speed = speed;
      _repeat = prefs.getBool(repeatKey) ?? false;
    } catch (e) {
      debugPrint('PlaybackPreferencesStore could not load: $e');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setSpeed(double speed) async {
    await ensureLoaded();
    if (!allowedSpeeds.contains(speed) || speed == _speed) return;
    _speed = speed;
    notifyListeners();
    await _write((prefs) => prefs.setDouble(speedKey, speed));
  }

  Future<void> setRepeat(bool value) async {
    await ensureLoaded();
    if (value == _repeat) return;
    _repeat = value;
    notifyListeners();
    await _write((prefs) => prefs.setBool(repeatKey, value));
  }

  Future<void> _write(Future<bool> Function(SharedPreferences prefs) action) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await action(prefs);
    } catch (e) {
      debugPrint('PlaybackPreferencesStore could not save: $e');
    }
  }

  @visibleForTesting
  Future<void> debugReset() async {
    _speed = 1.0;
    _repeat = false;
    _loaded = false;
    notifyListeners();
  }
}
