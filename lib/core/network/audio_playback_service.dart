import 'package:just_audio/just_audio.dart';

/// What the app needs from a sound engine.
///
/// [AudioPlayerService] is the real one; tests pass a fake so a recitation that
/// will not start can be exercised without a device.
abstract class AudioPlaybackService {
  /// Starts [url]. Returns false when the sound could not be loaded at all
  /// (no connection, address gone), which is what the reader is told about.
  Future<bool> playUrl(String url);

  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
  Future<void> setLoop(bool loop);

  Stream<PlayerState> get playerStateStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
}
