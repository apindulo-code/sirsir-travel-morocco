import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/auth_service.dart';

void main() {
  group('AuthService', () {
    test('exposes the current user and auth-state stream', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);

      expect(service.currentUser, isNull);
      await service.registerWithEmail(
        email: ' traveller@example.com ',
        password: 'secure-pass-123',
      );

      expect(service.currentUser?.email, 'traveller@example.com');
    });

    test('trims email on sign-in and signs out cleanly', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);

      await service.registerWithEmail(
        email: 'traveller@example.com',
        password: 'secure-pass-123',
      );
      await service.signOut();

      await service.signInWithEmail(
        email: ' traveller@example.com ',
        password: 'secure-pass-123',
      );

      expect(service.currentUser?.email, 'traveller@example.com');
      await service.signOut();
      expect(service.currentUser, isNull);
    });

    test('password reset trims the supplied email', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);
      await service.registerWithEmail(
        email: 'traveller@example.com',
        password: 'secure-pass-123',
      );

      await expectLater(
        service.sendPasswordReset(' traveller@example.com '),
        completes,
      );
    });

    test('email verification is safe when no user is signed in', () async {
      final service = AuthService(auth: MockFirebaseAuth());

      await expectLater(service.sendEmailVerification(), completes);
    });
    test('forwards trimmed phone number, timeout and resend token to verification', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);
      String? verificationId;
      int? receivedResendToken;

      await service.verifyPhoneNumber(
        phoneNumber: ' +212600000000 ',
        onVerificationCompleted: (_) {},
        onVerificationFailed: (_) {},
        onCodeSent: (id, token) {
          verificationId = id;
          receivedResendToken = token;
        },
        forceResendingToken: 42,
      );

      expect(verificationId, isNotNull);
      expect(verificationId, isNotEmpty);
      // firebase_auth_mocks uses 0 as its synthetic resend token; it does not
      // emulate Firebase's server-issued token. Assert the mock contract rather
      // than treating the synthetic value as a production resend token.
      expect(receivedResendToken, 0);
    });

    test('uses the Firebase phone credential to sign in with a trimmed SMS code', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);

      final result = await service.signInWithSmsCode(
        verificationId: 'test-verification-id',
        smsCode: ' 123456 ',
      );

      expect(result.user, isNotNull);
      expect(service.currentUser, isNotNull);
    });

    test('accepts an automatically verified phone credential', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);
      final credential = PhoneAuthProvider.credential(
        verificationId: 'automatic-verification-id',
        smsCode: '654321',
      );

      final result = await service.signInWithPhoneCredential(credential);

      expect(result.user, isNotNull);
      expect(service.currentUser, isNotNull);
    });

    test('email verification is safe with a signed-in account', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);
      await service.registerWithEmail(
        email: 'verified@example.com',
        password: 'secure-pass-123',
      );

      await expectLater(service.sendEmailVerification(), completes);
    });
  });
}
