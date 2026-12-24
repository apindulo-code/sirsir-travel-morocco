#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_ID="demo-sirsir-travel-morocco"
DIAGNOSTICS="build/emulator-diagnostics"
mkdir -p "$DIAGNOSTICS"

# Wait for the single Android AVD started by android-emulator-runner.
device_ready=0
for attempt in $(seq 1 60); do
  if [[ "$(adb -s emulator-5554 get-state 2>/dev/null || true)" == "device" ]]; then
    device_ready=1
    break
  fi
  sleep 2
done
if [[ "$device_ready" != "1" ]]; then
  adb devices -l | tee "$DIAGNOSTICS/adb-preflight.txt"
  echo "::error::Android emulator did not become available through ADB."
  exit 1
fi

boot_completed=""
for attempt in $(seq 1 60); do
  boot_completed="$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
  [[ "$boot_completed" == "1" ]] && break
  sleep 3
done
if [[ "$boot_completed" != "1" ]]; then
  adb devices -l | tee "$DIAGNOSTICS/adb-preflight.txt"
  echo "::error::Android emulator did not complete boot."
  exit 1
fi
adb -s emulator-5554 shell input keyevent 82 >/dev/null 2>&1 || true

# Preserve useful diagnostics even if Android becomes ADB-offline.
adb -s emulator-5554 logcat -v threadtime > "$DIAGNOSTICS/logcat-live.txt" 2>&1 &
logcat_pid=$!
export JAVA_TOOL_OPTIONS="-Xms128m -Xmx768m"
npx --yes firebase-tools@15.36.0 emulators:start \
  --only auth \
  --project "$PROJECT_ID" \
  > "$DIAGNOSTICS/firebase-auth-emulator.log" 2>&1 &
firebase_pid=$!

cleanup() {
  status=$?
  set +e
  if [[ "$status" != "0" ]]; then
    adb devices -l > "$DIAGNOSTICS/adb-on-exit.txt" 2>&1
    adb -s emulator-5554 logcat -d -t 2500 > "$DIAGNOSTICS/logcat-final.txt" 2>&1
    adb -s emulator-5554 shell dumpsys meminfo > "$DIAGNOSTICS/meminfo-on-exit.txt" 2>&1
    cat "$DIAGNOSTICS/firebase-auth-emulator.log"
  fi
  kill "$logcat_pid" >/dev/null 2>&1 || true
  wait "$logcat_pid" >/dev/null 2>&1 || true
  kill "$firebase_pid" >/dev/null 2>&1 || true
  wait "$firebase_pid" >/dev/null 2>&1 || true
  exit "$status"
}
trap cleanup EXIT

auth_ready=0
for attempt in $(seq 1 60); do
  if curl --fail --silent "http://127.0.0.1:9099/emulator/v1/projects/$PROJECT_ID/config" >/dev/null; then
    auth_ready=1
    break
  fi
  if ! kill -0 "$firebase_pid" 2>/dev/null; then
    echo "::error::Firebase Auth Emulator exited before becoming ready."
    exit 1
  fi
  sleep 2
done
if [[ "$auth_ready" != "1" ]]; then
  echo "::error::Firebase Auth Emulator did not start within 120 seconds."
  exit 1
fi

# This is the only device integration test in this job: no guest navigation,
# dashboard rendering, screenshots, or second emulator reboot.
timeout --signal=TERM --kill-after=10s 8m \
  flutter test integration_test/phone_auth_emulator_test.dart \
    -d emulator-5554 --reporter expanded \
  2>&1 | tee "$DIAGNOSTICS/phone-auth-emulator-test.log"
