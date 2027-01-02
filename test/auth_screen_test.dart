import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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


  testWidgets('maps Firebase authentication error codes to localized safe messages',
      (tester) async {
    const failures = <({String code, String message})>[
      (code: 'invalid-email', message: 'Invalid email address format.'),
      (code: 'user-not-found', message: 'The sign-in details are incorrect.'),
      (code: 'invalid-credential', message: 'The sign-in details are incorrect.'),
      (code: 'wrong-password', message: 'Incorrect password.'),
      (code: 'email-already-in-use', message: 'This email is already registered.'),
      (code: 'weak-password', message: 'Choose a password with at least 6 characters.'),
      (code: 'too-many-requests', message: 'Too many attempts. Try again later.'),
      (code: 'operation-not-allowed', message: 'This sign-in method is not enabled in Firebase settings.'),
      (code: 'invalid-phone-number', message: 'Invalid phone number. Include the country code, such as +212.'),
      (code: 'quota-exceeded', message: 'The verification message limit has been reached. Try again later.'),
      (code: 'unknown-code', message: 'Could not complete the operation. Check your settings and connection.'),
    ];

    for (final failure in failures) {
      final failingAuth = MockFirebaseAuth();
      authService = _FailingAuthService(
        FirebaseAuthException(code: failure.code),
        failingAuth,
      );
      firestoreService = FirestoreService(firestore: firestore, auth: failingAuth);

      await tester.pumpWidget(app());
      await tester.enterText(find.byType(TextFormField).at(0), 'person@example.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'secure-pass-123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(failure.message), findsOneWidget, reason: failure.code);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });


  testWidgets('shows a safe message when password reset fails unexpectedly',
      (tester) async {
    final failingAuth = MockFirebaseAuth();
    authService = _UnexpectedPasswordResetAuthService(failingAuth);
    firestoreService = FirestoreService(firestore: firestore, auth: failingAuth);

    await tester.pumpWidget(app());
    await tester.enterText(
      find.byType(TextFormField).first,
      'traveller@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('Could not send the password-reset link. Please try again.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a safe message when password reset is rejected by Firebase',
      (tester) async {
    final failingAuth = MockFirebaseAuth();
    authService = _FailingPasswordResetAuthService(
      FirebaseAuthException(code: 'user-not-found'),
      failingAuth,
    );
    firestoreService = FirestoreService(firestore: firestore, auth: failingAuth);

    await tester.pumpWidget(app());
    await tester.enterText(
      find.byType(TextFormField).first,
      'missing@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('The sign-in details are incorrect.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the Firebase quota message when phone verification fails',
      (tester) async {
    final failingAuth = MockFirebaseAuth();
    authService = _PhoneVerificationFailingAuthService(failingAuth);
    firestoreService = FirestoreService(firestore: firestore, auth: failingAuth);

    await tester.pumpWidget(app());
    await tester.tap(find.text('Phone number'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '+212600000000');
    await tester.tap(find.text('Send verification code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('The verification message limit has been reached. Try again later.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });


  testWidgets('shows a recoverable message when registration profile persistence fails',
      (tester) async {
    final testAuth = MockFirebaseAuth();
    authService = AuthService(auth: testAuth);
    firestoreService = _FailingProfileFirestoreService(firestore, testAuth);

    await tester.pumpWidget(app());
    await tester.tap(find.text('Create account').first);
    await tester.pump();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Amina');
    await tester.enterText(fields.at(1), 'amina@example.com');
    await tester.enterText(fields.at(2), 'secure-pass-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('account was created, but your profile could not be saved'),
        findsOneWidget);
    expect(testAuth.currentUser?.email, 'amina@example.com');
    expect(tester.takeException(), isNull);
  });

  testWidgets('allows sign-in to continue when profile refresh fails',
      (tester) async {
    final testAuth = MockFirebaseAuth();
    await testAuth.createUserWithEmailAndPassword(
      email: 'traveller@example.com',
      password: 'secure-pass-123',
    );
    await testAuth.signOut();
    authService = AuthService(auth: testAuth);
    firestoreService = _FailingProfileFirestoreService(firestore, testAuth);

    await tester.pumpWidget(app());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'traveller@example.com');
    await tester.enterText(fields.at(1), 'secure-pass-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('signed in, but your profile could not be updated'),
        findsOneWidget);
    expect(testAuth.currentUser?.email, 'traveller@example.com');
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a safe message for an unexpected email sign-in failure',
      (tester) async {
    final testAuth = MockFirebaseAuth();
    authService = _UnexpectedSignInAuthService(testAuth);
    firestoreService = FirestoreService(firestore: firestore, auth: testAuth);

    await tester.pumpWidget(app());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'traveller@example.com');
    await tester.enterText(fields.at(1), 'secure-pass-123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('An unexpected error occurred. Please try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switches to SMS code entry after the verification callback',
      (tester) async {
    final testAuth = MockFirebaseAuth();
    authService = _CodeSentAuthService(testAuth);
    firestoreService = FirestoreService(firestore: firestore, auth: testAuth);

    await tester.pumpWidget(app());
    await tester.tap(find.text('Phone number'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '+212600000000');
    await tester.tap(find.text('Send verification code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('SMS code'), findsOneWidget);
    expect(find.text('Verify code'), findsOneWidget);
    expect(find.text('A verification code was sent by SMS.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });


  testWidgets('rejects an SMS code shorter than six digits before authentication',
      (tester) async {
    final testAuth = MockFirebaseAuth();
    authService = _CodeSentAuthService(testAuth);
    firestoreService = FirestoreService(firestore: firestore, auth: testAuth);

    await tester.pumpWidget(app());
    await tester.tap(find.text('Phone number'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '+212600000000');
    await tester.tap(find.text('Send verification code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField).last, '123');
    await tester.tap(find.text('Verify code'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the 6-digit verification code.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('maps an invalid SMS verification code to a safe Firebase message',
      (tester) async {
    final testAuth = MockFirebaseAuth();
    authService = _FailingSmsCodeAuthService(testAuth);
    firestoreService = FirestoreService(firestore: firestore, auth: testAuth);

    await tester.pumpWidget(app());
    await tester.tap(find.text('Phone number'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '+212600000000');
    await tester.tap(find.text('Send verification code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verify code'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('The verification code is incorrect or has expired.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}

class _FailingAuthService extends AuthService {
  _FailingAuthService(this.failure, MockFirebaseAuth auth) : super(auth: auth);

  final FirebaseAuthException failure;

  @override
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw failure;
  }
}

 
class _FailingPasswordResetAuthService extends AuthService {
  _FailingPasswordResetAuthService(this.failure, MockFirebaseAuth auth)
      : super(auth: auth);

  final FirebaseAuthException failure;

  @override
  Future<void> sendPasswordReset(String email) async {
    throw failure;
  }
}

class _UnexpectedPasswordResetAuthService extends AuthService {
  _UnexpectedPasswordResetAuthService(MockFirebaseAuth auth) : super(auth: auth);

  @override
  Future<void> sendPasswordReset(String email) async {
    throw StateError('simulated storage/network failure');
  }
}

class _PhoneVerificationFailingAuthService extends AuthService {
  _PhoneVerificationFailingAuthService(MockFirebaseAuth auth) : super(auth: auth);

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(PhoneAuthCredential credential)
        onVerificationCompleted,
    required void Function(FirebaseAuthException error) onVerificationFailed,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    void Function(String verificationId)? onCodeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) async {
    onVerificationFailed(
      FirebaseAuthException(code: 'quota-exceeded'),
    );
  }
}

class _FailingProfileFirestoreService extends FirestoreService {
  _FailingProfileFirestoreService(
    FakeFirebaseFirestore firestore,
    MockFirebaseAuth auth,
  ) : super(firestore: firestore, auth: auth);

  @override
  Future<void> saveCurrentUserProfile({
    String? displayName,
    String? preferredLanguage,
  }) async {
    throw StateError('simulated profile write failure');
  }
}

class _UnexpectedSignInAuthService extends AuthService {
  _UnexpectedSignInAuthService(MockFirebaseAuth auth) : super(auth: auth);

  @override
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw StateError('simulated unexpected authentication failure');
  }
}

class _CodeSentAuthService extends AuthService {
  _CodeSentAuthService(MockFirebaseAuth auth) : super(auth: auth);

  @override
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(PhoneAuthCredential credential) onVerificationCompleted,
    required void Function(FirebaseAuthException error) onVerificationFailed,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    void Function(String verificationId)? onCodeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) async {
    onCodeSent('test-verification-id', 7);
  }
}

class _FailingSmsCodeAuthService extends _CodeSentAuthService {
  _FailingSmsCodeAuthService(MockFirebaseAuth auth) : super(auth);

  @override
  Future<UserCredential> signInWithSmsCode({
    required String verificationId,
    required String smsCode,
  }) async {
    throw FirebaseAuthException(code: 'invalid-verification-code');
  }
}
