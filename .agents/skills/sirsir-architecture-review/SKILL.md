---
name: sirsir-architecture-review
description: Review and improve SirSir Flutter architecture incrementally without imposing a new state-management stack or destabilizing existing features.
---

# SirSir incremental architecture review

Use this skill when reviewing project structure, identifying coupling, proposing extraction boundaries, or planning refactors.

## Project-specific principles

- Treat the current application architecture and dependencies as the baseline; do not impose MVVM, Riverpod, BLoC, GetX, code generation, or a new package structure by default.
- Prefer small, reversible changes with a narrow blast radius.
- Do not perform a large rewrite of `travel_dashboard.dart` or `main.dart` as a single change.
- Avoid mixins for feature decomposition. Prefer explicit composition, focused widgets, small services, or pure Dart helpers when supported by the current code.
- Preserve public behavior, route contracts, localization, RTL/LTR behavior, offline behavior, and existing data sources.
- Keep UI, business logic, and data access boundaries clear where extraction is justified, but do not create layers or abstractions without a concrete benefit.
- Do not introduce fake data, generated/unverified imagery, new paid services, or production service changes.
- Do not add dependencies or modify `pubspec.lock` without explicit approval.

## Review sequence

1. Read the target file and all directly related callers, tests, models, and services.
2. Map responsibilities and dependencies before proposing a change.
3. Identify the smallest cohesive extraction that can be tested independently.
4. State behavior-preservation risks and the tests needed before editing.
5. Implement one responsibility at a time; keep each pull request reviewable.
6. Run focused tests, static analysis, then relevant CI workflows.
7. Compare the diff against the intended scope and verify no unrelated files changed.

## Refactor rejection criteria

Reject or defer a proposal if it:
- requires a broad dependency migration to solve a local problem;
- changes app state management without a demonstrated need;
- introduces circular dependencies or pass-through abstractions;
- weakens tests, skips regressions, or masks analyzer warnings;
- changes Firebase/Cloudflare configuration, IAM, production deployment, release tags, or protected versions.

## Definition of done

A refactor must preserve externally observable behavior, include focused regression tests, pass required CI, and have a clear reduction in coupling or complexity. If the benefit is not measurable, leave the code unchanged and document the limitation.
