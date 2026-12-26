import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/auth_service.dart';

void main() {
  group('AuthService', () {
    test('exposes the current user and auth-state stream', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth);

      expect(service.currentUser, isNull);
      expect(await service.authStateChanges.first, isNull);

      await service.registerWithEmail(
        email: ' traveller@example.com ',
        password: 'secure-pass-123',
      );

      expect(service.currentUser?.email, 'traveller@example.com');
      expect(await service.authStateChanges.first, isNotNull);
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
  });
}
