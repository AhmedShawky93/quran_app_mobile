import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app_mobile/features/mushaf/presentation/mushaf_zoom.dart';

Widget _harness(MushafZoomController controller, ValueChanged<bool>? onZoomChanged) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          height: 400,
          child: MushafZoom(
            controller: controller,
            onZoomChanged: onZoomChanged,
            child: Container(key: const Key('page'), color: Colors.white),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('two fingers pinch the page and lock page turning', (tester) async {
    final controller = MushafZoomController();
    bool? locked;
    await tester.pumpWidget(_harness(controller, (value) => locked = value));

    expect(controller.scale, 1.0);
    expect(locked, isNull, reason: 'nothing should be locked before any gesture');

    final center = tester.getCenter(find.byKey(const Key('page')));
    final first = await tester.startGesture(center + const Offset(-20, 0));
    final second = await tester.startGesture(center + const Offset(20, 0));
    await tester.pump();
    expect(locked, isTrue, reason: 'a pinch in progress must stop page turning');

    await first.moveBy(const Offset(-45, 0));
    await second.moveBy(const Offset(45, 0));
    await tester.pump();
    expect(controller.scale, greaterThan(2.0));

    await first.up();
    await second.up();
    await tester.pump();
    expect(locked, isTrue, reason: 'still zoomed after the fingers lift');

    controller.reset();
    await tester.pump();
    expect(controller.scale, 1.0);
    expect(locked, isFalse, reason: 'back at 1x the page must turn again');
  });

  testWidgets('one finger pans a zoomed page by screen pixels', (tester) async {
    final controller = MushafZoomController();
    await tester.pumpWidget(_harness(controller, null));

    controller.zoomIn();
    controller.zoomIn();
    await tester.pump();
    expect(controller.scale, greaterThan(2.0));

    final before = tester.getTopLeft(find.byKey(const Key('page')));
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(const Key('page'))));
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    final after = tester.getTopLeft(find.byKey(const Key('page')));
    expect(after.dx - before.dx, moreOrLessEquals(40, epsilon: 1.0));
    expect(after.dy - before.dy, moreOrLessEquals(0, epsilon: 1.0));
    await gesture.up();
  });

  testWidgets('zooming out returns to the fitted page', (tester) async {
    final controller = MushafZoomController();
    await tester.pumpWidget(_harness(controller, null));

    controller.zoomIn();
    await tester.pump();
    controller.zoomOut();
    await tester.pump();
    expect(controller.scale, 1.0);
    expect(controller.zoomed, isFalse);
  });
}
