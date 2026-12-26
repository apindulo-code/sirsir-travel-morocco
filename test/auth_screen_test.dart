import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/screens/auth_screen.dart';
import 'package:sirsir_travel_morocco/services/auth_service.dart';
import 'package:sirsir_travel_morocco/services/firestore_service.dart';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late AuthService authService;
  late FirestoreService firestoreService;

  setUp(() {
    auth = MockFirebaseAuth();
    firestore = FakeFirebaseFirestore();
    authService = AuthService(auth: auth);
    firestoreService = FirestoreService(firestore: firestore, auth: auth);
  });

  Widget app() => MaterialApp(
        home: AuthScreen(
          language: 'en',
          authService: authService,
          firestoreService: firestoreService,
        ),
      );

  testWidgets('renders account creation and sign-in controls without Firebase setup',
      (tester) async {
    await tester.pumpWidget(app());

    expect(find.text('SirSir account'), findsOneWidget);
    expect(find.text('Create an account and keep your trips together'), findsOneWidget);
    expect(find.text('Email'), findsNWidgets(2));
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Privacy and terms'), findsOneWidget);
  });

  testWidgets('shows email and password validation before calling Firebase',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
    expect(auth.currentUser, isNull);
  });

  testWidgets('validates the full name when registration is selected',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Create account').first);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();

    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
    expect(auth.currentUser, isNull);
  });

  testWidgets('shows a clear message when phone verification is requested empty',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Phone number'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send verification code'));
    await tester.pump();

    expect(
      find.text('Enter your phone number with the country code, for example +212600000000.'),
      findsOneWidget,
    );
    expect(auth.currentUser, isNull);
  });

  testWidgets('password reset reports an empty email instead of sending a request',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();

    expect(find.text('Enter your email address first.'), findsOneWidget);
    expect(auth.currentUser, isNull);
  });
}
