import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

const _projectId = 'demo-sirsir-travel-morocco';
const _phoneNumber = '+16505550101';
const _emulatorHost = '10.0.2.2';
const _emulatorPort = 9099;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native phone verification signs in through Firebase Auth Emulator',
      (_) async {
    final app = await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'fake-api-key',
        appId: '1:1234567890:android:abcdef123456',
        messagingSenderId: '1234567890',
        projectId: _projectId,
      ),
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    await auth.useAuthEmulator(_emulatorHost, _emulatorPort);
    await auth.signOut();
    // Skip Play Integrity/reCAPTCHA only in this emulator integration test.
    // Firebase documents this setting for Android phone-auth emulator tests.
    await auth.setSettings(appVerificationDisabledForTesting: true);

    final codeSent = Completer<String>();
    final verificationFailed = Completer<FirebaseAuthException>();

    await auth.verifyPhoneNumber(
      phoneNumber: _phoneNumber,
      timeout: const Duration(seconds: 30),
      verificationCompleted: (_) {
        // Keep the explicit codeSent -> credential path under test.
      },
      verificationFailed: (error) {
        if (!verificationFailed.isCompleted) {
          verificationFailed.complete(error);
        }
      },
      codeSent: (verificationId, _) {
        if (!codeSent.isCompleted) codeSent.complete(verificationId);
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!codeSent.isCompleted) codeSent.complete(verificationId);
      },
    );

    final verificationId = await Future.any<String>([
      codeSent.future.timeout(const Duration(seconds: 45)),
      verificationFailed.future.then<String>((error) => throw error),
    ]);
    expect(verificationId, isNotEmpty);

    // Auth Emulator deliberately generates a fresh code per request. Retrieve
    // it from the emulator-only REST endpoint; no carrier SMS is sent.
    String? smsCode;
    final codesUri = Uri.parse(
      'http://$_emulatorHost:$_emulatorPort/emulator/v1/projects/$_projectId/verificationCodes',
    );
    for (var attempt = 0; attempt < 20 && smsCode == null; attempt++) {
      final response = await http.get(codesUri);
      expect(response.statusCode, 200, reason: response.body);
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final codes = payload['verificationCodes'] as List<dynamic>? ?? [];
      for (final item in codes) {
        if (item is Map<String, dynamic> &&
            item['phoneNumber'] == _phoneNumber) {
          // Auth Emulator versions have exposed this field as either
          // "code" (current REST payload) or "sessionCode" (documented
          // payload). Accept both without hard-coding a verification code.
          final candidate = item['code'] ?? item['sessionCode'];
          if (candidate is String && candidate.isNotEmpty) {
            smsCode = candidate;
            break;
          }
        }
      }
      if (smsCode == null) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
    expect(smsCode, isNotNull, reason: 'Auth Emulator did not expose an SMS code');

    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode!,
    );
    final result = await auth.signInWithCredential(credential);

    expect(result.user, isNotNull);
    expect(auth.currentUser, isNotNull);
    expect(auth.currentUser!.phoneNumber, _phoneNumber);

    await auth.signOut();
    // Firebase's default app cannot be deleted through the Android
    // method channel; the isolated test process owns its lifetime.
  });
}
