import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/halaqa/presentation/halaqa_screen.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/word_audio_player.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/verse.dart';

class SilentController extends WordAudioController {
  @override
  int get currentIndex => -1;

  @override
  bool get isPlaying => false;

  @override
  bool get repeat => false;

  @override
  Future<void> start(List<String> urls, {int startIndex = 0}) async {}

  @override
  Future<void> toggle() async {}

  @override
  Future<void> setRepeat(bool value) async {}

  @override
  Future<void> stop() async {}
}

List<Verse> surah() => const [
      Verse(id: 1, surahId: 108, verseNumber: 1, textUthmani: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ', textSimple: ''),
      Verse(id: 2, surahId: 108, verseNumber: 2, textUthmani: 'فَصَلِّ لِرَبِّكَ وَانْحَرْ', textSimple: ''),
      Verse(id: 3, surahId: 108, verseNumber: 3, textUthmani: 'إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ', textSimple: ''),
    ];

void main() {
  testWidgets('a circle starts, hands the phone on, and finishes', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: HalaqaScreen(
        initialSurahId: 108,
        initialSurahName: 'الكوثر',
        controller: SilentController(),
        loadVerses: (_) async => surah(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('حلقة'), findsOneWidget);
    expect(find.text('ابدأ الحلقة'), findsOneWidget);

    await tester.tap(find.text('ابدأ الحلقة'));
    await tester.pumpAndSettle();

    // Two verses per turn by default, so the first turn shows verses 1 and 2.
    expect(find.text('الدور ١ من ٢'), findsOneWidget);
    expect(find.text('إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ'), findsOneWidget);
    expect(find.text('فَصَلِّ لِرَبِّكَ وَانْحَرْ'), findsOneWidget);

    await tester.tap(find.text('ابدأ الوقت'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مرّر الهاتف'));
    await tester.pumpAndSettle();
    expect(find.text('الدور ٢ من ٢'), findsOneWidget);
    expect(find.text('إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ'), findsOneWidget);

    await tester.tap(find.text('مرّر الهاتف'));
    await tester.pumpAndSettle();
    expect(find.text('انتهت الحلقة'), findsOneWidget);
    expect(find.text('٢ دوراً • ٣ آية'), findsOneWidget);
  });
}
