/// Splits a verse into the words the word-by-word recitation uses, and builds
/// the clip address for each of them.
///
/// The clips come from the Quran.com word-by-word set, which numbers the words
/// of a verse in order. Pause marks and other stand-alone signs are not words
/// there, so they are skipped here too: the index of every real word lines up
/// with the clip that recites it.
class VerseWord {
  /// The word as it is printed in the mushaf.
  final String text;

  /// Its 1-based position among the words of the verse.
  final int index;

  const VerseWord({required this.text, required this.index});

  String get key => '$index:$text';
}

class WordAudioSource {
  WordAudioSource._();

  static const String cdnBase = 'https://audio.qurancdn.com/wbw';

  static final Set<int> _marks = _buildMarks();

  static Set<int> _buildMarks() {
    final marks = <int>{};
    for (var r = 0x0610; r <= 0x061A; r++) {
      marks.add(r);
    }
    for (var r = 0x064B; r <= 0x065F; r++) {
      marks.add(r);
    }
    marks.add(0x0670);
    for (var r = 0x06D6; r <= 0x06ED; r++) {
      marks.add(r);
    }
    for (var r = 0x08D3; r <= 0x08FF; r++) {
      marks.add(r);
    }
    marks.add(0x0640);
    return marks;
  }

  static bool _isMark(int rune) => _marks.contains(rune);

  /// True when the token carries at least one letter, so it is a word rather
  /// than a pause sign (ۖ ۗ ۚ) or a stand-alone mark.
  static bool isWord(String token) {
    for (final rune in token.runes) {
      if (_isMark(rune)) continue;
      if (rune >= 0x0621 && rune <= 0x064A) return true;
      if (rune >= 0x066E && rune <= 0x06D3) return true;
    }
    return false;
  }

  /// The verse split into its recitable words, in reading order.
  static List<VerseWord> splitVerse(String textUthmani) {
    final words = <VerseWord>[];
    for (final token in textUthmani.split(RegExp(r'\s+'))) {
      if (token.isEmpty) continue;
      if (!isWord(token)) continue;
      words.add(VerseWord(text: token, index: words.length + 1));
    }
    return words;
  }

  static String _pad(int value) => value.toString().padLeft(3, '0');

  /// The clip that recites word [wordIndex] of a verse, e.g.
  /// 002_255_001.mp3 for the first word of Ayat al-Kursi.
  static String urlFor({
    required int surahId,
    required int verseNumber,
    required int wordIndex,
  }) {
    return '$cdnBase/${_pad(surahId)}_${_pad(verseNumber)}_${_pad(wordIndex)}.mp3';
  }

  /// Every clip of the verse, in order.
  static List<String> urlsFor({
    required int surahId,
    required int verseNumber,
    required int wordCount,
  }) {
    return List<String>.generate(
      wordCount,
      (i) => urlFor(surahId: surahId, verseNumber: verseNumber, wordIndex: i + 1),
      growable: false,
    );
  }
}
