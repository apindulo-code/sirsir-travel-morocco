# SirSir Agent Skills

This directory contains project-scoped Agent Skills in the open `SKILL.md` format. Skills are guidance for coding agents; they do not execute automatically and do not alter the app by themselves.

## Imported and adapted upstream skills

| Local skill | Purpose | Upstream |
|---|---|---|
| `flutter-responsive-layout` | Responsive Flutter layout and narrow viewport constraints | [flutter/agent-plugins](https://github.com/flutter/agent-plugins) |
| `flutter-widget-testing` | Deterministic widget tests and interactions | [flutter/agent-plugins](https://github.com/flutter/agent-plugins) |
| `dart-unit-testing` | Dart and Flutter unit-test structure | [dart-lang/skills](https://github.com/dart-lang/skills) |

The imported instructions include a SirSir-specific constraints section. Upstream source commits and license notices are recorded in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Project-specific skills

- `sirsir-coverage`: protects the isolated LCOV workflow and prevents incomplete reports from being presented as complete.
- `sirsir-architecture-review`: enforces incremental, behavior-preserving refactoring without mandating a new architecture or state-management dependency.
- `sirsir-firestore-review`: guides read-only review of the existing Firestore Native database, Flutter SDK integration, data access patterns, and emulator tests.
- `sirsir-firebase-security-audit`: audits Firestore rules for ownership, validation, privilege escalation, and least-privilege gaps without changing or deploying rules.

## Safety

- Skills are reviewed guidance, not trusted executable code. Review any future scripts or commands before running them.
- No third-party scripts, packages, dependencies, CI workflows, Firebase settings, Cloudflare settings, IAM policies, billing settings, or production resources are added by these skills.
- Never run Firebase provisioning, `firebase deploy`, Auth provider enablement, IAM changes, or production writes as a consequence of reading a skill. Any such change requires a separate explicit request and review.
- The Firebase upstream skills were reviewed. Only project-scoped, safety-adapted Firestore review and security-audit guidance is included; provisioning, deployment, IAM, billing, and Auth-provider changes are explicitly out of scope.
- Coverage collection remains on the existing project-specific isolated matrix; generic one-shot coverage commands must not replace it.
