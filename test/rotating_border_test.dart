import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/widgets/v2_home_sections.dart';

void main() {
  testWidgets('Bookings, ONCF, CTM and RAM render animated rotating red borders',
      (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      debugPrint('═══ FLUTTER ERROR DETAILS ═══');
      debugPrint('message: ${details.exceptionAsString()}');
      debugPrint('context: ${details.context}');
      debugPrint('library: ${details.library}');
      debugPrint('stack: ${details.stack}');
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              height: 900,
              child: MediaQuery(
                data: const MediaQueryData(size: Size(400, 1000)),
                child: const TickerMode(
                  enabled: true,
                  child: V2TransportPanorama(
                    onBookings: _noop,
                    onRoute: _noop,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    List<CustomPaint> rotatingPainters() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((paint) => paint.painter.runtimeType
            .toString()
            .contains('RotatingRedNeonBorderPainter'))
        .toList();

    final initial = rotatingPainters();
    expect(initial, hasLength(4),
        reason: 'Bookings and the ONCF, CTM and RAM cards must be bordered.');
    expect(initial.every((paint) => paint.painter is CustomPainter), isTrue);

    final firstPainter = initial.first.painter;
    await tester.pump(const Duration(milliseconds: 900));
    final afterAnimation = rotatingPainters();
    expect(afterAnimation, hasLength(4));
    expect(afterAnimation.first.painter, isNot(same(firstPainter)),
        reason: 'The SweepGradient painter must be recreated as its animation advances.');
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
