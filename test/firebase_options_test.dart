import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/firebase_options.dart';

void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('selects the Android Firebase configuration on Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    final options = DefaultFirebaseOptions.currentPlatform;

    expect(options, DefaultFirebaseOptions.android);
    expect(options.projectId, 'sirsir-travel-morocco');
    expect(options.appId, startsWith('1:881046533648:android:'));
  });

  test('rejects unsupported native platforms instead of silently using Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(
      () => DefaultFirebaseOptions.currentPlatform,
      throwsA(isA<UnsupportedError>().having(
        (error) => error.message,
        'message',
        contains('Android and Web only'),
      )),
    );
  });

  test('keeps the web Firebase configuration explicitly scoped to the project', () {
    expect(DefaultFirebaseOptions.web.projectId, 'sirsir-travel-morocco');
    expect(DefaultFirebaseOptions.web.authDomain,
        'sirsir-travel-morocco.firebaseapp.com');
    expect(DefaultFirebaseOptions.web.appId, startsWith('1:881046533648:web:'));
  });
}
