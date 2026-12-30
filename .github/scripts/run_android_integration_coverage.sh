#!/usr/bin/env bash
set -Eeuo pipefail

mkdir -p diagnostics coverage/integration
npm install --global firebase-tools
firebase emulators:start --only auth --project demo-sirsir-travel-morocco > diagnostics/firebase-auth-emulator.log 2>&1 &
firebase_pid=$!
cleanup() {
  kill "$firebase_pid" 2>/dev/null || true
  wait "$firebase_pid" 2>/dev/null || true
}
trap cleanup EXIT

ready=0
for attempt in $(seq 1 60); do
  if curl -fsS http://127.0.0.1:9099/ >/dev/null 2>&1; then
    ready=1
    break
  fi
  if ! kill -0 "$firebase_pid" 2>/dev/null; then
    echo "::error::Firebase Auth Emulator exited before becoming ready."
    cat diagnostics/firebase-auth-emulator.log
    exit 1
  fi
  sleep 2
done
if [[ "$ready" != "1" ]]; then
  echo "::error::Firebase Auth Emulator readiness timed out."
  cat diagnostics/firebase-auth-emulator.log
  exit 1
fi

tests=(
  integration_test/android_launch_smoke_test.dart
  integration_test/app_launch_test.dart
  integration_test/phone_auth_emulator_test.dart
  integration_test/visual_screenshots_test.dart
)

# One Flutter invocation is intentional: the TCG-backed Android emulator is
# extremely slow to build/install on hosted runners. Rebuilding/reinstalling
# once per test file consumed most of the previous 15-minute command budget
# and repeatedly destabilized adb. A single invocation builds and installs
# the instrumentation APK once, then executes all four test files on one
# persistent emulator, producing one truthful combined LCOV report.
log="diagnostics/android-integration-all.log"
set +e
timeout --signal=TERM --kill-after=60s 60m flutter test \
  --coverage --branch-coverage \
  "${tests[@]}" -d emulator-5554 --reporter expanded 2>&1 | tee "$log"
test_exit=${PIPESTATUS[0]}
set -e
printf 'test_exit=%s\n' "$test_exit" > diagnostics/android-integration-all.exit
printf 'test_files=%s\n' "${#tests[@]}" >> diagnostics/android-integration-all.exit

if [[ "$test_exit" -ne 0 ]]; then
  echo "coverage_generated=false" >> diagnostics/android-integration-all.exit
  echo "::error::Android integration test suite failed (exit $test_exit). See diagnostics/android-integration-all.log."
  exit "$test_exit"
fi

if [[ ! -s coverage/lcov.info ]]; then
  echo "coverage_generated=false" >> diagnostics/android-integration-all.exit
  echo "::error::Android integration suite passed but generated no LCOV report."
  exit 1
fi

cp coverage/lcov.info coverage/integration/merged-integration.lcov
echo "coverage_generated=true" >> diagnostics/android-integration-all.exit
lcov --rc branch_coverage=1 --summary coverage/integration/merged-integration.lcov
