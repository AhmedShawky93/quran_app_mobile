import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:quran_app_mobile/core/network/audio_playback_service.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/audio_player_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/widgets/mini_audio_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A sound engine that can be told to refuse, so the failure path is exercised
/// without a device or a network.
class _FakePlayer implements AudioPlaybackService {
  _FakePlayer({this.refuses = false});

  bool refuses;
  final List<String> requested = <String>[];
  double? speed;
  bool? loop;

  @override
  Future<bool> playUrl(String url) async {
    requested.add(url);
    return !refuses;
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
  Future<void> setSpeed(double speed) async => this.speed = speed;
  @override
  Future<void> setLoop(bool loop) async => this.loop = loop;

  final StreamController<PlayerState> states = StreamController<PlayerState>.broadcast();

  @override
  Stream<PlayerState> get playerStateStream => states.stream;
  @override
  Stream<Duration> get positionStream => const Stream<Duration>.empty();
  @override
  Stream<Duration?> get durationStream => const Stream<Duration?>.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('a recitation that will not load says so instead of looking like it plays', () async {
    final player = _FakePlayer(refuses: true);
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);

    await cubit.playVerse(surahId: 2, verseNumber: 255);

    expect(player.requested, hasLength(1));
    expect(cubit.state.isPlaying, isFalse);
    expect(cubit.state.playbackError, AudioPlayerCubit.playbackErrorMessage);
  });

  test('retrying asks for the same verse again and clears the message', () async {
    final player = _FakePlayer(refuses: true);
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);

    await cubit.playVerse(surahId: 2, verseNumber: 255);
    expect(cubit.state.playbackError, isNotNull);

    player.refuses = false;
    await cubit.retryPlayback();

    expect(player.requested, hasLength(2));
    expect(player.requested[1], player.requested[0]);
    expect(cubit.state.isPlaying, isTrue);
    expect(cubit.state.playbackError, isNull);
  });

  test('speed and repeat reach the player as soon as the verse starts', () async {
    final player = _FakePlayer();
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);

    await cubit.changeSpeed(1.5);
    await cubit.toggleRepeat();
    await cubit.playVerse(surahId: 1, verseNumber: 1);

    expect(cubit.state.playbackError, isNull);
    expect(player.speed, 1.5);
    expect(player.loop, isTrue);
  });

  test('a successful verse clears a message from the one before', () async {
    final player = _FakePlayer(refuses: true);
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);

    await cubit.playVerse(surahId: 1, verseNumber: 1);
    expect(cubit.state.playbackError, isNotNull);

    player.refuses = false;
    await cubit.playVerse(surahId: 1, verseNumber: 2);
    expect(cubit.state.playbackError, isNull);
    expect(cubit.state.isPlaying, isTrue);
  });

  testWidgets('the mini player shows why it is silent and retries from its button', (tester) async {
    final player = _FakePlayer(refuses: true);
    final cubit = AudioPlayerCubit(player);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<AudioPlayerCubit>.value(
        value: cubit,
        child: const MaterialApp(home: Scaffold(body: MiniAudioPlayer())),
      ),
    );

    await cubit.playVerse(surahId: 1, verseNumber: 1);
    await tester.pump();

    expect(find.text(AudioPlayerCubit.playbackErrorMessage), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

    player.refuses = false;
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();

    expect(player.requested, hasLength(2));
    expect(cubit.state.playbackError, isNull);
    expect(find.byIcon(Icons.pause_circle_filled), findsOneWidget);
  });
}
