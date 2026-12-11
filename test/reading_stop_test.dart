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
import 'package:quran_app_mobile/features/mushaf/presentation/mushaf_reader_screen.dart';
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

/// Verses of a surah whose global ayah ids differ from their verse numbers,
/// which is the case for every surah after the first.
class _TwoVerseRepository implements QuranRepository {
  _TwoVerseRepository({this.verseCount = 2});

  final int verseCount;

  @override
  Future<List<Verse>> getSurahVerses(int surahId) async => List<Verse>.generate(
        verseCount,
        (i) => Verse(
          id: 1000 + i + 1,
          surahId: 2,
          verseNumber: i + 1,
          textUthmani: 'آية رقم ${i + 1}',
          textSimple: 'آية رقم ${i + 1}',
        ),
      );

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
      (w) => w is RichText && w.text.toPlainText().contains('آية رقم 2'),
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

  testWidgets('scrolling remembers the verse in front of the reader', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _TwoVerseRepository(verseCount: 40);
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
            surah: Surah(id: 2, nameAr: 'البقرة', nameEn: 'Al-Baqarah', revelationType: 'مدنية', totalVerses: 40),
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(progressCubit.state, isA<ReadingProgressInitial>());

    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await _settle(tester);
    // The save waits for the reader to stop scrolling.
    await tester.pump(const Duration(milliseconds: 900));

    final progress = progressCubit.state;
    expect(progress, isA<ReadingProgressLoaded>());
    final saved = (progress as ReadingProgressLoaded).readingProgress!;
    expect(saved.lastSurahId, 2);
    expect(saved.lastVerseId, greaterThan(3));
    expect(saved.lastVerseId, lessThanOrEqualTo(40));
  });

  testWidgets('opening the mushaf from the reader asks for the verse being read', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _TwoVerseRepository(verseCount: 5);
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
            surah: Surah(id: 2, nameAr: 'البقرة', nameEn: 'Al-Baqarah', revelationType: 'مدنية', totalVerses: 5),
          ),
        ),
      ),
    );
    await _settle(tester);

    // Pick the third verse, then ask for the mushaf.
    final thirdVerse = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('آية رقم 3'),
    );
    await tester.tap(thirdVerse);
    await _settle(tester);

    await tester.tap(find.byIcon(Icons.auto_stories_rounded));
    await _settle(tester);

    final mushaf = tester.widget<MushafReaderScreen>(find.byType(MushafReaderScreen));
    expect(mushaf.initialVerseKey, '2:3');
    expect(mushaf.initialSurahId, 2);
  });
}
