import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/recitation_range.dart';

void main() {
  test('a plain stretch plays every verse once then stops', () {
    final range = RecitationRange(surahId: 2, fromVerse: 2, toVerse: 4);
    final played = <int>[range.currentVerse];
    int? next = range.next();
    while (next != null) {
      played.add(next);
      next = range.next();
    }
    expect(played, [2, 3, 4]);
  });

  test('each verse repeats before the next one starts', () {
    final range = RecitationRange(surahId: 2, fromVerse: 2, toVerse: 4, repeatEach: 3);
    final played = <int>[range.currentVerse];
    int? next = range.next();
    while (next != null) {
      played.add(next);
      next = range.next();
    }
    expect(played, [2, 2, 2, 3, 3, 3, 4, 4, 4]);
  });

  test('the whole stretch can repeat', () {
    final range = RecitationRange(surahId: 1, fromVerse: 1, toVerse: 3, repeatRange: 2);
    final played = <int>[range.currentVerse];
    int? next = range.next();
    while (next != null) {
      played.add(next);
      next = range.next();
    }
    expect(played, [1, 2, 3, 1, 2, 3]);
  });

  test('per-verse and whole-stretch repeats combine', () {
    final range = RecitationRange(
      surahId: 112,
      fromVerse: 1,
      toVerse: 2,
      repeatEach: 2,
      repeatRange: 2,
    );
    final played = <int>[range.currentVerse];
    int? next = range.next();
    while (next != null) {
      played.add(next);
      next = range.next();
    }
    expect(played, [1, 1, 2, 2, 1, 1, 2, 2]);
  });

  test('a single verse repeats on its own and reports the last play', () {
    final range = RecitationRange(surahId: 36, fromVerse: 1, toVerse: 1, repeatEach: 2);
    expect(range.isLast, isFalse);
    expect(range.next(), 1);
    expect(range.isLast, isTrue);
    expect(range.next(), isNull);
  });

  test('nonsense input is clamped instead of breaking', () {
    final range = RecitationRange(
      surahId: 2,
      fromVerse: 5,
      toVerse: 2,
      repeatEach: 0,
      repeatRange: 0,
    );
    expect(range.toVerse, 5);
    expect(range.repeatEach, 1);
    expect(range.repeatRange, 1);
    expect(range.next(), isNull);
  });
}
