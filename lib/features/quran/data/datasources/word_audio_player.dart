import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Plays a verse one word at a time and says which word is sounding now, so the
/// reader can see the word they are hearing.
///
/// The words are separate clips on the CDN, so they are played in order: each
/// clip finishing moves the pointer to the next word. That keeps the highlight
/// exact instead of guessed from a timeline.
abstract class WordAudioController extends ChangeNotifier {
  /// 0-based index of the word being played, or -1 when nothing is playing.
  int get currentIndex;

  bool get isPlaying;

  bool get repeat;

  /// Plays [urls] from [startIndex]. With [repeat], the verse starts again when
  /// the last word ends.
  Future<void> start(List<String> urls, {int startIndex = 0});

  Future<void> toggle();

  Future<void> setRepeat(bool value);

  Future<void> stop();
}

class JustAudioWordPlayer extends WordAudioController {
  JustAudioWordPlayer({AudioPlayer? player}) : _player = player ?? AudioPlayer() {
    _subscription = _player.playerStateStream.listen((playerState) {
      if (playerState.processingState == ProcessingState.completed) {
        _onWordFinished();
        return;
      }
      _playing = playerState.playing;
      notifyListeners();
    });
  }

  final AudioPlayer _player;
  StreamSubscription<PlayerState>? _subscription;

  List<String> _urls = const [];
  int _index = -1;
  bool _playing = false;
  bool _repeat = false;
  bool _advancing = false;
  bool _disposed = false;

  @override
  int get currentIndex => _index;

  @override
  bool get isPlaying => _playing;

  @override
  bool get repeat => _repeat;

  @override
  Future<void> start(List<String> urls, {int startIndex = 0}) async {
    if (urls.isEmpty) return;
    _urls = urls;
    final start = startIndex.clamp(0, urls.length - 1);
    await _playAt(start);
  }

  Future<void> _playAt(int index) async {
    if (_disposed || index < 0 || index >= _urls.length) return;
    _index = index;
    _playing = true;
    notifyListeners();
    try {
      await _player.setUrl(_urls[index]);
      await _player.play();
    } catch (e) {
      // A missing clip should not freeze the reader on one word.
      debugPrint('WordAudioPlayer could not play ${_urls[index]}: $e');
      await _next();
    }
  }

  Future<void> _onWordFinished() async {
    if (_advancing || _disposed) return;
    _advancing = true;
    try {
      await _next();
    } finally {
      _advancing = false;
    }
  }

  Future<void> _next() async {
    if (_disposed) return;
    if (_index + 1 < _urls.length) {
      await _playAt(_index + 1);
      return;
    }
    if (_repeat && _urls.isNotEmpty) {
      await _playAt(0);
      return;
    }
    _playing = false;
    _index = -1;
    notifyListeners();
  }

  @override
  Future<void> toggle() async {
    if (_playing) {
      await _player.pause();
      _playing = false;
      notifyListeners();
      return;
    }
    if (_index >= 0 && _index < _urls.length) {
      await _player.play();
      _playing = true;
      notifyListeners();
      return;
    }
    if (_urls.isNotEmpty) await _playAt(0);
  }

  @override
  Future<void> setRepeat(bool value) async {
    _repeat = value;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _urls = const [];
    _index = -1;
    _playing = false;
    if (!_disposed) notifyListeners();
    try {
      await _player.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _player.dispose();
    super.dispose();
  }
}

WordAudioController? _shared;

/// The player the word-by-word sheet uses when nothing else is passed in.
/// Built on first use, so nothing touches the audio platform until then.
WordAudioController get wordAudioPlayer => _shared ??= JustAudioWordPlayer();
