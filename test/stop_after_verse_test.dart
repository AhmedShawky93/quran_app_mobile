import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:quran_app_mobile/core/network/audio_playback_service.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/audio_player_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A sound engine whose end-of-verse event the test can send itself.
class _FakePlayer implements AudioPlaybackService {
  final List<String> requested = <String>[];
  final StreamController<PlayerState> states = StreamController<PlayerState>.broadcast();

  void finishVerse() => states.add(PlayerState(false, ProcessingState.completed));

  @override
  Future<bool> playUrl(String url) async {
    requested.add(url);
    return true;
  }

  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> setLoop(bool loop) async {}
  @override
  Stream<PlayerState> get playerStateStream => states.stream;
  @override
  Stream<Duration> get positionStream => const Stream<Duration>.empty();
  @override
  Stream<Duration?> get durationStream => const Stream<Duration?>.empty();
}

Future<void> _letItLand() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('a verse that ends stops the recitation when stop-after-verse is on', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);
    addTearDown(player.states.close);

    await cubit.playVerse(surahId: 1, verseNumber: 1);
    expect(player.requested, hasLength(1));

    cubit.toggleStopAfterVerse();
    expect(cubit.state.stopAfterVerse, isTrue);

    player.finishVerse();
    await _letItLand();

    // Nothing new was asked for, and the choice is spent after one verse.
    expect(player.requested, hasLength(1));
    expect(cubit.state.isPlaying, isFalse);
    expect(cubit.state.stopAfterVerse, isFalse);
  });

  test('without stop-after-verse a finished verse goes on to the next one', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);
    addTearDown(player.states.close);

    await cubit.playVerse(surahId: 1, verseNumber: 1);
    player.finishVerse();
    await _letItLand();

    expect(player.requested.length, greaterThan(1));
    expect(cubit.state.verseNumber, 2);
  });

  test('the toggle can be turned off again', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);
    addTearDown(player.states.close);

    cubit.toggleStopAfterVerse();
    cubit.toggleStopAfterVerse();
    expect(cubit.state.stopAfterVerse, isFalse);

    await cubit.playVerse(surahId: 1, verseNumber: 1);
    player.finishVerse();
    await _letItLand();

    expect(player.requested.length, greaterThan(1));
  });

  test('repeating a verse plays it the chosen number of times and then stops', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);
    addTearDown(player.states.close);

    await cubit.playVerse(surahId: 2, verseNumber: 255);
    await cubit.repeatCurrentVerse(3);
    expect(cubit.state.verseRepeats, 3);
    expect(player.requested, hasLength(2));

    // Each finished verse asks for the same one again until the count is done.
    player.finishVerse();
    await _letItLand();
    expect(player.requested, hasLength(3), reason: player.requested.join(' | '));
    expect(cubit.state.verseNumber, 255);

    player.finishVerse();
    await _letItLand();
    expect(player.requested, hasLength(4));

    player.finishVerse();
    await _letItLand();
    // Three passes done: nothing new, and the count is spent.
    expect(player.requested, hasLength(4));
    expect(cubit.state.isPlaying, isFalse);
    expect(cubit.state.verseRepeats, 0);
  });

  test('repeating the same verse does not run on to the next one', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);
    addTearDown(player.states.close);

    await cubit.playVerse(surahId: 1, verseNumber: 3);
    await cubit.repeatCurrentVerse(5);
    // Five passes over the verse, no more.
    for (var i = 0; i < 5; i++) {
      player.finishVerse();
      await _letItLand();
    }

    expect(cubit.state.verseNumber, 3);
    expect(cubit.state.verseRepeats, 0);
    expect(cubit.state.isPlaying, isFalse);
  });

  test('the repetition can be stopped early', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);
    addTearDown(player.states.close);

    await cubit.playVerse(surahId: 1, verseNumber: 3);
    await cubit.repeatCurrentVerse(7);
    cubit.stopRepeatingVerse();
    expect(cubit.state.verseRepeats, 0);

    player.finishVerse();
    await _letItLand();
    // Back to normal: the recitation moves on to the next verse.
    expect(cubit.state.verseNumber, 4);
  });
}
