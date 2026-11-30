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
      ];
}
