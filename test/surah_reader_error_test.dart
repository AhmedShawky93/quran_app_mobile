import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/bookmark.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/reading_progress.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/surah.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/tafsir_source.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/verse.dart';
import 'package:quran_app_mobile/features/quran/domain/repositories/quran_repository.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_reading_progress_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_surah_verses_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/save_reading_progress_usecase.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/reading_progress_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/bloc/verse_cubit.dart';
import 'package:quran_app_mobile/features/quran/presentation/screens/surah_reader_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A repository whose verses cannot be read, so the reader's failure state is
/// what gets exercised.
class _UnreadableRepository implements QuranRepository {
  int verseRequests = 0;

  @override
  Future<List<Verse>> getSurahVerses(int surahId) async {
    verseRequests++;
    throw StateError('verses for $surahId are unreadable');
  }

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

  testWidgets('a surah that will not open says so and can be retried', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _UnreadableRepository();
    final verseCubit = VerseCubit(GetSurahVersesUseCase(repository));
    final progressCubit = ReadingProgressCubit(
      SaveReadingProgressUseCase(repository),
      GetReadingProgressUseCase(repository),
    );
    addTearDown(verseCubit.close);
    addTearDown(progressCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<VerseCubit>.value(value: verseCubit),
          BlocProvider<ReadingProgressCubit>.value(value: progressCubit),
        ],
        child: const MaterialApp(
          home: SurahReaderScreen(
            surah: Surah(id: 36, nameAr: 'يس', nameEn: 'Ya-Sin', revelationType: 'مكية', totalVerses: 83),
          ),
        ),
      ),
    );
    await _settle(tester);

    // The reader is told in words it can act on, not with an exception string.
    expect(find.text('تعذر فتح سورة يس'), findsOneWidget);
    expect(find.textContaining('StateError'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);

    final before = repository.verseRequests;
    final button = find.widgetWithText(FilledButton, 'إعادة المحاولة');
    await tester.ensureVisible(button);
    await tester.tap(button, warnIfMissed: true);
    await _settle(tester);

    expect(repository.verseRequests, greaterThan(before));
    expect(find.text('تعذر فتح سورة يس'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
