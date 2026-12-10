import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/surah.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/verse.dart';
import 'package:quran_app_mobile/features/quran/presentation/widgets/ayah_share_card.dart';
import 'package:quran_app_mobile/features/quran/presentation/widgets/ayah_share_modal.dart';

const surah = Surah(id: 2, nameAr: 'البقرة', nameEn: 'Al-Baqarah', totalVerses: 286);

Verse verseOf(String text, {int number = 255}) => Verse(
      id: 262,
      surahId: 2,
      verseNumber: number,
      textUthmani: text,
      textSimple: text,
    );

Future<void> loadArabicFonts() async {
  final loader = FontLoader('Amiri Quran')
    ..addFont(rootBundle.load('assets/fonts/AmiriQuran-Regular.ttf'));
  await loader.load();
  final amiri = FontLoader('Amiri')..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  await amiri.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUpAll(loadArabicFonts);

  testWidgets('the card shows the ayah and its reference in Arabic digits', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AyahShareCard(
              verse: verseOf('اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ'),
              surah: surah,
            ),
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.textContaining('الْحَيُّ الْقَيُّومُ'), findsOneWidget);
    expect(find.textContaining('الآية ٢٥٥'), findsOneWidget);
  });

  testWidgets('a long ayah shrinks instead of overflowing', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final long = 'اللَّهُ ' * 120;
    expect(AyahShareCard.fontSizeFor(long), 15);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AyahShareCard(verse: verseOf(long), surah: surah),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the share sheet offers the image and the text', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AyahShareModal(
            verse: verseOf('اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ'),
            surah: surah,
          ),
        ),
      ),
    );
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('مشاركة كبطاقة مصورة'), findsOneWidget);
    expect(find.text('مشاركة كنص'), findsOneWidget);
    expect(find.byType(AyahShareCard), findsOneWidget);
    expect(find.byType(RepaintBoundary), findsWidgets);
  });
}
