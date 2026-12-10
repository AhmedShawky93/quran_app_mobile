import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/data/datasources/verse_similarity_index.dart';
import 'package:quran_app_mobile/features/quran/presentation/widgets/similar_verses_sheet.dart';

VerseSimilarityIndex seeded() {
  final index = VerseSimilarityIndex();
  index.seed(surahId: 55, surahNameAr: 'الرحمن', verseNumber: 13, text: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ');
  index.seed(surahId: 55, surahNameAr: 'الرحمن', verseNumber: 16, text: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ');
  index.seed(surahId: 2, surahNameAr: 'البقرة', verseNumber: 255, text: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ');
  return index;
}

void main() {
  testWidgets('the sheet lists the similar verses and plays one', (tester) async {
    final index = seeded();
    addTearDown(index.debugReset);
    SimilarVerse? played;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SimilarVersesSheet(
          verseText: 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
          surahNameAr: 'الرحمن',
          verseNumber: 13,
          surahId: 55,
          index: index,
          onPlay: (verse) => played = verse,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('متشابهات الآية'), findsOneWidget);
    // 55:16 is the only other verse that says the same thing.
    expect(find.text('الرحمن ١٦'), findsOneWidget);
    expect(find.text('البقرة ٢٥٥'), findsNothing);

    await tester.tap(find.text('الرحمن ١٦'));
    await tester.pumpAndSettle();
    expect(played?.verseNumber, 16);
  });

  testWidgets('an unmatched verse says so instead of showing an empty list', (tester) async {
    final index = seeded();
    addTearDown(index.debugReset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SimilarVersesSheet(
          verseText: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
          surahNameAr: 'الكوثر',
          verseNumber: 1,
          surahId: 108,
          index: index,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('لم أجد آية أخرى تشبه هذه الآية.'), findsOneWidget);
  });
}
