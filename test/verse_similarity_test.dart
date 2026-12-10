import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/verse_similarity_index.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('normalizing letters', () {
    test('marks, tatweel and hamza shapes fold away', () {
      expect(VerseSimilarityIndex.normalize('ٱلرَّحْمَٰنُ'), 'الرحمن');
      expect(VerseSimilarityIndex.normalize('عَلَّمَ ٱلْقُرْآنَ'), 'علم القران');
      expect(VerseSimilarityIndex.normalize('شَيْءٍ'), 'شي');
      expect(VerseSimilarityIndex.normalize('رَحْمَةً'), 'رحمه');
      expect(VerseSimilarityIndex.normalize('هُدًى'), 'هدي');
    });

    test('words are split on the folded text', () {
      expect(
        VerseSimilarityIndex.tokenize('فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ'),
        ['فباي', 'الا', 'ربكما', 'تكذبان'],
      );
    });
  });

  test('the longest shared run counts words in a row', () {
    expect(
      VerseSimilarityIndex.longestSharedRun(
        ['ويل', 'يومئذ', 'للمكذبين'],
        ['فويل', 'يومئذ', 'للمكذبين'],
      ),
      2,
    );
    expect(
      VerseSimilarityIndex.longestSharedRun(
        ['فباي', 'الا', 'ربكما', 'تكذبان'],
        ['فباي', 'الا', 'ربكما', 'تكذبان'],
      ),
      4,
    );
    expect(VerseSimilarityIndex.longestSharedRun(['ا'], ['ب']), 0);
  });

  test('repeated verses in the real mushaf find each other', () async {
    final index = VerseSimilarityIndex(surahIds: const [55, 77]);
    addTearDown(index.debugReset);
    await index.ensureLoaded();
    expect(index.error, isNull);
    expect(index.verseCount, greaterThan(70));

    final rahman = index.similarTo(
      'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
      surahId: 55,
      verseNumber: 13,
    );
    expect(rahman.length, greaterThanOrEqualTo(10));
    for (final verse in rahman) {
      expect(VerseSimilarityIndex.normalize(verse.text), 'فباي الا ربكما تكذبان');
      expect(verse.surahNameAr, 'الرحمن');
    }
    expect(rahman.any((v) => v.surahId == 55 && v.verseNumber == 13), isFalse);

    final mursalat = index.similarTo(
      'وَيْلٌ يَوْمَئِذٍ لِّلْمُكَذِّبِينَ',
      surahId: 77,
      verseNumber: 15,
    );
    expect(mursalat.length, greaterThanOrEqualTo(5));
    expect(mursalat.any((v) => v.verseNumber == 19), isTrue);
  });

  test('a long verse returns a bounded, self-free list', () async {
    final index = VerseSimilarityIndex(surahIds: const [2]);
    addTearDown(index.debugReset);
    await index.ensureLoaded();

    final results = index.similarTo(
      'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
      surahId: 2,
      verseNumber: 255,
      limit: 5,
    );
    expect(results.length, lessThanOrEqualTo(5));
    expect(results.any((v) => v.verseNumber == 255), isFalse);
  });
}
