import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/kids/presentation/kids_reader_screen.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/kids_progress_store.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/word_audio_player.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/verse.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeWordAudioController extends WordAudioController {
  List<String> urls = const [];
  int starts = 0;
  bool _playing = false;

  @override
  int get currentIndex => -1;

  @override
  bool get isPlaying => _playing;

  @override
  bool get repeat => false;

  @override
  Future<void> start(List<String> urls, {int startIndex = 0}) async {
    this.urls = urls;
    starts++;
    _playing = true;
    notifyListeners();
  }

  @override
  Future<void> toggle() async {}

  @override
  Future<void> setRepeat(bool value) async {}

  @override
  Future<void> stop() async {
    _playing = false;
  }
}

List<Verse> fatiha() => const [
      Verse(id: 1, surahId: 1, verseNumber: 1, textUthmani: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', textSimple: ''),
      Verse(id: 2, surahId: 1, verseNumber: 2, textUthmani: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ', textSimple: ''),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('stars go up with each listen and stop at five', () async {
    final store = KidsProgressStore.instance;
    addTearDown(store.debugReset);
    await store.ensureLoaded();

    expect(store.starsFor(1, 1), 0);
    for (var i = 0; i < 7; i++) {
      await store.recordListen(1, 1);
    }
    expect(store.starsFor(1, 1), KidsProgressStore.maxStars);
    expect(store.totalStars, KidsProgressStore.maxStars);

    // A fresh start reads the same stars back.
    await store.debugReset();
    await store.ensureLoaded();
    expect(store.starsFor(1, 1), KidsProgressStore.maxStars);
    expect(store.starsFor(1, 2), 0);
  });

  testWidgets('the child sees a big verse, listens, and moves on', (tester) async {
    final player = FakeWordAudioController();
    final store = KidsProgressStore.instance;
    addTearDown(store.debugReset);

    await tester.pumpWidget(MaterialApp(
      home: KidsReaderScreen(
        controller: player,
        store: store,
        loadVerses: (_) async => fatiha(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('وضع الأطفال'), findsOneWidget);
    expect(find.text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'), findsOneWidget);
    expect(find.text('الآية ١ من ٢'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();

    expect(player.starts, 1);
    expect(player.urls.length, 4); // four words in the basmala
    expect(player.urls.first, 'https://audio.qurancdn.com/wbw/001_001_001.mp3');
    expect(store.starsFor(1, 1), 1);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2)); // 1 verse star + 1 total star

    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.text('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'), findsOneWidget);
    expect(find.text('الآية ٢ من ٢'), findsOneWidget);
  });
}
