import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:quran_app_mobile/core/network/audio_playback_service.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/bookmark.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/reading_progress.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/surah.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/tafsir_source.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/verse.dart';
import 'package:quran_app_mobile/features/quran/domain/repositories/quran_repository.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/add_bookmark_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_bookmarks_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_reading_progress_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_surahs_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_surah_verses_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/remove_bookmark_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/save_reading_progress_usecase.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/audio_player_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/bookmark_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/reading_progress_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/reading_progress_state.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/surah_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/verse_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/screens/surah_reader_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentPlayer implements AudioPlaybackService {
  @override
  Future<bool> playUrl(String url) async => true;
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
  Stream<PlayerState> get playerStateStream => const Stream<PlayerState>.empty();
  @override
  Stream<Duration> get positionStream => const Stream<Duration>.empty();
  @override
  Stream<Duration?> get durationStream => const Stream<Duration?>.empty();
}

/// Two verses of a surah whose global ayah ids differ from their verse
/// numbers, which is the case for every surah after the first.
class _TwoVerseRepository implements QuranRepository {
  @override
  Future<List<Verse>> getSurahVerses(int surahId) async => const [
        Verse(id: 1001, surahId: 2, verseNumber: 1, textUthmani: 'آية أولى', textSimple: 'آية أولى'),
        Verse(id: 1002, surahId: 2, verseNumber: 2, textUthmani: 'آية ثانية', textSimple: 'آية ثانية'),
      ];

  @override
  Future<List<Surah>> getSurahs() async => const <Surah>[];
  @override
  Future<List<TafsirSource>> getTafsirSources() async => const <TafsirSource>[];
  @override
  Future<String> getVerseTafsir(int verseId, int tafsirSourceId, {int? surahId, int? verseNumber}) async => '';
  @override
  Future<String> addBookmark(String userId, int verseId) async => '';
  @override
  Future<bool> removeBookmark(String userId, int verseId) async => false;
  @override
  Future<List<Bookmark>> getBookmarks(String userId) async => const <Bookmark>[];
  @override
  Future<void> saveReadingProgress(String userId, int surahId, int verseId) async {}
  @override
  Future<ReadingProgress?> getReadingProgress(String userId) async => null;
}

Future<void> loadArabicFonts() async {
  final loader = FontLoader('Amiri Quran')
    ..addFont(rootBundle.load('assets/fonts/AmiriQuran-Regular.ttf'));
  await loader.load();
  final amiri = FontLoader('Amiri')..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  await amiri.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(loadArabicFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('tapping a verse stores the verse number as the reading stop', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _TwoVerseRepository();
    final verseCubit = VerseCubit(GetSurahVersesUseCase(repository));
    final progressCubit = ReadingProgressCubit(
      SaveReadingProgressUseCase(repository),
      GetReadingProgressUseCase(repository),
    );
    final surahCubit = SurahCubit(GetSurahsUseCase(repository));
    final bookmarkCubit = BookmarkCubit(
      AddBookmarkUseCase(repository),
      RemoveBookmarkUseCase(repository),
      GetBookmarksUseCase(repository),
    );
    final audioCubit = AudioPlayerCubit(_SilentPlayer());
    addTearDown(verseCubit.close);
    addTearDown(progressCubit.close);
    addTearDown(surahCubit.close);
    addTearDown(bookmarkCubit.close);
    addTearDown(audioCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<VerseCubit>.value(value: verseCubit),
          BlocProvider<ReadingProgressCubit>.value(value: progressCubit),
          BlocProvider<SurahCubit>.value(value: surahCubit),
          BlocProvider<BookmarkCubit>.value(value: bookmarkCubit),
          BlocProvider<AudioPlayerCubit>.value(value: audioCubit),
        ],
        child: const MaterialApp(
          home: SurahReaderScreen(
            surah: Surah(id: 2, nameAr: 'البقرة', nameEn: 'Al-Baqarah', revelationType: 'مدنية', totalVerses: 286),
          ),
        ),
      ),
    );
    await _settle(tester);

    final secondVerse = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('آية ثانية'),
    );
    expect(secondVerse, findsOneWidget);
    await tester.tap(secondVerse);
    await _settle(tester);

    final progress = progressCubit.state;
    expect(progress, isA<ReadingProgressLoaded>());
    final saved = (progress as ReadingProgressLoaded).readingProgress;
    expect(saved, isNotNull);
    // The verse's own number, not its global ayah id (1002 here).
    expect(saved!.lastVerseId, 2);
    expect(saved.lastSurahId, 2);
  });
}
