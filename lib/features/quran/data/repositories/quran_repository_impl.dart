import '../../domain/entities/bookmark.dart';
import '../../domain/entities/reading_progress.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/tafsir_source.dart';
import '../../domain/entities/verse.dart';
import '../../domain/repositories/quran_repository.dart';
import '../datasources/quran_local_data_source.dart';

class QuranRepositoryImpl implements QuranRepository {
  final QuranLocalDataSource localDataSource;

  QuranRepositoryImpl({
    required this.localDataSource,
  });

  @override
  Future<List<Surah>> getSurahs() async {
    final list = await localDataSource.getSurahs();
    return List<Surah>.from(list);
  }

  @override
  Future<List<Verse>> getSurahVerses(int surahId) async {
    final list = await localDataSource.getSurahVerses(surahId);
    return List<Verse>.from(list);
  }

  @override
  Future<List<TafsirSource>> getTafsirSources() async {
    final list = await localDataSource.getTafsirSources();
    return List<TafsirSource>.from(list);
  }

  @override
  Future<String> getVerseTafsir(
    int verseId,
    int tafsirSourceId, {
    int? surahId,
    int? verseNumber,
  }) async {
    return await localDataSource.getVerseTafsir(
      verseId,
      tafsirSourceId,
      surahId: surahId,
      verseNumber: verseNumber,
    );
  }

  @override
  Future<String> addBookmark(String userId, int verseId) async {
    return await localDataSource.addBookmark(userId, verseId);
  }

  @override
  Future<bool> removeBookmark(String userId, int verseId) async {
    return await localDataSource.removeBookmark(userId, verseId);
  }

  @override
  Future<List<Bookmark>> getBookmarks(String userId) async {
    final list = await localDataSource.getBookmarks(userId);
    return List<Bookmark>.from(list);
  }

  @override
  Future<void> saveReadingProgress(
    String userId,
    int surahId,
    int verseId,
  ) async {
    await localDataSource.saveReadingProgress(userId, surahId, verseId);
  }

  @override
  Future<ReadingProgress?> getReadingProgress(String userId) async {
    return await localDataSource.getReadingProgress(userId);
  }
}
