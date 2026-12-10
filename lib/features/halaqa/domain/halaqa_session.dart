import 'dart:math' as math;

/// One local halaqa: the verses are shared out in turns, each turn gets the same
/// time, and the phone is passed along after every turn.
///
/// The rule is simple on purpose, so a circle can start without accounts or a
/// server: everyone in the room sees the same verse on the same phone, and the
/// timer keeps the turns fair.
class HalaqaSession {
  /// The verses of the session, in order.
  final List<HalaqaVerseRef> verses;

  /// How many verses one person recites before the phone moves on.
  final int versesPerTurn;

  /// Seconds each person gets.
  final int secondsPerTurn;

  int _turnIndex = 0;
  int _secondsLeft = 0;
  bool _running = false;
  int _turnsFinished = 0;

  HalaqaSession({
    required this.verses,
    this.versesPerTurn = 2,
    this.secondsPerTurn = 60,
  }) : _secondsLeft = secondsPerTurn;

  int get turnIndex => _turnIndex;
  int get secondsLeft => _secondsLeft;
  bool get isRunning => _running;
  int get turnsFinished => _turnsFinished;

  int get turnCount {
    if (verses.isEmpty || versesPerTurn < 1) return 0;
    return (verses.length / versesPerTurn).ceil();
  }

  /// The verses this person is reciting now.
  List<HalaqaVerseRef> get currentTurnVerses {
    if (verses.isEmpty) return const [];
    final start = _turnIndex * versesPerTurn;
    if (start >= verses.length) return const [];
    final end = math.min(start + versesPerTurn, verses.length);
    return verses.sublist(start, end);
  }

  bool get isFinished => _turnIndex >= turnCount || verses.isEmpty;

  /// 0 to 1, for a countdown ring.
  double get progress {
    if (secondsPerTurn <= 0) return 0;
    return (_secondsLeft / secondsPerTurn).clamp(0.0, 1.0);
  }

  void start() {
    if (isFinished) return;
    _running = true;
    _secondsLeft = secondsPerTurn;
  }

  void pause() {
    _running = false;
  }

  /// One second passes. Returns true when the turn ran out of time.
  bool tick() {
    if (!_running) return false;
    if (_secondsLeft > 0) _secondsLeft--;
    if (_secondsLeft > 0) return false;
    _running = false;
    return true;
  }

  /// The phone goes to the next person: next verses, fresh timer.
  void nextTurn() {
    if (isFinished) return;
    _turnsFinished++;
    _turnIndex++;
    _secondsLeft = secondsPerTurn;
    _running = false;
  }

  void restart() {
    _turnIndex = 0;
    _turnsFinished = 0;
    _secondsLeft = secondsPerTurn;
    _running = false;
  }
}

class HalaqaVerseRef {
  final int surahId;
  final String surahName;
  final int verseNumber;
  final String text;

  const HalaqaVerseRef({
    required this.surahId,
    required this.surahName,
    required this.verseNumber,
    required this.text,
  });
}
