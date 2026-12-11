import 'package:equatable/equatable.dart';
import '../../data/models/reciter_model.dart';

class AudioPlayerState extends Equatable {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final ReciterModel currentReciter;
  final String surahName;
  final int surahId;
  final int verseNumber;
  final String verseText;
  final double speed;
  final bool isRepeating;
  final bool isMiniPlayerVisible;

  /// Minutes left on the sleep timer, or 0 when it is off.
  final int sleepMinutesLeft;

  /// Why the recitation is not sounding, or null when nothing went wrong.
  final String? playbackError;

  /// True when the recitation should stop at the end of this verse instead of
  /// running on to the next one.
  final bool stopAfterVerse;

  /// How many times the current verse is being repeated, or 0 when it is not.
  final int verseRepeats;

  const AudioPlayerState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentReciter = ReciterModel.defaultReciter,
    this.surahName = 'سورة الفاتحة',
    this.surahId = 1,
    this.verseNumber = 1,
    this.verseText = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    this.speed = 1.0,
    this.isRepeating = false,
    this.isMiniPlayerVisible = false,
    this.sleepMinutesLeft = 0,
    this.playbackError,
    this.stopAfterVerse = false,
    this.verseRepeats = 0,
  });

  AudioPlayerState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    ReciterModel? currentReciter,
    String? surahName,
    int? surahId,
    int? verseNumber,
    String? verseText,
    double? speed,
    bool? isRepeating,
    bool? isMiniPlayerVisible,
    int? sleepMinutesLeft,
    String? playbackError,
    bool clearPlaybackError = false,
    bool? stopAfterVerse,
    int? verseRepeats,
  }) {
    return AudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentReciter: currentReciter ?? this.currentReciter,
      surahName: surahName ?? this.surahName,
      surahId: surahId ?? this.surahId,
      verseNumber: verseNumber ?? this.verseNumber,
      verseText: verseText ?? this.verseText,
      speed: speed ?? this.speed,
      isRepeating: isRepeating ?? this.isRepeating,
      isMiniPlayerVisible: isMiniPlayerVisible ?? this.isMiniPlayerVisible,
      sleepMinutesLeft: sleepMinutesLeft ?? this.sleepMinutesLeft,
      playbackError: clearPlaybackError ? null : (playbackError ?? this.playbackError),
      stopAfterVerse: stopAfterVerse ?? this.stopAfterVerse,
      verseRepeats: verseRepeats ?? this.verseRepeats,
    );
  }

  @override
  List<Object?> get props => [
        isPlaying,
        position,
        duration,
        currentReciter,
        surahName,
        surahId,
        verseNumber,
        verseText,
        speed,
        isRepeating,
        isMiniPlayerVisible,
        sleepMinutesLeft,
        playbackError,
        stopAfterVerse,
        verseRepeats,
      ];
}
