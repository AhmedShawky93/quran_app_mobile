import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_playback_service.dart';

class AudioPlayerService implements AudioPlaybackService {
  final AudioPlayer _player = AudioPlayer();

  AudioPlayer get player => _player;

  /// Loads [url] and starts it. Returns false when it could not be loaded, so
  /// the caller can tell the reader instead of showing a silent player.
  ///
  /// `play()` only completes when the verse ends, so it is deliberately not
  /// awaited: the speed and repeat settings that follow must reach the player
  /// while the verse is still sounding.
  @override
  Future<bool> playUrl(String url) async {
    try {
      await _player.stop();
      await _player.setUrl(url);
    } catch (e) {
      debugPrint("AudioPlayerService error loading $url: $e");
      return false;
    }
    unawaited(_player.play().catchError((Object e) {
      debugPrint("AudioPlayerService error playing $url: $e");
    }));
    return true;
  }

  @override
  Future<void> play() async {
    try {
      await _player.play();
    } catch (e) {
      debugPrint("AudioPlayerService resume error: $e");
    }
  }

  @override
  Future<void> pause() async {
    await _player.pause();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _player.setSpeed(speed);
  }

  @override
  Future<void> setLoop(bool loop) async {
    await _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
  }

  @override
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  void dispose() {
    _player.dispose();
  }
}
