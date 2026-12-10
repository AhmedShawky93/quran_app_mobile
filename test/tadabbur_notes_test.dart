import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/tadabbur_notes_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('a note is trimmed, saved, reloaded and removed', () async {
    final store = TadabburNotesStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();

    await store.save(2, 255, '  آية الكرسي أعظم آية  ');
    expect(store.hasNote(2, 255), isTrue);
    expect(store.noteFor(2, 255)!.text, 'آية الكرسي أعظم آية');

    // Same storage, fresh in-memory state: what a restart looks like.
    await store.debugReset();
    await store.ensureLoaded();
    expect(store.noteFor(2, 255)!.text, 'آية الكرسي أعظم آية');

    await store.save(2, 255, '   ');
    expect(store.hasNote(2, 255), isFalse);
    await store.debugReset();
    await store.ensureLoaded();
    expect(store.hasNote(2, 255), isFalse);
  });

  test('notes are listed newest first and stay per verse', () async {
    final store = TadabburNotesStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();

    await store.save(1, 1, 'أول');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await store.save(112, 1, 'ثانٍ');

    expect(store.notes.map((n) => n.text).toList(), ['ثانٍ', 'أول']);
    expect(store.hasNote(1, 2), isFalse);
    expect(store.noteFor(1, 1)!.surahId, 1);
    expect(store.noteFor(112, 1)!.verseNumber, 1);
  });
}
