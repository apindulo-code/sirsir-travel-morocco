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

# Route Android guest loopback to the host Auth Emulator. This avoids relying
# on the emulator host alias (10.0.2.2), which was unreachable in CI diagnostics.
if ! adb -s emulator-5554 reverse tcp:9099 tcp:9099; then
  echo "::error::Could not establish adb reverse for Firebase Auth Emulator."
  adb devices -l || true
  exit 1
fi
adb -s emulator-5554 reverse --list | tee diagnostics/adb-reverse.txt
if ! grep -q "tcp:9099 tcp:9099" diagnostics/adb-reverse.txt; then
  echo "::error::ADB reverse mapping for Firebase Auth Emulator was not confirmed."
  exit 1
fi

# android_launch_smoke_test duplicates the dedicated direct-ADB Fast Smoke
# check. It passed its assertion but hung in integration_test tearDownAll on
# the previous run, so the dedicated smoke workflow owns this check now.
tests=(
  integration_test/app_launch_test.dart
  integration_test/phone_auth_emulator_test.dart
  integration_test/visual_screenshots_test.dart
)

failures=0
reports=()
for test_file in "${tests[@]}"; do
  name="${test_file##*/}"
  stem="${name%.dart}"
  log="diagnostics/${stem}.log"
  rm -f coverage/lcov.info
  echo "===== ANDROID INTEGRATION: $test_file ====="
  set +e
  timeout --signal=TERM --kill-after=30s 18m flutter test \
    --coverage --branch-coverage --concurrency=1 \
    "$test_file" -d emulator-5554 --reporter expanded 2>&1 | tee "$log"
  test_exit=${PIPESTATUS[0]}
  set -e

  {
    printf 'test_file=%s\n' "$test_file"
    printf 'test_exit=%s\n' "$test_exit"
    if [[ "$test_exit" -eq 124 ]]; then
      printf 'timed_out=true (18 minute per-file limit)\n'
    else
      printf 'timed_out=false\n'
    fi
  } > "diagnostics/${stem}.exit"

  if [[ "$test_exit" -eq 0 && -s coverage/lcov.info ]]; then
    cp coverage/lcov.info "coverage/integration/${stem}.lcov"
    reports+=(--add-tracefile "coverage/integration/${stem}.lcov")
    echo "coverage_generated=true" >> "diagnostics/${stem}.exit"
  else
    failures=$((failures + 1))
    echo "coverage_generated=false" >> "diagnostics/${stem}.exit"
    echo "::error file=$test_file::Android integration test failed or produced no LCOV (exit $test_exit)."
  fi
done

printf 'test_files=%s\n' "${#tests[@]}" > diagnostics/android-integration-summary.txt
printf 'failed_files=%s\n' "$failures" >> diagnostics/android-integration-summary.txt
if [[ "${#reports[@]}" -gt 0 ]]; then
  lcov --rc branch_coverage=1 "${reports[@]}" --output-file coverage/integration/merged-integration.lcov
  lcov --rc branch_coverage=1 --summary coverage/integration/merged-integration.lcov
  echo "coverage_generated=true" >> diagnostics/android-integration-summary.txt
else
  echo "coverage_generated=false" >> diagnostics/android-integration-summary.txt
fi

if [[ "$failures" -ne 0 ]]; then
  echo "::error::One or more Android integration files failed. See per-file diagnostics."
  exit 1
fi
