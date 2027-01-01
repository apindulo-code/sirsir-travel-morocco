import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

const _projectId = 'demo-sirsir-travel-morocco';
const _phoneNumber = '+16505550101';
const _emulatorHost = '127.0.0.1';
const _emulatorPort = 9099;
const _apiKey = 'fake-api-key';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('phone credential signs in through Firebase Auth Emulator',
      (_) async {
    debugPrint('AUTH: initializing Firebase Core');
    final app = await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: _apiKey,
        appId: '1:1234567890:android:abcdef123456',
        messagingSenderId: '1234567890',
        projectId: _projectId,
      ),
    ).timeout(const Duration(seconds: 45));
    debugPrint('AUTH: Firebase app initialized');
    final auth = FirebaseAuth.instanceFor(app: app);
    await auth
        .useAuthEmulator(_emulatorHost, _emulatorPort)
        .timeout(const Duration(seconds: 20));
    await auth.signOut().timeout(const Duration(seconds: 15));
    debugPrint('AUTH: SDK connected to local Auth Emulator');

    // Ask the local Auth Emulator for a verification session directly. The
    // Android SDK still performs the PhoneAuthCredential sign-in below; this
    // avoids Play Integrity/reCAPTCHA and the flaky native SMS callback path.
    final sendCodeUri = Uri.parse(
      'http://$_emulatorHost:$_emulatorPort/identitytoolkit.googleapis.com/v1/accounts:sendVerificationCode?key=$_apiKey',
    );
    final sendResponse = await http.post(
      sendCodeUri,
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'phoneNumber': _phoneNumber}),
    ).timeout(const Duration(seconds: 15));
    expect(sendResponse.statusCode, 200, reason: sendResponse.body);
    debugPrint('AUTH: emulator verification session created');
    final sendPayload = jsonDecode(sendResponse.body) as Map<String, dynamic>;
    final verificationId = sendPayload['sessionInfo'] as String?;
    expect(verificationId, isNotNull);
    expect(verificationId, isNotEmpty);

    // The code is generated locally by the emulator; no carrier SMS is sent.
    final codesUri = Uri.parse(
      'http://$_emulatorHost:$_emulatorPort/emulator/v1/projects/$_projectId/verificationCodes',
    );
    String? smsCode;
    for (var attempt = 0; attempt < 20 && smsCode == null; attempt++) {
      final response = await http.get(codesUri).timeout(
        const Duration(seconds: 10),
      );
      expect(response.statusCode, 200, reason: response.body);
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final codes = payload['verificationCodes'] as List<dynamic>? ?? [];
      for (final item in codes) {
        if (item is Map<String, dynamic> &&
            item['phoneNumber'] == _phoneNumber) {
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
    expect(smsCode, isNotNull,
        reason: 'Auth Emulator did not expose an SMS code');

    debugPrint('AUTH: local SMS code retrieved');
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId!,
      smsCode: smsCode!,
    );
    final result = await auth.signInWithCredential(credential)
        .timeout(const Duration(seconds: 20));

    debugPrint('AUTH: native Firebase SDK accepted phone credential');
    expect(result.user, isNotNull);
    expect(auth.currentUser, isNotNull);
    expect(auth.currentUser!.phoneNumber, _phoneNumber);

    await auth.signOut().timeout(const Duration(seconds: 15));
  });
}
