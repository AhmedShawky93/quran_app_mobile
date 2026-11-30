import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import '../models/surah_model.dart';
import '../models/tafsir_source_model.dart';
import '../models/bookmark_model.dart';
import '../models/reading_progress_model.dart';
import '../models/verse_model.dart';

abstract class QuranLocalDataSource {
  Future<List<SurahModel>> getSurahs();
  Future<List<VerseModel>> getSurahVerses(int surahId);
  Future<List<TafsirSourceModel>> getTafsirSources();
  Future<String> getVerseTafsir(int verseId, int tafsirSourceId, {int? surahId, int? verseNumber});
  Future<List<BookmarkModel>> getBookmarks(String userId);
  Future<String> addBookmark(String userId, int verseId);
  Future<bool> removeBookmark(String userId, int verseId);
  Future<ReadingProgressModel?> getReadingProgress(String userId);
  Future<void> saveReadingProgress(String userId, int surahId, int verseId);
}

class QuranLocalDataSourceImpl implements QuranLocalDataSource {
  static const surahsBoxName = 'surahsBox';
  static const versesBoxName = 'versesBox';
  static const tafsirSourcesBoxName = 'tafsirSourcesBox';
  static const verseTafsirBoxName = 'verseTafsirBox';
  static const bookmarksBoxName = 'bookmarksBox';
  static const readingProgressBoxName = 'readingProgressBox';

  List<SurahModel>? _cachedSurahs;
  final Map<int, List<VerseModel>> _cachedVersesMap = {};

  @override
  Future<List<SurahModel>> getSurahs() async {
    if (_cachedSurahs != null && _cachedSurahs!.isNotEmpty) {
      return _cachedSurahs!;
    }

    try {
      final jsonString = await rootBundle.loadString('assets/data/surahs.json');
      final List<dynamic> list = json.decode(jsonString);
      _cachedSurahs = list.map((item) => SurahModel.fromJson(item)).toList();
      return _cachedSurahs!;
    } catch (e) {
      // Fallback to Hive box if available
      final box = await Hive.openBox<SurahModel>(surahsBoxName);
      if (box.isNotEmpty) {
        _cachedSurahs = box.values.toList();
        return _cachedSurahs!;
      }
      throw Exception('Failed to load surahs: $e');
    }
  }

  @override
  Future<List<VerseModel>> getSurahVerses(int surahId) async {
    if (_cachedVersesMap.containsKey(surahId)) {
      return _cachedVersesMap[surahId]!;
    }

    try {
      final jsonString = await rootBundle.loadString('assets/data/surahs/$surahId.json');
      final List<dynamic> list = json.decode(jsonString);
      final verses = list.map((item) => VerseModel.fromJson(item, surahId: surahId)).toList();
      _cachedVersesMap[surahId] = verses;
      return verses;
    } catch (e) {
      // Fallback to Hive box if available
      final box = await Hive.openBox<VerseModel>(versesBoxName);
      final verses = box.values.where((v) => v.surahId == surahId).toList();
      if (verses.isNotEmpty) {
        _cachedVersesMap[surahId] = verses;
        return verses;
      }
      throw Exception('Failed to load verses for Surah $surahId: $e');
    }
  }

  @override
  Future<List<TafsirSourceModel>> getTafsirSources() async {
    return const [
      TafsirSourceModel(
        id: 1,
        name: 'التفسير الميسر',
        author: 'مجمع الملك فهد لطباعة المصحف الشريف',
        language: 'ar',
      ),
      TafsirSourceModel(
        id: 2,
        name: 'تفسير السعدي',
        author: 'الشيخ عبد الرحمن بن ناصر السعدي',
        language: 'ar',
      ),
    ];
  }

  @override
  Future<String> getVerseTafsir(
    int verseId,
    int tafsirSourceId, {
    int? surahId,
    int? verseNumber,
  }) async {
    final cacheKey = 'tafsir_${verseId}_$tafsirSourceId';
    final box = await Hive.openBox<String>(verseTafsirBoxName);

    final cached = box.get(cacheKey);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    // Determine folder
    final folder = (tafsirSourceId == 2) ? 'saadi' : 'muyassar';
    final targetSurah = surahId ?? 1;
    final targetVerse = verseNumber ?? 1;

    try {
      final jsonString = await rootBundle.loadString('assets/data/tafsir/$folder/$targetSurah.json');
      final List<dynamic> list = json.decode(jsonString);

      String? tafsirText;
      for (final item in list) {
        if (item is Map && item['ayah'] == targetVerse) {
          tafsirText = item['text']?.toString();
          break;
        }
      }

      final result = tafsirText ?? 'تفسير الآية غير متاح حالياً.';
      await box.put(cacheKey, result);
      return result;
    } catch (e) {
      return 'تعذر تحميل التفسير: $e';
    }
  }

  @override
  Future<List<BookmarkModel>> getBookmarks(String userId) async {
    final box = await Hive.openBox<BookmarkModel>(bookmarksBoxName);
    return box.values.toList();
  }

  @override
  Future<String> addBookmark(String userId, int verseId) async {
    final box = await Hive.openBox<BookmarkModel>(bookmarksBoxName);
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    // Check if exists
    final exists = box.values.any((b) => b.verseId == verseId);
    if (!exists) {
      final newBookmark = BookmarkModel(
        id: id,
        userId: userId,
        verseId: verseId,
        createdAt: DateTime.now(),
      );
      await box.add(newBookmark);
    }
    return id;
  }

  @override
  Future<bool> removeBookmark(String userId, int verseId) async {
    final box = await Hive.openBox<BookmarkModel>(bookmarksBoxName);
    final keysToDelete = box.keys.where((k) {
      final b = box.get(k);
      return b?.verseId == verseId;
    }).toList();

    for (final k in keysToDelete) {
      await box.delete(k);
    }
    return true;
  }

  @override
  Future<ReadingProgressModel?> getReadingProgress(String userId) async {
    final box = await Hive.openBox<ReadingProgressModel>(readingProgressBoxName);
    return box.get(userId) ?? box.get('guest');
  }

  @override
  Future<void> saveReadingProgress(String userId, int surahId, int verseId) async {
    final box = await Hive.openBox<ReadingProgressModel>(readingProgressBoxName);
    final progress = ReadingProgressModel(
      userId: userId,
      lastSurahId: surahId,
      lastVerseId: verseId,
      updatedAt: DateTime.now(),
    );
    await box.put(userId, progress);
    await box.put('guest', progress);
  }
}
