import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/word_audio_player.dart';
import 'package:quran_app_mobile/features/quran/presentation/widgets/word_by_word_sheet.dart';

class FakeWordAudioController extends WordAudioController {
  List<String> urls = const [];
  int startedAt = -1;
  int _index = -1;
  bool _playing = false;
  bool _repeat = false;

  @override
  int get currentIndex => _index;

  @override
  bool get isPlaying => _playing;

  @override
  bool get repeat => _repeat;

  @override
  Future<void> start(List<String> urls, {int startIndex = 0}) async {
    this.urls = urls;
    startedAt = startIndex;
    _index = startIndex;
    _playing = true;
    notifyListeners();
  }

  @override
  Future<void> toggle() async {
    _playing = !_playing;
    notifyListeners();
  }

  @override
  Future<void> setRepeat(bool value) async {
    _repeat = value;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _index = -1;
    _playing = false;
  }
}

void main() {
  testWidgets('the sheet shows the verse word by word and plays from a tap', (tester) async {
    final controller = FakeWordAudioController();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WordByWordSheet(
          verseText: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
          surahNameAr: 'الرحمن',
          surahId: 55,
          verseNumber: 13,
          controller: controller,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('كلمة بكلمة'), findsOneWidget);
    expect(find.text('فَبِأَيِّ'), findsOneWidget);
    expect(find.text('تُكَذِّبَانِ'), findsOneWidget);
    expect(find.text('٤ كلمات'), findsOneWidget);

    await tester.tap(find.text('تُكَذِّبَانِ'));
    await tester.pumpAndSettle();

    expect(controller.startedAt, 3);
    expect(controller.urls.length, 4);
    expect(controller.urls.first, 'https://audio.qurancdn.com/wbw/055_013_001.mp3');
    // The word now sounding is named in the footer.
    expect(find.text('الكلمة ٤ من ٤'), findsOneWidget);
  });

  testWidgets('play starts the whole verse and repeat toggles', (tester) async {
    final controller = FakeWordAudioController();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WordByWordSheet(
          verseText: 'وَيْلٌ يَوْمَئِذٍ لِّلْمُكَذِّبِينَ',
          surahNameAr: 'المرسلات',
          surahId: 77,
          verseNumber: 15,
          controller: controller,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    expect(controller.startedAt, 0);
    expect(controller.urls.length, 3);

    await tester.tap(find.byIcon(Icons.repeat_rounded));
    await tester.pumpAndSettle();
    expect(controller.repeat, isTrue);
  });
}
