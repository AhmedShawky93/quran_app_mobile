import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/word_audio_source.dart';

void main() {
  test('pause marks are not words, letters are', () {
    expect(WordAudioSource.isWord('ۖ'), isFalse);
    expect(WordAudioSource.isWord('ۗ'), isFalse);
    expect(WordAudioSource.isWord('اللَّهُ'), isTrue);
  });

  test('a verse splits into its words in reading order', () {
    final words = WordAudioSource.splitVerse('فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ');
    expect(words.map((w) => w.index).toList(), [1, 2, 3, 4]);
    expect(words.first.text, 'فَبِأَيِّ');
    expect(words.last.text, 'تُكَذِّبَانِ');
  });

  test('a pause sign inside a verse does not shift the word numbers', () {
    final words = WordAudioSource.splitVerse('اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ ۖ الْحَيُّ الْقَيُّومُ');
    expect(words.length, 7);
    expect(words[4].text, 'هُوَ');
    // The pause sign after it is skipped, so the next word keeps its number.
    expect(words[5].text, 'الْحَيُّ');
    expect(words[5].index, 6);
    expect(words.last.index, 7);
  });

  test('clip addresses are zero padded three ways', () {
    expect(
      WordAudioSource.urlFor(surahId: 2, verseNumber: 255, wordIndex: 1),
      'https://audio.qurancdn.com/wbw/002_255_001.mp3',
    );
    expect(
      WordAudioSource.urlFor(surahId: 1, verseNumber: 1, wordIndex: 12),
      'https://audio.qurancdn.com/wbw/001_001_012.mp3',
    );
    expect(
      WordAudioSource.urlsFor(surahId: 55, verseNumber: 13, wordCount: 2),
      [
        'https://audio.qurancdn.com/wbw/055_013_001.mp3',
        'https://audio.qurancdn.com/wbw/055_013_002.mp3',
      ],
    );
  });
}
