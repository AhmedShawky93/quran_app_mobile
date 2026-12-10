import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/halaqa/domain/halaqa_session.dart';

List<HalaqaVerseRef> refs(int count) => List.generate(
      count,
      (i) => HalaqaVerseRef(
        surahId: 1,
        surahName: 'الفاتحة',
        verseNumber: i + 1,
        text: 'آية ${i + 1}',
      ),
    );

void main() {
  test('verses are shared out evenly, last turn takes the remainder', () {
    final session = HalaqaSession(verses: refs(7), versesPerTurn: 3, secondsPerTurn: 60);
    expect(session.turnCount, 3);
    expect(session.currentTurnVerses.map((v) => v.verseNumber), [1, 2, 3]);
    session.nextTurn();
    expect(session.currentTurnVerses.map((v) => v.verseNumber), [4, 5, 6]);
    session.nextTurn();
    expect(session.currentTurnVerses.map((v) => v.verseNumber), [7]);
    session.nextTurn();
    expect(session.isFinished, isTrue);
    expect(session.turnsFinished, 3);
  });

  test('the timer only runs when started, and reports when it runs out', () {
    final session = HalaqaSession(verses: refs(4), versesPerTurn: 2, secondsPerTurn: 3);
    expect(session.tick(), isFalse);
    expect(session.secondsLeft, 3);

    session.start();
    expect(session.isRunning, isTrue);
    expect(session.tick(), isFalse);
    expect(session.tick(), isFalse);
    expect(session.tick(), isTrue); // third tick ends the turn
    expect(session.isRunning, isFalse);
    expect(session.secondsLeft, 0);
    expect(session.progress, 0);
  });

  test('the next person starts with a fresh timer', () {
    final session = HalaqaSession(verses: refs(4), versesPerTurn: 2, secondsPerTurn: 30);
    session.start();
    session.tick();
    session.nextTurn();
    expect(session.secondsLeft, 30);
    expect(session.isRunning, isFalse);
    expect(session.turnIndex, 1);
  });

  test('an empty session is finished and has no turns', () {
    final session = HalaqaSession(verses: const []);
    expect(session.turnCount, 0);
    expect(session.isFinished, isTrue);
    expect(session.currentTurnVerses, isEmpty);
  });
}
