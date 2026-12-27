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

  testWidgets('registers a new user and persists the UID-scoped profile',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Create account').first);
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Amina');
    await tester.enterText(fields.at(1), 'amina@example.com');
    await tester.enterText(fields.at(2), 'secure-pass-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final user = auth.currentUser;
    expect(user?.email, 'amina@example.com');
    final profile = await firestore.collection('users').doc(user!.uid).get();
    expect(profile.exists, isTrue);
    expect(profile.data()?['displayName'], 'Amina');
    expect(profile.data()?['preferredLanguage'], 'en');
  });

  testWidgets('signs in with valid credentials and refreshes the profile',
      (tester) async {
    await auth.createUserWithEmailAndPassword(
      email: 'traveller@example.com',
      password: 'secure-pass-123',
    );
    await auth.signOut();

    await tester.pumpWidget(app());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'traveller@example.com');
    await tester.enterText(fields.at(1), 'secure-pass-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(auth.currentUser?.email, 'traveller@example.com');
    final profile = await firestore
        .collection('users')
        .doc(auth.currentUser!.uid)
        .get();
    expect(profile.exists, isTrue);
    expect(profile.data()?['preferredLanguage'], 'en');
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

  testWidgets('sends a password reset request for a valid email', (tester) async {
    await tester.pumpWidget(app());
    await tester.enterText(find.byType(TextFormField).first, 'traveller@example.com');
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('A password-reset link has been sent to your email.'),
      findsOneWidget,
    );
    expect(auth.currentUser, isNull);
  });

  testWidgets('authenticated account exposes privacy information and safe deletion confirmation', (tester) async {
    await auth.createUserWithEmailAndPassword(
      email: 'account@example.com',
      password: 'secure-pass-123',
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('account@example.com'), findsOneWidget);
    await tester.tap(find.text('App information'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Terms of use'), findsOneWidget);

    await tester.tap(find.text('Delete my account and data'));
    await tester.pumpAndSettle();
    expect(find.text('Permanently delete your account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(auth.currentUser?.email, 'account@example.com');
    expect(find.text('Permanently delete your account?'), findsNothing);
  });

  testWidgets('authenticated account can sign out without deleting its profile', (tester) async {
    await auth.createUserWithEmailAndPassword(
      email: 'logout@example.com',
      password: 'secure-pass-123',
    );
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AuthScreen(
                language: 'en',
                authService: authService,
                firestoreService: firestoreService,
              )),
            ),
            child: const Text('Open account'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open account'));
    await tester.pumpAndSettle();
    expect(find.text('logout@example.com'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
    expect(find.text('Open account'), findsOneWidget);
  });


  testWidgets('authenticated account opens both legal documents', (tester) async {
    await auth.createUserWithEmailAndPassword(
      email: 'legal@example.com',
      password: 'secure-pass-123',
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('App information'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy policy'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terms of use'));
    await tester.pumpAndSettle();
    expect(find.text('Terms of use'), findsOneWidget);
  });

  testWidgets('unverified account offers email verification resend', (tester) async {
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(
        email: 'unverified@example.com',
        isEmailVerified: false,
      ),
    );
    authService = AuthService(auth: auth);
    firestoreService = FirestoreService(firestore: firestore, auth: auth);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Resend verification email'), findsOneWidget);
    await tester.tap(find.text('Resend verification email'));
    await tester.pumpAndSettle();
    expect(find.text('Verification email sent.'), findsOneWidget);
  });

}
