---
name: sirsir-firestore-review
description: Review SirSir's existing Cloud Firestore Native integration, Flutter data access, schemas, queries, and emulator tests without provisioning or changing production resources.
---

# SirSir Firestore review

Use this skill when examining Firestore models, services, queries, indexes, rules interactions, or tests in this repository.

## Fixed project context

- Firebase project: `sirsir-travel-morocco`.
- Existing database: Cloud Firestore Native mode, default database, `europe-west1`.
- Flutter app uses Firebase Core, Firebase Authentication, and Cloud Firestore.
- Firestore Rules tests run against the Firebase Emulator in CI.
- The app must not require account registration for general informational use; preserve the current optional-auth product behavior.
- Existing production data and service configuration must be treated as live and protected.

## Required workflow

1. Inspect `firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, relevant models/services, and callers before recommending a change.
2. Identify the exact collection/document paths, query filters, ordering, limits, data fields, and CRUD operations used by the code.
3. Distinguish public informational content from user-owned/private records. Do not infer access policy from collection names alone.
4. Check query compatibility with rules and indexes. Rules are not filters: a query must be provably allowed for every possible returned document.
5. Prefer emulator tests for rule behavior and deterministic unit tests for mapping/serialization. Use real production data only for read-only verification when explicitly necessary.
6. Make the smallest behavior-preserving code change. Keep authentication optional wherever the product currently permits anonymous browsing.
7. Report assumptions, unverified paths, and any emulator limitations separately from proven results.

## Hard safety boundaries

- This skill is review guidance, not authorization to change Firebase.
- Never create, delete, migrate, or resize a database.
- Never run `firebase deploy`, `firebase deploy --only firestore:rules`, or any production write.
- Never change Firebase Authentication providers, SMS settings, authorized domains, billing, quotas, IAM, Workload Identity Federation, service accounts, or Cloudflare configuration.
- Never add credentials, service-account JSON, private keys, tokens, or secrets to the repository.
- Do not add paid services, enable billing, or introduce new SDK dependencies without separate explicit approval.
- Do not change `pubspec.lock` without separate explicit approval.
- Do not convert public read-only content into authenticated-only content merely because a generic upstream recipe recommends authentication.
- Do not claim a rule or schema is secure based only on static inspection; emulator tests and a scoped review are required.

## Expected review output

Summarize:
- Existing data paths and call sites inspected.
- Read/write access patterns and ownership assumptions.
- Query/index compatibility concerns.
- Tests executed and exact results.
- Proposed changes, risks, and anything deliberately left untouched.

## Upstream reference

Concepts are informed by Google's `firebase/agent-skills` Firestore guidance. The project-specific constraints above take precedence over generic setup or deployment examples.
