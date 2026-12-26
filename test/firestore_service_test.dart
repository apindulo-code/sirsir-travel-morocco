import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirsir_travel_morocco/services/firestore_service.dart';

void main() {
  group('FirestoreService profile operations', () {
    test('creates a UID-scoped profile with the selected language', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'user-a',
          email: 'a@example.com',
          displayName: 'Amina',
          phoneNumber: '+212600000001',
        ),
      );
      final firestore = FakeFirebaseFirestore();
      final service = FirestoreService(firestore: firestore, auth: auth);

      await service.saveCurrentUserProfile(preferredLanguage: 'fr');

      final snapshot = await firestore.collection('users').doc('user-a').get();
      expect(snapshot.exists, isTrue);
      expect(snapshot.data()?['uid'], 'user-a');
      expect(snapshot.data()?['displayName'], 'Amina');
      expect(snapshot.data()?['email'], 'a@example.com');
      expect(snapshot.data()?['phoneNumber'], '+212600000001');
      expect(snapshot.data()?['preferredLanguage'], 'fr');
      expect(snapshot.data()?['createdAt'], isNotNull);
      expect(snapshot.data()?['updatedAt'], isNotNull);
    });

    test('updates an existing profile without replacing its UID or email', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'user-a',
          email: 'a@example.com',
          displayName: 'Amina',
        ),
      );
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('users').doc('user-a').set({
        'uid': 'user-a',
        'email': 'a@example.com',
        'displayName': 'Old name',
        'phoneNumber': null,
        'preferredLanguage': 'ar',
        'createdAt': DateTime.utc(2026, 1, 1),
        'updatedAt': DateTime.utc(2026, 1, 1),
      });
      final service = FirestoreService(firestore: firestore, auth: auth);

      await service.saveCurrentUserProfile(
        displayName: 'Amina Updated',
        preferredLanguage: 'es',
      );

      final data = (await firestore.collection('users').doc('user-a').get()).data()!;
      expect(data['uid'], 'user-a');
      expect(data['email'], 'a@example.com');
      expect(data['displayName'], 'Amina Updated');
      expect(data['preferredLanguage'], 'es');
    });
  });

  group('FirestoreService account deletion', () {
    test('requires a recent sign-in before deleting account data', () async {
      final staleSignIn = DateTime.now().subtract(const Duration(minutes: 5));
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'user-stale',
          metadata: UserMetadata(
            staleSignIn.millisecondsSinceEpoch,
            staleSignIn.millisecondsSinceEpoch,
          ),
        ),
      );
      final service = FirestoreService(
        firestore: FakeFirebaseFirestore(),
        auth: auth,
      );

      await expectLater(
        service.deleteCurrentUserDataAndAccount(),
        throwsA(isA<StateError>()),
      );
      expect(auth.currentUser, isNotNull);
    });

    test('deletes more than 400 owned records in safe batches and preserves other users',
        () async {
      final recentSignIn = DateTime.now();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'user-a',
          email: 'a@example.com',
          metadata: UserMetadata(
            recentSignIn.millisecondsSinceEpoch,
            recentSignIn.millisecondsSinceEpoch,
          ),
        ),
      );
      final firestore = FakeFirebaseFirestore();
      final seed = firestore.batch();
      seed.set(firestore.collection('users').doc('user-a'), {'uid': 'user-a'});
      for (var index = 0; index < 405; index++) {
        seed.set(
          firestore.collection('bookings').doc('booking-$index'),
          {'userId': 'user-a'},
        );
      }
      seed.set(firestore.collection('bookings').doc('other-booking'), {
        'userId': 'user-b',
      });
      seed.set(firestore.collection('reviews').doc('review-a'), {
        'userId': 'user-a',
      });
      seed.set(firestore.collection('reviews').doc('review-b'), {
        'userId': 'user-a',
      });
      seed.set(firestore.collection('reviews').doc('other-review'), {
        'userId': 'user-b',
      });
      await seed.commit();

      final service = FirestoreService(firestore: firestore, auth: auth);
      await service.deleteCurrentUserDataAndAccount();

      expect(
        (await firestore.collection('users').doc('user-a').get()).exists,
        isFalse,
      );
      expect(
        (await firestore.collection('bookings')
            .where('userId', isEqualTo: 'user-a')
            .get()).docs,
        isEmpty,
      );
      expect(
        (await firestore.collection('reviews')
            .where('userId', isEqualTo: 'user-a')
            .get()).docs,
        isEmpty,
      );
      expect(
        (await firestore.collection('bookings')
            .where('userId', isEqualTo: 'user-b')
            .get()).docs,
        hasLength(1),
      );
      expect(
        (await firestore.collection('reviews')
            .where('userId', isEqualTo: 'user-b')
            .get()).docs,
        hasLength(1),
      );
      expect(auth.currentUser, isNull);
    });
  });

  group('FirestoreService reviews', () {
    test('creates a review and watches only the signed-in user records', () async {
      final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'user-a'));
      final firestore = FakeFirebaseFirestore();
      final service = FirestoreService(firestore: firestore, auth: auth);

      final id = await service.addReview(
        subjectId: 'tangier',
        subjectType: 'destination',
        rating: 5,
        comment: '  Excellent destination  ',
      );

      final data = (await firestore.collection('reviews').doc(id).get()).data()!;
      expect(data['userId'], 'user-a');
      expect(data['subjectId'], 'tangier');
      expect(data['rating'], 5);
      expect(data['comment'], 'Excellent destination');

      await firestore.collection('reviews').add({
        'userId': 'user-b',
        'subjectId': 'rabat',
        'subjectType': 'destination',
        'rating': 4,
        'comment': 'Other user',
      });
      final snapshot = await service.watchReviews().first;
      expect(snapshot.docs, hasLength(1));
      expect(snapshot.docs.single.data()['userId'], 'user-a');
    });

    test('rejects ratings outside the inclusive one-to-five range', () async {
      final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'user-a'));
      final service = FirestoreService(
        firestore: FakeFirebaseFirestore(),
        auth: auth,
      );

      await expectLater(
        service.addReview(
          subjectId: 'tangier',
          subjectType: 'destination',
          rating: 0,
          comment: 'Invalid',
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        service.addReview(
          subjectId: 'tangier',
          subjectType: 'destination',
          rating: 6,
          comment: 'Invalid',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  test('rejects all user-owned operations without an authenticated user', () async {
    final auth = MockFirebaseAuth();
    final service = FirestoreService(
      firestore: FakeFirebaseFirestore(),
      auth: auth,
    );

    await expectLater(service.saveCurrentUserProfile(), throwsA(isA<StateError>()));
    await expectLater(service.deleteCurrentUserDataAndAccount(), throwsA(isA<StateError>()));
    expect(() => service.watchReviews(), throwsA(isA<StateError>()));
    await expectLater(
      service.addReview(
        subjectId: 'tangier',
        subjectType: 'destination',
        rating: 5,
        comment: 'No session',
      ),
      throwsA(isA<StateError>()),
    );
  });
}
