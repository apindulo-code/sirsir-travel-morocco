# Android Emulator CI Smoke Test

## Purpose

The Android Fast Smoke Test verifies that a real Android Emulator can boot, remain connected through ADB, install and run the Flutter integration-test target, and render the guest home screen without crashing.

This is a CI smoke test, not a full end-to-end test of production Firebase, network APIs, maps, or every screen.

## Workflow

Workflow: `.github/workflows/android-fast-smoke.yml`

Trigger: manual `workflow_dispatch` only. Run it from GitHub Actions against the feature branch being validated.

Runner: standard `ubuntu-24.04` GitHub-hosted runner.

The workflow explicitly enables access to `/dev/kvm` using the udev permissions procedure documented by ReactiveCircus/android-emulator-runner. Hardware acceleration is required. The workflow must fail early with `KVM_UNAVAILABLE` if the runner does not expose `/dev/kvm`; it must not silently fall back to software-only x86_64 TCG emulation.

Emulator configuration:
- Android API 34, `google_apis`, `x86_64`
- Pixel 2 hardware profile
- KVM acceleration enabled
- Emulator boot timeout: 600 seconds

## Test executed

The smoke script is `scripts/ci/android_fast_smoke.sh`. It checks ADB connectivity and `sys.boot_completed=1` before starting Flutter.

The integration test is `integration_test/android_launch_smoke_test.dart`. It initializes a guest session with mock preferences and Firebase disabled, then asserts:
- The Arabic guest-home title `سير سير للسياحة في المغرب` is rendered.
- The home list widget with key `home_list` exists.

The Flutter/Gradle integration-test execution budget is 600 seconds to allow a cold first build. The script records ADB state and captures logcat and Android properties on failure.

## Failure classification

- `KVM_UNAVAILABLE`: runner does not expose `/dev/kvm`; infrastructure prerequisite is absent.
- Emulator boot timeout / ADB offline: emulator infrastructure failed before app assertions; do not classify as an app defect.
- `APP_SMOKE_TIMEOUT`: emulator stayed connected but Flutter build/test exceeded the 10-minute budget.
- `APP_SMOKE_FAILURE`: emulator stayed connected and the guest-home assertion or app execution failed.
- `ANDROID_SMOKE_RESULT=PASS`: the integration test completed successfully.

The workflow uploads `sirsir-android-fast-smoke-diagnostics` on every run, retaining it for seven days.

## Merge gate

Do not merge a CI emulator change until a run on the exact PR head:
1. Passes the KVM access step.
2. Boots Android and reports `sys.boot_completed=1`.
3. Keeps ADB in the `device` state.
4. Executes the integration test (not merely builds the APK).
5. Reports `ANDROID_SMOKE_RESULT=PASS` and a successful workflow conclusion.

A green Android build or Flutter widget-test workflow alone does not satisfy this emulator gate.

## Current investigation note

Run 51797732870 on Ubuntu 24.04 showed that `/dev/kvm` existed but was not accessible to the runner user. The emulator was forced to run without hardware acceleration, warned that x86_64 emulation might not work without it, remained ADB-offline, and did not complete boot. The current PR adds explicit KVM permissions and requires hardware acceleration to test whether this runner can support the emulator reliably. This note is historical evidence, not a claim that the new configuration has passed.
