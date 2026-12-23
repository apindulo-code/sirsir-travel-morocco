#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_ID="demo-sirsir-travel-morocco"
DIAGNOSTICS="build/emulator-diagnostics"
mkdir -p "$DIAGNOSTICS"

# Keep the ADB daemon started by android-emulator-runner. Restarting it here
# can briefly strand the newly booted emulator in the offline state.
device_ready=0
for attempt in $(seq 1 90); do
  state="$(adb -s emulator-5554 get-state 2>/dev/null || true)"
  if [[ "$state" == "device" ]]; then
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
  if [[ "$boot_completed" == "1" ]]; then
    break
  fi
  sleep 5
done
if [[ "$boot_completed" != "1" ]]; then
  adb devices -l | tee "$DIAGNOSTICS/adb-preflight.txt"
  echo "::error::Android emulator did not complete boot."
  exit 1
fi
adb -s emulator-5554 shell input keyevent 82 >/dev/null 2>&1 || true

# Keep a continuous device log: the emulator may disconnect before post-failure
# diagnostics run, making a later adb logcat -d call return no useful evidence.
start_device_logcat() {
  adb -s emulator-5554 logcat -v threadtime >> "$DIAGNOSTICS/logcat-live.txt" 2>&1 &
  logcat_pid=$!
}
start_device_logcat

export JAVA_TOOL_OPTIONS="-Xms128m -Xmx1024m"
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
    adb -s emulator-5554 logcat -d -t 4000 > "$DIAGNOSTICS/logcat-final.txt" 2>&1
    adb -s emulator-5554 shell getprop > "$DIAGNOSTICS/getprop-on-exit.txt" 2>&1
    adb -s emulator-5554 shell dumpsys meminfo > "$DIAGNOSTICS/meminfo-on-exit.txt" 2>&1
  fi
  kill "$logcat_pid" >/dev/null 2>&1 || true
  wait "$logcat_pid" >/dev/null 2>&1 || true
  if [[ -n "${firebase_pid:-}" ]]; then
    kill "$firebase_pid" >/dev/null 2>&1 || true
    wait "$firebase_pid" >/dev/null 2>&1 || true
  fi
  exit "$status"
}
trap cleanup EXIT

auth_ready=0
for attempt in $(seq 1 60); do
  if curl --fail --silent \
    "http://127.0.0.1:9099/emulator/v1/projects/$PROJECT_ID/config" \
    >/dev/null; then
    auth_ready=1
    break
  fi
  if ! kill -0 "$firebase_pid" 2>/dev/null; then
    cat "$DIAGNOSTICS/firebase-auth-emulator.log"
    echo "::error::Firebase Auth Emulator exited before becoming ready."
    exit 1
  fi
  sleep 2
done
if [[ "$auth_ready" != "1" ]]; then
  cat "$DIAGNOSTICS/firebase-auth-emulator.log"
  echo "::error::Firebase Auth Emulator did not start."
  exit 1
fi

# Exercise Firebase phone verification first so an unrelated UI journey failure
# cannot prevent the emulator-auth result from being captured.
timeout --signal=TERM --kill-after=10s 8m \
  flutter test integration_test/phone_auth_emulator_test.dart -d emulator-5554 --reporter expanded \
  2>&1 | tee "$DIAGNOSTICS/phone-auth-emulator-test.log"

# The app journey does not use Firebase. Stop the Node-based emulator before
# starting the graphics-heavy UI test to return host memory to the Android AVD.
kill "$firebase_pid" >/dev/null 2>&1 || true
wait "$firebase_pid" >/dev/null 2>&1 || true
firebase_pid=""

# Phone-auth instrumentation can leave Google Play services and Binder under
# pressure on the hosted AVD. Reboot between the independent auth and UI tests
# so the guest-navigation journey starts from a clean Android system state.
kill "$logcat_pid" >/dev/null 2>&1 || true
wait "$logcat_pid" >/dev/null 2>&1 || true
adb -s emulator-5554 reboot
device_ready=0
for attempt in $(seq 1 120); do
  state="$(adb -s emulator-5554 get-state 2>/dev/null || true)"
  if [[ "$state" == "device" ]]; then
    device_ready=1
    break
  fi
  sleep 2
done
if [[ "$device_ready" != "1" ]]; then
  adb devices -l | tee "$DIAGNOSTICS/adb-after-auth-reboot.txt"
  echo "::error::Android emulator did not reconnect after the Auth test reboot."
  exit 1
fi

boot_completed=""
for attempt in $(seq 1 120); do
  boot_completed="$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
  if [[ "$boot_completed" == "1" ]]; then
    break
  fi
  sleep 3
done
if [[ "$boot_completed" != "1" ]]; then
  adb devices -l | tee "$DIAGNOSTICS/adb-after-auth-reboot.txt"
  echo "::error::Android emulator did not finish booting after the Auth test."
  exit 1
fi
adb -s emulator-5554 shell input keyevent 82 >/dev/null 2>&1 || true
start_device_logcat

timeout --signal=TERM --kill-after=10s 8m \
  flutter test integration_test/app_launch_test.dart -d emulator-5554 --reporter expanded \
  2>&1 | tee "$DIAGNOSTICS/app-launch-test.log"

# Capture visual evidence from the same booted Android emulator. The driver
# exports Flutter integration_test screenshot attachments into build/screenshots.
timeout --signal=TERM --kill-after=10s 8m \
  flutter drive \
    --driver=test_driver/integration_test.dart \
    --target=integration_test/visual_screenshots_test.dart \
    -d emulator-5554 \
    --no-pub \
    2>&1 | tee "$DIAGNOSTICS/visual-screenshots.log"
test -s build/screenshots/00-home.png
test -s build/screenshots/01-discover-top.png
test -s build/screenshots/02-discover-middle.png
test -s build/screenshots/03-discover-southern-photos-top.png
test -s build/screenshots/04-discover-southern-photos-bottom.png
test -s build/screenshots/05-city-guide.png
test -s build/screenshots/05-booking-screen.png
test -s build/screenshots/07-weather.png
test -s build/screenshots/08-prayer.png
