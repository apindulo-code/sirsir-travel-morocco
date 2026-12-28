import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/widget_data_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WidgetDataService formatting', () {
    test('formats temperatures as whole Celsius degrees', () {
      expect(WidgetDataService.formatTemperature(21.6), '22°C');
      expect(WidgetDataService.formatTemperature(-2.2), '-2°C');
    });

    test('uses a safe placeholder when temperature is unavailable', () {
      expect(WidgetDataService.formatTemperature(null), '--°C');
    });

    test('formats wind speed in kilometres per hour', () {
      expect(WidgetDataService.formatWindSpeed(14.7), '15 km/h');
      expect(WidgetDataService.formatWindSpeed(null), '--');
    });
  });

  group('WidgetDataService Android updates', () {
    const channel = MethodChannel('home_widget');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    test('writes the weather snapshot and refreshes the Android widget', () async {
      final previousPlatformOverride = debugDefaultTargetPlatformOverride;
      final calls = <MethodCall>[];
      addTearDown(() {
        debugDefaultTargetPlatformOverride = previousPlatformOverride;
      });
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });

      await WidgetDataService.update(
        city: 'طنجة',
        temperature: '22°C',
        condition: 'مشمس',
        wind: '12 km/h',
        updatedAt: '10:00',
      );

      final saved = calls.where((call) => call.method == 'saveWidgetData');
      expect(saved.map((call) => call.arguments['id']), [
        'weather_city',
        'weather_temperature',
        'weather_condition',
        'weather_wind',
        'weather_updated_at',
      ]);
      expect(saved.map((call) => call.arguments['data']), [
        'طنجة',
        '22°C',
        'مشمس',
        '12 km/h',
        '10:00',
      ]);
      expect(calls.last.method, 'updateWidget');
      expect(calls.last.arguments['name'], 'TravelWidgetProvider');
    });

    test('contains native plugin failures without interrupting the caller',
        () async {
      final previousPlatformOverride = debugDefaultTargetPlatformOverride;
      final previousDebugPrint = debugPrint;
      final debugMessages = <String>[];
      addTearDown(() {
        debugDefaultTargetPlatformOverride = previousPlatformOverride;
        debugPrint = previousDebugPrint;
      });
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      debugPrint = (message, {wrapWidth}) {
        if (message != null) debugMessages.add(message);
      };
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        Error.throwWithStackTrace(
          PlatformException(code: 'widget-unavailable'),
          StackTrace.fromString(
            '#0      widgetFailure (test/widget_data_service_test.dart:1:1)',
          ),
        );
      });

      await expectLater(
        WidgetDataService.update(
          city: 'طنجة',
          temperature: '22°C',
          condition: 'مشمس',
          wind: '12 km/h',
          updatedAt: '10:00',
        ),
        completes,
      );
      expect(debugMessages, contains(contains('SirSir widget update failed')));
      // Flutter may successfully format the platform-channel stack trace;
      // assert that useful diagnostics were emitted without depending on the
      // formatter's fallback path or a particular runtime stack format.
      expect(
        debugMessages.any((message) =>
            message.contains('WidgetDataService.update')),
        isTrue,
      );
    });
  });

  group('WidgetDataService platform guard', () {
    test('does not call the native widget plugin on iOS', () async {
      final previousPlatformOverride = debugDefaultTargetPlatformOverride;
      final previousDebugPrint = debugPrint;
      final debugMessages = <String>[];

      addTearDown(() {
        debugDefaultTargetPlatformOverride = previousPlatformOverride;
        debugPrint = previousDebugPrint;
      });

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      debugPrint = (message, {wrapWidth}) {
        if (message != null) debugMessages.add(message);
      };

      await WidgetDataService.update(
        city: 'طنجة',
        temperature: '22°C',
        condition: 'مشمس',
        wind: '12 km/h',
        updatedAt: '10:00',
      );

      expect(
        debugMessages,
        isEmpty,
        reason: 'Unsupported platforms must return before invoking HomeWidget.',
      );
    });
  });
}
