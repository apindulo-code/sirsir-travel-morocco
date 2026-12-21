---
name: sirsir-coverage
description: Maintain and extend SirSir's isolated Flutter test coverage workflow, validate LCOV completeness, and diagnose shard failures without weakening CI.
---

# SirSir isolated coverage workflow

Use this skill whenever adding tests to the coverage matrix, changing coverage workflows, interpreting LCOV, or diagnosing Flutter test-runner instability.

## Non-negotiable constraints

- Preserve the existing per-test-file isolation strategy. Do not replace it with one monolithic `flutter test --coverage` run without a demonstrated reason and explicit review.
- Do not make coverage advisory by adding `continue-on-error`, skipping shards, lowering gates, or hiding failed tests.
- Do not add dependencies or modify `pubspec.lock` without explicit approval.
- Never report a partial LCOV artifact as full-project coverage.
- Do not change production behavior to increase coverage.
- Do not invoke Firebase, network APIs, real file storage, deployment, release, or tagging from unit/widget coverage tests.
- Preserve all existing protected releases and avoid production deployment.

## Workflow

1. Inspect the current coverage workflow and enumerate every test file included in its shard matrix.
2. Inspect the proposed test and its target source file. Prefer pure models, deterministic utilities, and isolated widgets before Firebase/auth/native integrations.
3. Add the test to a unique shard. Keep the matrix's source-of-truth mapping complete; avoid duplicate test files across shards unless intentionally documented.
4. Preserve the existing isolated Flutter invocation and aggregate LCOV job.
5. Verify all shard jobs and the aggregate job succeeded. A successful workflow with missing shards is not a complete report.
6. Download the artifact from the exact workflow run for the target commit.
7. Validate LCOV structurally: source-file count, `SF:` entries, `DA:` records, and `LF:`/`LH:` totals. Confirm every expected shard contributed.
8. Calculate line coverage as total `LH` divided by total `LF`; report numerator, denominator, percentage, source-file count, commit SHA, and run ID.
9. Compare per-file coverage to the previous complete report. Explain meaningful regressions or gains.
10. Keep the artifact and report tied to the exact commit. Do not infer coverage from a different branch or run.

## Failure handling

- On a failed shard, retrieve its raw job log and identify the first causal error.
- Do not blindly retry a deterministic test failure.
- For Flutter tester crashes, preserve the failing shard's logs and distinguish test assertion failures from shell/device/service crashes.
- If an artifact is missing, malformed, or incomplete, report coverage as unavailable rather than estimating it.

## Definition of done

- All required shard jobs and aggregation succeeded.
- LCOV includes every expected test shard and expected source files.
- The report is reproducible from a named commit and workflow run.
- No production, Firebase, Cloudflare IAM, release, or tag changes occurred.
