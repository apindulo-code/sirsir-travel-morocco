import fs from 'node:fs';
import test, { before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  collection,
  query,
  where,
  doc,
  getDoc,
  getDocs,
  setDoc,
  addDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} from 'firebase/firestore';

const projectId = 'demo-sirsir-travel-morocco';
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync('firestore.rules', 'utf8'),
    },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
});

after(async () => {
  await env.cleanup();
});

const profile = (uid) => ({
  uid,
  displayName: 'Test User',
  email: 'test@example.com',
  phoneNumber: null,
  preferredLanguage: 'ar',
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
});

test('unauthenticated users cannot read or write private profiles', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'users/user-a')));
  await assertFails(setDoc(doc(db, 'users/user-a'), profile('user-a')));
});

test('a user can create and read their own profile but not another profile', async () => {
  const db = env.authenticatedContext('user-a').firestore();
  await assertSucceeds(setDoc(doc(db, 'users/user-a'), profile('user-a')));
  await assertSucceeds(getDoc(doc(db, 'users/user-a')));
  await assertFails(getDoc(doc(db, 'users/user-b')));
});

test('users cannot create untracked subcollections under their profile', async () => {
  const db = env.authenticatedContext('user-a').firestore();
  await assertFails(setDoc(
    doc(db, 'users/user-a/private-data/secret'),
    { note: 'This path is not part of the supported user data model' },
  ));
});

test('public travel catalog is readable but never writable from a client', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertSucceeds(getDocs(collection(db, 'destinations')));
  await assertFails(setDoc(doc(db, 'destinations/new-place'), { name: 'Injected' }));
});

test('reviews are private to their author and validated', async () => {
  const ownerDb = env.authenticatedContext('user-a').firestore();
  const otherDb = env.authenticatedContext('user-b').firestore();
  const created = await assertSucceeds(addDoc(collection(ownerDb, 'reviews'), {
    userId: 'user-a',
    subjectId: 'destination-1',
    subjectType: 'destination',
    rating: 5,
    comment: 'Good place',
    createdAt: serverTimestamp(),
  }));
  await assertSucceeds(getDoc(doc(ownerDb, 'reviews', created.id)));
  await assertFails(getDoc(doc(otherDb, 'reviews', created.id)));
  await assertFails(addDoc(collection(ownerDb, 'reviews'), {
    userId: 'user-a',
    subjectId: 'destination-1',
    subjectType: 'destination',
    rating: 6,
    comment: 'Invalid rating',
    createdAt: serverTimestamp(),
  }));
});


test('profile updates are owner-only and restricted to approved fields', async () => {
  const ownerDb = env.authenticatedContext('user-a').firestore();
  const otherDb = env.authenticatedContext('user-b').firestore();
  const ownerProfile = doc(ownerDb, 'users/user-a');

  await assertSucceeds(setDoc(ownerProfile, profile('user-a')));
  await assertSucceeds(updateDoc(ownerProfile, {
    displayName: 'Updated User',
    updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(doc(otherDb, 'users/user-a'), {
    displayName: 'Unauthorized edit',
    updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(ownerProfile, { uid: 'user-b' }));
});

test('review changes and deletion are restricted to the review owner', async () => {
  const ownerDb = env.authenticatedContext('user-a').firestore();
  const otherDb = env.authenticatedContext('user-b').firestore();
  const created = await assertSucceeds(addDoc(collection(ownerDb, 'reviews'), {
    userId: 'user-a',
    subjectId: 'destination-1',
    subjectType: 'destination',
    rating: 4,
    comment: 'Initial review',
    createdAt: serverTimestamp(),
  }));
  const ownerReview = doc(ownerDb, 'reviews', created.id);

  await assertFails(updateDoc(doc(otherDb, 'reviews', created.id), {
    rating: 1,
    comment: 'Unauthorized edit',
  }));
  await assertSucceeds(updateDoc(ownerReview, {
    rating: 5,
    comment: 'Updated review',
  }));
  await assertFails(updateDoc(ownerReview, { userId: 'user-b' }));
  await assertFails(deleteDoc(doc(otherDb, 'reviews', created.id)));
  await assertSucceeds(deleteDoc(ownerReview));
});


test('transport providers and travel news are public read-only collections', async () => {
  const anonymousDb = env.unauthenticatedContext().firestore();
  const userDb = env.authenticatedContext('user-a').firestore();

  await assertSucceeds(getDocs(collection(anonymousDb, 'transport_providers')));
  await assertSucceeds(getDocs(collection(anonymousDb, 'travel_news')));
  await assertSucceeds(getDocs(collection(userDb, 'transport_providers')));
  await assertSucceeds(getDocs(collection(userDb, 'travel_news')));

  await assertFails(setDoc(doc(anonymousDb, 'transport_providers/injected'), {
    name: 'Injected provider',
  }));
  await assertFails(setDoc(doc(userDb, 'transport_providers/injected'), {
    name: 'Injected provider',
  }));
  await assertFails(setDoc(doc(anonymousDb, 'travel_news/injected'), {
    title: 'Injected news',
  }));
  await assertFails(setDoc(doc(userDb, 'travel_news/injected'), {
    title: 'Injected news',
  }));
});

test('profile deletion is allowed only to the profile owner', async () => {
  const ownerDb = env.authenticatedContext('user-a').firestore();
  const otherDb = env.authenticatedContext('user-b').firestore();

  await assertSucceeds(setDoc(doc(ownerDb, 'users/user-a'), profile('user-a')));
  await assertFails(deleteDoc(doc(otherDb, 'users/user-a')));
  await assertSucceeds(deleteDoc(doc(ownerDb, 'users/user-a')));
  const deletedProfile = await assertSucceeds(getDoc(doc(ownerDb, 'users/user-a')));
  assert.equal(deletedProfile.exists(), false);
});

test('profile creation rejects unsupported languages and unexpected fields', async () => {
  const db = env.authenticatedContext('user-a').firestore();

  await assertFails(setDoc(doc(db, 'users/user-a'), {
    ...profile('user-a'),
    preferredLanguage: 'de',
  }));
  await assertFails(setDoc(doc(db, 'users/user-a'), {
    ...profile('user-a'),
    isAdmin: true,
  }));
});

test('legacy booking documents are read-delete only; new booking writes are denied', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'bookings/legacy-record'), {
      userId: 'user-a',
      status: 'requested',
    });
  });
  const ownerDb = env.authenticatedContext('user-a').firestore();
  const otherDb = env.authenticatedContext('user-b').firestore();
  await assertSucceeds(getDoc(doc(ownerDb, 'bookings/legacy-record')));
  await assertFails(getDoc(doc(otherDb, 'bookings/legacy-record')));
  await assertFails(addDoc(collection(ownerDb, 'bookings'), {
    userId: 'user-a',
    status: 'requested',
  }));
  await assertFails(updateDoc(doc(ownerDb, 'bookings/legacy-record'), {
    status: 'confirmed',
  }));
  await assertSucceeds(deleteDoc(doc(ownerDb, 'bookings/legacy-record')));
});


test('public travel collections do not expose nested documents', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'destinations/place-1/private/secret'), {
      note: 'Nested private data',
    });
    await setDoc(doc(db, 'transport_providers/provider-1/private/secret'), {
      note: 'Nested private data',
    });
    await setDoc(doc(db, 'travel_news/story-1/private/secret'), {
      note: 'Nested private data',
    });
  });

  const anonymousDb = env.unauthenticatedContext().firestore();
  const signedInDb = env.authenticatedContext('user-a').firestore();
  const nestedPaths = [
    'destinations/place-1/private/secret',
    'transport_providers/provider-1/private/secret',
    'travel_news/story-1/private/secret',
  ];

  for (const path of nestedPaths) {
    await assertFails(getDoc(doc(anonymousDb, path)));
    await assertFails(getDoc(doc(signedInDb, path)));
    await assertFails(setDoc(doc(anonymousDb, path), {
      note: 'Attempted public nested write',
    }));
    await assertFails(setDoc(doc(signedInDb, path), {
      note: 'Attempted authenticated nested write',
    }));
  }
});

test('unknown collections remain denied to anonymous and authenticated clients', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'internal_config/private'), {
      secret: 'emulator-only fixture',
    });
  });

  const anonymousDb = env.unauthenticatedContext().firestore();
  const signedInDb = env.authenticatedContext('user-a').firestore();

  await assertFails(getDoc(doc(anonymousDb, 'internal_config/private')));
  await assertFails(getDoc(doc(signedInDb, 'internal_config/private')));
  await assertFails(setDoc(doc(anonymousDb, 'internal_config/new'), {
    value: 'not allowed',
  }));
  await assertFails(setDoc(doc(signedInDb, 'internal_config/new'), {
    value: 'not allowed',
  }));
});


test('review queries must constrain results to the authenticated owner', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'reviews/review-a'), {
      userId: 'user-a',
      subjectId: 'destination-1',
      subjectType: 'destination',
      rating: 5,
      comment: 'Owner review',
      createdAt: new Date(),
    });
    await setDoc(doc(db, 'reviews/review-b'), {
      userId: 'user-b',
      subjectId: 'destination-2',
      subjectType: 'destination',
      rating: 4,
      comment: 'Other review',
      createdAt: new Date(),
    });
  });

  const ownerDb = env.authenticatedContext('user-a').firestore();
  const otherDb = env.authenticatedContext('user-b').firestore();

  const ownerQuery = query(
    collection(ownerDb, 'reviews'),
    where('userId', '==', 'user-a'),
  );
  const otherOwnerQuery = query(
    collection(otherDb, 'reviews'),
    where('userId', '==', 'user-b'),
  );
  const crossOwnerQuery = query(
    collection(otherDb, 'reviews'),
    where('userId', '==', 'user-a'),
  );

  const ownerResults = await assertSucceeds(getDocs(ownerQuery));
  assert.equal(ownerResults.size, 1);
  assert.equal(ownerResults.docs[0].id, 'review-a');

  const otherResults = await assertSucceeds(getDocs(otherOwnerQuery));
  assert.equal(otherResults.size, 1);
  assert.equal(otherResults.docs[0].id, 'review-b');

  await assertFails(getDocs(collection(ownerDb, 'reviews')));
  await assertFails(getDocs(crossOwnerQuery));
});

test('clients cannot list nested collections below public or private documents', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'destinations/place-1/private/secret'), {
      note: 'Nested fixture',
    });
    await setDoc(doc(db, 'users/user-a/private-data/secret'), {
      note: 'Private nested fixture',
    });
  });

  const anonymousDb = env.unauthenticatedContext().firestore();
  const ownerDb = env.authenticatedContext('user-a').firestore();

  await assertFails(getDocs(collection(
    anonymousDb,
    'destinations/place-1/private',
  )));
  await assertFails(getDocs(collection(
    ownerDb,
    'destinations/place-1/private',
  )));
  await assertFails(getDocs(collection(
    ownerDb,
    'users/user-a/private-data',
  )));
});

test('profile and review field length boundaries are enforced', async () => {
  const ownerDb = env.authenticatedContext('user-a').firestore();

  await assertSucceeds(setDoc(doc(ownerDb, 'users/user-a'), {
    ...profile('user-a'),
    displayName: 'x'.repeat(100),
  }));
  await assertFails(setDoc(doc(ownerDb, 'users/user-a'), {
    ...profile('user-a'),
    displayName: 'x'.repeat(101),
  }));

  await assertSucceeds(addDoc(collection(ownerDb, 'reviews'), {
    userId: 'user-a',
    subjectId: 's'.repeat(128),
    subjectType: 'destination',
    rating: 5,
    comment: 'c'.repeat(1000),
    createdAt: serverTimestamp(),
  }));
  await assertFails(addDoc(collection(ownerDb, 'reviews'), {
    userId: 'user-a',
    subjectId: 's'.repeat(129),
    subjectType: 'destination',
    rating: 5,
    comment: 'Valid comment',
    createdAt: serverTimestamp(),
  }));
  await assertFails(addDoc(collection(ownerDb, 'reviews'), {
    userId: 'user-a',
    subjectId: 'destination-1',
    subjectType: 'destination',
    rating: 5,
    comment: 'c'.repeat(1001),
    createdAt: serverTimestamp(),
  }));
});


test('profile email and phone fields enforce bounded lengths', async () => {
  const validDb = env.authenticatedContext('email-phone-valid').firestore();
  const longEmailDb = env.authenticatedContext('email-too-long').firestore();
  const longPhoneDb = env.authenticatedContext('phone-too-long').firestore();

  await assertSucceeds(setDoc(doc(validDb, 'users/email-phone-valid'), {
    ...profile('email-phone-valid'),
    email: 'e'.repeat(254),
    phoneNumber: '1'.repeat(32),
  }));

  await assertFails(setDoc(doc(longEmailDb, 'users/email-too-long'), {
    ...profile('email-too-long'),
    email: 'e'.repeat(255),
  }));

  await assertFails(setDoc(doc(longPhoneDb, 'users/phone-too-long'), {
    ...profile('phone-too-long'),
    phoneNumber: '1'.repeat(33),
  }));
});

test('profile creation and updates require server timestamps', async () => {
  const forgedCreatedDb = env.authenticatedContext('forged-created-at').firestore();
  const forgedUpdatedDb = env.authenticatedContext('forged-updated-at').firestore();
  const validDb = env.authenticatedContext('valid-timestamps').firestore();

  await assertFails(setDoc(doc(forgedCreatedDb, 'users/forged-created-at'), {
    ...profile('forged-created-at'),
    createdAt: new Date(0),
  }));

  await assertFails(setDoc(doc(forgedUpdatedDb, 'users/forged-updated-at'), {
    ...profile('forged-updated-at'),
    updatedAt: new Date(0),
  }));

  const ownerProfile = doc(validDb, 'users/valid-timestamps');
  await assertSucceeds(setDoc(ownerProfile, profile('valid-timestamps')));
  await assertFails(updateDoc(ownerProfile, {
    displayName: 'Forged timestamp',
    updatedAt: new Date(0),
  }));
});

test('review creation requires a server timestamp', async () => {
  const db = env.authenticatedContext('user-a').firestore();

  await assertFails(addDoc(collection(db, 'reviews'), {
    userId: 'user-a',
    subjectId: 'destination-1',
    subjectType: 'destination',
    rating: 5,
    comment: 'Client supplied timestamp',
    createdAt: new Date(0),
  }));

  await assertSucceeds(addDoc(collection(db, 'reviews'), {
    userId: 'user-a',
    subjectId: 'destination-1',
    subjectType: 'destination',
    rating: 5,
    comment: '',
    createdAt: serverTimestamp(),
  }));
});
