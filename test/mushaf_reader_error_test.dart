import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/mushaf/presentation/mushaf_reader_screen.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  testWidgets('a page that will not load says so and can be retried', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: MushafReaderScreen(
        initialPage: 3,
        loadPage: (page) async {
          calls++;
          throw StateError('page $page is unreadable');
        },
      ),
    ));
    await _settle(tester);

    expect(calls, greaterThanOrEqualTo(1));
    expect(find.textContaining('تعذر تحميل الصفحة'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);

    final before = calls;
    final button = find.widgetWithText(FilledButton, 'إعادة المحاولة');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button, warnIfMissed: true);
    await _settle(tester);
    // Retrying asks for the page again instead of leaving a dead spinner.
    expect(calls, greaterThan(before));
    expect(find.textContaining('تعذر تحميل الصفحة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
