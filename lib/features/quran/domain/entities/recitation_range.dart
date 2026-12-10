/// A stretch of verses to recite, with repeats.
///
/// The queue is a plain object so the sequencing can be tested without an
/// audio player: [next] is called every time a verse finishes and answers what
/// should play after it, or null when the whole stretch is done.
class RecitationRange {
  final int surahId;
  final int fromVerse;
  final int toVerse;

  /// How many times each verse plays before moving on.
  final int repeatEach;

  /// How many times the whole stretch plays.
  final int repeatRange;

  int _verse;
  int _verseRound = 1;
  int _rangeRound = 1;

  RecitationRange({
    required this.surahId,
    required this.fromVerse,
    required int toVerse,
    int repeatEach = 1,
    int repeatRange = 1,
  })  : toVerse = toVerse < fromVerse ? fromVerse : toVerse,
        repeatEach = repeatEach < 1 ? 1 : repeatEach,
        repeatRange = repeatRange < 1 ? 1 : repeatRange,
        _verse = fromVerse;

  /// The verse that should be playing now.
  int get currentVerse => _verse;

  /// Which pass over this verse we are on, counting from 1.
  int get verseRound => _verseRound;

  /// Which pass over the whole stretch we are on, counting from 1.
  int get rangeRound => _rangeRound;

  int get verseCount => toVerse - fromVerse + 1;

  /// The verse to play after the current one finishes, or null when the whole
  /// stretch has been played the requested number of times.
  int? next() {
    if (_verseRound < repeatEach) {
      _verseRound++;
      return _verse;
    }
    _verseRound = 1;
    if (_verse < toVerse) {
      _verse++;
      return _verse;
    }
    if (_rangeRound < repeatRange) {
      _rangeRound++;
      _verse = fromVerse;
      return _verse;
    }
    return null;
  }

  /// True when the current verse is the last thing the stretch will play.
  bool get isLast => _verse == toVerse && _rangeRound == repeatRange && _verseRound == repeatEach;
}
