#!/usr/bin/env bash
set -Eeuo pipefail

DIAGNOSTICS="build/android-smoke-diagnostics"
mkdir -p "$DIAGNOSTICS"
TIMEOUT_BIN="$(command -v gtimeout || command -v timeout)"

# Capture device state before android-emulator-runner tears the emulator down.
capture_failure_diagnostics() {
  local status=$?
  if [[ "$status" -ne 0 ]]; then
    adb devices -l > "$DIAGNOSTICS/adb-devices-at-exit.txt" 2>&1 || true
    ${TIMEOUT_BIN} 20s adb -s emulator-5554 logcat -d -t 3000 > "$DIAGNOSTICS/logcat-at-exit.txt" 2>&1 || true
    ${TIMEOUT_BIN} 10s adb -s emulator-5554 shell getprop > "$DIAGNOSTICS/getprop-at-exit.txt" 2>&1 || true
  fi
  return "$status"
}
trap capture_failure_diagnostics EXIT

# Device availability is infrastructure; classify it separately from app tests.
device_ready=0
for attempt in $(seq 1 30); do
  state="$(adb -s emulator-5554 get-state 2>/dev/null || true)"
  if [[ "$state" == "device" ]]; then
    device_ready=1
    break
  fi
  sleep 2
done
if [[ "$device_ready" != "1" ]]; then
  adb devices -l > "$DIAGNOSTICS/adb-devices.txt" 2>&1 || true
  echo "::error title=INFRASTRUCTURE_FAILURE::Android emulator is unavailable or ADB is offline; application test was not started."
  exit 78
fi

boot_completed=""
for attempt in $(seq 1 30); do
  boot_completed="$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
  [[ "$boot_completed" == "1" ]] && break
  sleep 2
done
if [[ "$boot_completed" != "1" ]]; then
  adb devices -l > "$DIAGNOSTICS/adb-devices.txt" 2>&1 || true
  echo "::error title=INFRASTRUCTURE_FAILURE::Android emulator did not finish booting; application test was not started."
  exit 78
fi

# A cold Flutter/Gradle integration-test build can exceed 3 minutes on a hosted runner.
# Keep the emulator alive while allowing a realistic first-build budget.
set +e
${TIMEOUT_BIN} --signal=TERM --kill-after=20s 600s \
  flutter test integration_test/android_launch_smoke_test.dart \
  -d emulator-5554 --reporter expanded \
  2>&1 | tee "$DIAGNOSTICS/flutter-smoke.log"
test_status=${PIPESTATUS[0]}
set -e

if [[ "$test_status" -ne 0 ]]; then
  state="$(adb -s emulator-5554 get-state 2>/dev/null || true)"
  adb devices -l > "$DIAGNOSTICS/adb-after-failure.txt" 2>&1 || true
  if [[ "$state" != "device" ]]; then
    echo "::error title=INFRASTRUCTURE_FAILURE::ADB disconnected during Android smoke test; inspect emulator diagnostics."
  elif [[ "$test_status" -eq 124 ]]; then
    echo "::error title=APP_SMOKE_TIMEOUT::Android smoke test exceeded its 10-minute execution limit while ADB remained connected."
  else
    echo "::error title=APP_SMOKE_FAILURE::Android launched but the guest-home smoke assertion failed."
  fi
  exit "$test_status"
fi

echo "ANDROID_SMOKE_RESULT=PASS"
