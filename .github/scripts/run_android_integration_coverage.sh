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
failures=0
for test_file in "${tests[@]}"; do
  name="${test_file##*/}"
  log="diagnostics/${name%.dart}.log"
  rm -f coverage/lcov.info
  set +e
  timeout --signal=TERM --kill-after=30s 15m flutter test --coverage --branch-coverage --concurrency=1 "$test_file" -d emulator-5554 --reporter expanded 2>&1 | tee "$log"
  test_exit=${PIPESTATUS[0]}
  set -e
  printf 'test_exit=%s\n' "$test_exit" > "diagnostics/${name%.dart}.exit"
  if [[ "$test_exit" -ne 0 ]]; then
    failures=$((failures + 1))
    echo "coverage_generated=false" >> "diagnostics/${name%.dart}.exit"
    continue
  fi
  if [[ -s coverage/lcov.info ]]; then
    cp coverage/lcov.info "coverage/integration/${name%.dart}.lcov"
    echo "coverage_generated=true" >> "diagnostics/${name%.dart}.exit"
  else
    echo "::error::Integration test passed but generated no LCOV: $test_file"
    failures=$((failures + 1))
    echo "coverage_generated=false" >> "diagnostics/${name%.dart}.exit"
  fi
done

echo "failed_integration_files=$failures"
if [[ "$failures" -ne 0 ]]; then
  exit 1
fi
mapfile -t reports < <(find coverage/integration -type f -name '*.lcov' | sort)
if [[ "${#reports[@]}" -eq 0 ]]; then
  echo "::error::No integration LCOV reports were generated."
  exit 1
fi
args=()
for report in "${reports[@]}"; do
  args+=(--add-tracefile "$report")
done
lcov --rc branch_coverage=1 "${args[@]}" --output-file coverage/integration/merged-integration.lcov
lcov --rc branch_coverage=1 --summary coverage/integration/merged-integration.lcov
