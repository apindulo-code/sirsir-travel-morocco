# Android Emulator CI Smoke Test

## Purpose
The Android Fast Smoke Test verifies that a real Android Emulator can boot, remain connected through ADB, install and run the Flutter integration-test target, and render the guest home screen without crashing.

This is a CI smoke test, not a full end-to-end test of production Firebase, network APIs, maps, or every screen.

## Workflow
Workflow: `.github/workflows/android-fast-smoke.yml`

Triggers: manual `workflow_dispatch`, plus pull requests that change the Android smoke workflow, CI smoke scripts, integration tests, Android platform files, Flutter application code, or dependency manifests. The pull-request trigger runs on opened, synchronized, reopened, and ready-for-review events. A concurrency group cancels superseded runs for the same pull request.

Runner: standard `ubuntu-24.04` GitHub-hosted runner.

The workflow generates the Android platform scaffold with `flutter create --platforms=android --project-name=sirsir_travel_morocco .` before running the test. This is required because the repository intentionally does not commit the generated `android/` directory; the regular Android build workflow generates it as part of its own build.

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
- `APP_SMOKE_FAILURE`: emulator stayed connected and Flutter could not load, install, run, or assert the guest-home test.
- `ANDROID_SMOKE_RESULT=PASS`: the integration test completed successfully.

The workflow uploads `sirsir-android-fast-smoke-diagnostics` on every run, retaining it for seven days.

## Merge gate
Do not merge an Android emulator CI change until a run on the exact PR head:
1. Passes the KVM access step.
2. Generates the Android platform scaffold.
3. Boots Android and reports `sys.boot_completed=1`.
4. Keeps ADB in the `device` state.
5. Executes the integration test (not merely builds the APK).
6. Reports `ANDROID_SMOKE_RESULT=PASS` and a successful workflow conclusion.

A green Android build or Flutter widget-test workflow alone does not satisfy this emulator gate.

## Investigation history
- Run 51797732870 on Ubuntu 24.04 showed that `/dev/kvm` existed but was not accessible to the runner user. The emulator was forced to run without hardware acceleration, warned that x86_64 emulation might not work without it, remained ADB-offline, and did not complete boot.
- Run 51804195914 proved the KVM permission fix worked: KVM setup passed, the Android x86_64 emulator booted, and `sys.boot_completed=1` was observed. The integration test then failed before app assertions because this repository has no checked-in `android/` platform directory and the workflow had not generated it. The current workflow change adds the same platform-generation step used by the normal Android build workflow.

Run 51806627948 on commit `2e209267c1df306aefec7d3723e237b914f874fc` completed successfully after platform generation was added. The log confirms `assembleDebug` completed, the APK installed on `emulator-5554`, `Android smoke: guest home renders without crashing` passed, `All tests passed!`, and `ANDROID_SMOKE_RESULT=PASS`. This is the first successful emulator-backed guest-home smoke test for this workflow. It validates only the guest-home launch path, not all app screens or production integrations.
