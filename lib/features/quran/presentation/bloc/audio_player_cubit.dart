import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../core/network/audio_playback_service.dart';
import '../../data/datasources/favourite_reciter_store.dart';
import '../../data/datasources/playback_preferences_store.dart';
import '../../data/datasources/quran_local_data_source.dart';
import '../../data/models/reciter_model.dart';
import '../../domain/entities/recitation_range.dart';
import '../../domain/entities/sleep_timer.dart';
import 'audio_player_state.dart';

class AudioPlayerCubit extends Cubit<AudioPlayerState> {
  /// What the reader is told when a recitation will not load.
  static const String playbackErrorMessage =
      'تعذر تشغيل التلاوة. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.';

  final AudioPlaybackService _audioService;
  final QuranLocalDataSource? _localDataSource;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  bool _isTransitioning = false;
  RecitationRange? _range;

  /// The last address the player was asked for, so a failed recitation can be
  /// asked for again.
  String? _lastUrl;

  /// The stretch being recited with repeats, if one is running.
  RecitationRange? get activeRange => _range;

  static const List<int> surahVerseOffsets = [
    0, 0, 7, 293, 493, 669, 789, 954, 1160, 1235, 1364, 1473, 1596, 1707, 1750, 1802,
    1901, 2029, 2140, 2250, 2348, 2483, 2595, 2673, 2791, 2855, 2932, 3159, 3252, 3340,
    3409, 3469, 3503, 3533, 3606, 3660, 3705, 3788, 3970, 4058, 4133, 4218, 4272, 4325,
    4414, 4473, 4510, 4545, 4583, 4612, 4630, 4675, 4735, 4784, 4846, 4901, 4979, 5075,
    5104, 5126, 5150, 5163, 5177, 5188, 5199, 5217, 5229, 5241, 5271, 5323, 5375, 5419,
    5447, 5475, 5495, 5551, 5591, 5622, 5672, 5712, 5758, 5800, 5829, 5848, 5884, 5909,
    5931, 5948, 5967, 5993, 6023, 6043, 6058, 6079, 6090, 6098, 6106, 6125, 6130, 6138,
    6146, 6157, 6168, 6176, 6179, 6188, 6193, 6197, 6204, 6207, 6213, 6216, 6221, 6225, 6230,
  ];

  AudioPlayerCubit(this._audioService, [this._localDataSource]) : super(const AudioPlayerState()) {
    _initStreams();
    _restoreFavouriteReciter();
    _restorePlaybackPreferences();
  }

  final SleepTimer _sleepTimer = SleepTimer();
  Timer? _sleepTicker;

  SleepTimer get sleepTimer => _sleepTimer;

  /// True once the reader has set speed or repeat himself, so a slow restore
  /// cannot overwrite his choice with the saved one.
  bool _preferencesChosen = false;

  /// The speed and repeat choice of the last session.
  Future<void> _restorePlaybackPreferences() async {
    final store = PlaybackPreferencesStore.instance;
    await store.ensureLoaded();
    if (isClosed || _preferencesChosen) return;
    emit(state.copyWith(speed: store.speed, isRepeating: store.repeat));
    await _audioService.setSpeed(store.speed);
    await _audioService.setLoop(store.repeat);
  }

  /// Starts the sleep timer; the recitation pauses when it runs out.
  void startSleepTimer(Duration duration) {
    _sleepTimer.start(duration);
    _sleepTicker?.cancel();
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final expired = _sleepTimer.tick();
      if (isClosed) {
        timer.cancel();
        return;
      }
      emit(state.copyWith(sleepMinutesLeft: _sleepTimer.minutesLeft));
      if (expired) {
        timer.cancel();
        _audioService.pause();
        emit(state.copyWith(isPlaying: false, sleepMinutesLeft: 0));
      }
    });
    emit(state.copyWith(sleepMinutesLeft: _sleepTimer.minutesLeft));
  }

  void cancelSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTimer.cancel();
    emit(state.copyWith(sleepMinutesLeft: 0));
  }

  /// The reader's chosen reciter, kept for every new session.
  Future<void> _restoreFavouriteReciter() async {
    final store = FavouriteReciterStore.instance;
    await store.ensureLoaded();
    final favourite = store.reciter;
    if (favourite == null || isClosed) return;
    emit(state.copyWith(currentReciter: favourite));
  }

  int getGlobalVerseId(int surahId, int verseNumber) {
    if (surahId >= 1 && surahId < surahVerseOffsets.length) {
      return surahVerseOffsets[surahId] + verseNumber;
    }
    return verseNumber;
  }

  int getTotalVerses(int surahId) {
    if (surahId < 1 || surahId > 114) return 7;
    if (surahId < 114) {
      return surahVerseOffsets[surahId + 1] - surahVerseOffsets[surahId];
    }
    return 6236 - surahVerseOffsets[114];
  }

  void _initStreams() {
    _playerStateSubscription = _audioService.playerStateStream.listen((playerState) {
      final isPlaying = playerState.playing && playerState.processingState != ProcessingState.completed;
      emit(state.copyWith(isPlaying: isPlaying));

      if (playerState.processingState == ProcessingState.completed && !state.isRepeating) {
        if (state.stopAfterVerse) {
          // The reader asked to stop at the end of this verse.
          _range = null;
          emit(state.copyWith(isPlaying: false, stopAfterVerse: false));
        } else {
          _advance();
        }
      }
    });

    _positionSubscription = _audioService.positionStream.listen((position) {
      emit(state.copyWith(position: position));
    });

    _durationSubscription = _audioService.durationStream.listen((duration) {
      if (duration != null) {
        emit(state.copyWith(duration: duration));
      }
    });
  }

  /// Starts a stretch of verses with the repeats it was given.
  Future<void> startRange(RecitationRange range, {ReciterModel? reciter}) async {
    _range = range;
    await _playVerseInRange(range.surahId, range.currentVerse, reciter: reciter);
  }

  /// Called when a verse finishes: the range decides what comes next, and a
  /// finished range stops instead of running on through the surah.
  Future<void> _advance() async {
    final range = _range;
    if (range == null) {
      await playNextVerse();
      return;
    }
    final nextVerse = range.next();
    if (nextVerse == null) {
      _range = null;
      emit(state.copyWith(isPlaying: false, verseRepeats: 0));
      return;
    }
    await _playVerseInRange(range.surahId, nextVerse);
  }

  Future<void> _playVerseInRange(int surahId, int verseNumber, {ReciterModel? reciter}) async {
    var surahName = state.surahName;
    var verseText = 'الآية $verseNumber';
    if (_localDataSource != null) {
      try {
        final surahs = await _localDataSource.getSurahs();
        final surah = surahs.firstWhere((s) => s.id == surahId, orElse: () => surahs.first);
        surahName = 'سورة ${surah.nameAr}';
        final verses = await _localDataSource.getSurahVerses(surahId);
        final verse = verses.firstWhere(
          (v) => v.verseNumber == verseNumber,
          orElse: () => verses.first,
        );
        verseText = verse.textUthmani;
      } catch (_) {}
    }
    await playVerse(
      surahId: surahId,
      verseNumber: verseNumber,
      surahName: surahName,
      verseText: verseText,
      reciter: reciter,
      keepRange: true,
    );
  }

  Future<void> playVerse({
    required int surahId,
    required int verseNumber,
    int? verseId,
    String? surahName,
    String? verseText,
    ReciterModel? reciter,
    bool keepRange = false,
  }) async {
    if (!keepRange) _range = null;
    final activeReciter = reciter ?? state.currentReciter;
    final globalId = getGlobalVerseId(surahId, verseNumber);
    final url = activeReciter.getAudioUrl(globalId);

    _lastUrl = url;

    emit(state.copyWith(
      currentReciter: activeReciter,
      surahId: surahId,
      verseNumber: verseNumber,
      surahName: surahName ?? state.surahName,
      verseText: verseText ?? state.verseText,
      isMiniPlayerVisible: true,
      isPlaying: true,
      clearPlaybackError: true,
    ));

    await _startPlayback(url);
  }

  /// Asks the player for the same verse again after it would not start.
  Future<void> retryPlayback() async {
    final url = _lastUrl;
    if (url == null) return;
    emit(state.copyWith(isPlaying: true, clearPlaybackError: true));
    await _startPlayback(url);
  }

  /// Starts [url] and tells the truth about it: a verse that would not load is
  /// not left looking like it is playing.
  Future<void> _startPlayback(String url) async {
    final started = await _audioService.playUrl(url);
    if (isClosed) return;
    if (!started) {
      emit(state.copyWith(isPlaying: false, playbackError: playbackErrorMessage));
      return;
    }
    await _audioService.setSpeed(state.speed);
    await _audioService.setLoop(state.isRepeating);
  }

  Future<void> playNextVerse() async {
    if (_isTransitioning) return;
    _isTransitioning = true;
    try {
      final curSurah = state.surahId;
      final curVerse = state.verseNumber;
      final totalVerses = getTotalVerses(curSurah);

      int nextSurahId = curSurah;
      int nextVerseNum = curVerse + 1;

      if (nextVerseNum > totalVerses) {
        if (nextSurahId < 114) {
          nextSurahId++;
          nextVerseNum = 1;
        } else {
          // Reached end of Quran
          emit(state.copyWith(isPlaying: false));
          return;
        }
      }

      String nextSurahName = state.surahName;
      String nextVerseText = 'الآية $nextVerseNum';

      if (_localDataSource != null) {
        try {
          final surahs = await _localDataSource.getSurahs();
          final surah = surahs.firstWhere((s) => s.id == nextSurahId, orElse: () => surahs.first);
          nextSurahName = 'سورة ${surah.nameAr}';

          final verses = await _localDataSource.getSurahVerses(nextSurahId);
          final verse = verses.firstWhere(
            (v) => v.verseNumber == nextVerseNum,
            orElse: () => verses.first,
          );
          nextVerseText = verse.textUthmani;
        } catch (_) {}
      }

      await playVerse(
        surahId: nextSurahId,
        verseNumber: nextVerseNum,
        surahName: nextSurahName,
        verseText: nextVerseText,
      );
    } finally {
      _isTransitioning = false;
    }
  }

  Future<void> playPreviousVerse() async {
    if (_isTransitioning) return;
    _isTransitioning = true;
    try {
      final curSurah = state.surahId;
      final curVerse = state.verseNumber;

      int prevSurahId = curSurah;
      int prevVerseNum = curVerse - 1;

      if (prevVerseNum < 1) {
        if (prevSurahId > 1) {
          prevSurahId--;
          prevVerseNum = getTotalVerses(prevSurahId);
        } else {
          return;
        }
      }

      String prevSurahName = state.surahName;
      String prevVerseText = 'الآية $prevVerseNum';

      if (_localDataSource != null) {
        try {
          final surahs = await _localDataSource.getSurahs();
          final surah = surahs.firstWhere((s) => s.id == prevSurahId, orElse: () => surahs.first);
          prevSurahName = 'سورة ${surah.nameAr}';

          final verses = await _localDataSource.getSurahVerses(prevSurahId);
          final verse = verses.firstWhere(
            (v) => v.verseNumber == prevVerseNum,
            orElse: () => verses.first,
          );
          prevVerseText = verse.textUthmani;
        } catch (_) {}
      }

      await playVerse(
        surahId: prevSurahId,
        verseNumber: prevVerseNum,
        surahName: prevSurahName,
        verseText: prevVerseText,
      );
    } finally {
      _isTransitioning = false;
    }
  }

  Future<void> togglePlayPause() async {
    if (state.isPlaying) {
      await _audioService.pause();
    } else {
      await _audioService.play();
    }
  }

  Future<void> seek(Duration position) async {
    await _audioService.seek(position);
  }

  Future<void> changeSpeed(double speed) async {
    _preferencesChosen = true;
    emit(state.copyWith(speed: speed));
    await _audioService.setSpeed(speed);
    PlaybackPreferencesStore.instance.setSpeed(speed);
  }

  /// Plays the verse that is playing now [times] times, then stops. This is the
  /// same queue the ranges use, with a stretch of one verse.
  Future<void> repeatCurrentVerse(int times) async {
    final count = times < 1 ? 1 : times;
    emit(state.copyWith(verseRepeats: count));
    await startRange(RecitationRange(
      surahId: state.surahId,
      fromVerse: state.verseNumber,
      toVerse: state.verseNumber,
      repeatEach: count,
    ));
  }

  /// Stops the repetition of the current verse.
  void stopRepeatingVerse() {
    if (_range != null && _range!.verseCount == 1) _range = null;
    emit(state.copyWith(verseRepeats: 0));
  }

  /// Stops the recitation when the verse that is playing ends, instead of
  /// running on to the next one.
  void toggleStopAfterVerse() {
    emit(state.copyWith(stopAfterVerse: !state.stopAfterVerse));
  }

  Future<void> toggleRepeat() async {
    _preferencesChosen = true;
    final newRepeat = !state.isRepeating;
    emit(state.copyWith(isRepeating: newRepeat));
    PlaybackPreferencesStore.instance.setRepeat(newRepeat);
    await _audioService.setLoop(newRepeat);
  }

  void setReciter(ReciterModel reciter) {
    emit(state.copyWith(currentReciter: reciter));
    FavouriteReciterStore.instance.setFavourite(reciter.id);
  }

  void dismissMiniPlayer() {
    _audioService.stop();
    emit(state.copyWith(isMiniPlayerVisible: false, isPlaying: false));
  }

  @override
  Future<void> close() {
    _sleepTicker?.cancel();
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    return super.close();
  }
}
