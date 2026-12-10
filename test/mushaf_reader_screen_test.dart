import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/mushaf/data/mushaf_bookmarks_store.dart';
import 'package:quran_app_mobile/features/mushaf/presentation/mushaf_reader_screen.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  testWidgets('a phone-sized reader saves the page and lists it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MushafBookmarksStore.instance;
    await store.ensureLoaded();
    addTearDown(store.debugReset);

    await tester.pumpWidget(const MaterialApp(home: MushafReaderScreen(initialPage: 50)));
    await _settle(tester);
    expect(tester.takeException(), isNull);

    expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    await _settle(tester);

    expect(store.isBookmarked(50), isTrue);
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.collections_bookmark_outlined));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('الصفحات المحفوظة'), findsOneWidget);
    expect(find.textContaining('٥٠'), findsWidgets);
  });
}
