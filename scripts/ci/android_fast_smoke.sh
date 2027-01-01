#!/usr/bin/env bash
set -Eeuo pipefail

DIAGNOSTICS="build/android-smoke-diagnostics"
mkdir -p "$DIAGNOSTICS"
APK="build/app/outputs/flutter-apk/app-debug.apk"
EMULATOR_SERIAL=""

adb_bounded() {
  local seconds="$1"
  shift
  timeout --foreground --signal=TERM --kill-after=5s "${seconds}s" adb "$@"
}

capture_failure_diagnostics() {
  local status=$?
  if [[ "$status" -ne 0 ]]; then
    timeout --foreground 10s adb devices -l > "$DIAGNOSTICS/adb-devices-at-exit.txt" 2>&1 || true
    if [[ -n "$EMULATOR_SERIAL" ]]; then
      adb_bounded 20 -s "$EMULATOR_SERIAL" logcat -d -t 3000 > "$DIAGNOSTICS/logcat-at-exit.txt" 2>&1 || true
      adb_bounded 15 -s "$EMULATOR_SERIAL" shell getprop > "$DIAGNOSTICS/getprop-at-exit.txt" 2>&1 || true
    fi
    [[ -f "$APK" ]] && cp "$APK" "$DIAGNOSTICS/app-debug.apk" || true
  fi
  return "$status"
}
trap capture_failure_diagnostics EXIT

if [[ ! -f "$APK" ]]; then
  echo "::error title=APK_MISSING::Prebuilt Android debug APK was not found."
  exit 2
fi

timeout --foreground 15s adb start-server
adb devices -l | tee "$DIAGNOSTICS/adb-devices-before-install.txt"
device_ready=0
for attempt in $(seq 1 60); do
  # Select the online emulator; do not assume a fixed serial from the runner.
  EMULATOR_SERIAL="$(adb devices | awk 'NR > 1 && $2 == "device" && $1 ~ /^emulator-/ { print $1; exit }')"
  [[ -n "$EMULATOR_SERIAL" ]] || { sleep 2; continue; }
  state="$(adb_bounded 8 -s "$EMULATOR_SERIAL" get-state 2>/dev/null || true)"
  if [[ "$state" == "device" ]]; then
    boot="$(adb_bounded 8 -s "$EMULATOR_SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
    if [[ "$boot" == "1" ]]; then
      device_ready=1
      break
    fi
  fi
  sleep 2
done
if [[ "$device_ready" != "1" ]]; then
  adb devices -l > "$DIAGNOSTICS/adb-device-timeout.txt" 2>&1 || true
  echo "::error title=INFRASTRUCTURE_FAILURE::Android emulator did not reach an online, boot-completed state within 120 seconds."
  exit 78
fi

AAPT="$(find "$ANDROID_HOME/build-tools" -type f -name aapt | sort -V | tail -n 1)"
if [[ -z "$AAPT" || ! -x "$AAPT" ]]; then
  echo "::error title=ANDROID_SDK_TOOL_MISSING::Could not locate Android aapt to read the APK application ID."
  exit 2
fi
APP_ID="$("$AAPT" dump badging "$APK" | sed -n "s/^package: name='\\([^']*\\)'.*/\\1/p" | head -n 1)"
if [[ -z "$APP_ID" ]]; then
  echo "::error title=APK_ID_MISSING::Could not read the application ID from the APK."
  exit 2
fi

adb_bounded 20 -s "$EMULATOR_SERIAL" logcat -c
adb_bounded 180 -s "$EMULATOR_SERIAL" install -r "$APK"
adb_bounded 30 -s "$EMULATOR_SERIAL" shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1

launched=0
for attempt in $(seq 1 45); do
  pid="$(adb_bounded 10 -s "$EMULATOR_SERIAL" shell pidof "$APP_ID" 2>/dev/null | tr -d '\r' || true)"
  activity="$(adb_bounded 15 -s "$EMULATOR_SERIAL" shell dumpsys activity activities 2>/dev/null | tr -d '\r' | grep -E 'mResumedActivity|topResumedActivity' | head -n 1 || true)"
  if [[ -n "$pid" && "$activity" == *"$APP_ID"* ]]; then
    launched=1
    break
  fi
  sleep 2
done

if [[ "$launched" != "1" ]]; then
  adb_bounded 20 -s "$EMULATOR_SERIAL" logcat -d -t 3000 > "$DIAGNOSTICS/logcat-launch-failure.txt" 2>&1 || true
  echo "::error title=APP_LAUNCH_FAILURE::The app process did not reach a resumed Android activity."
  exit 1
fi

sleep 10
pid_after="$(adb_bounded 10 -s "$EMULATOR_SERIAL" shell pidof "$APP_ID" 2>/dev/null | tr -d '\r' || true)"
activity_after="$(adb_bounded 15 -s "$EMULATOR_SERIAL" shell dumpsys activity activities 2>/dev/null | tr -d '\r' | grep -E 'mResumedActivity|topResumedActivity' | head -n 1 || true)"
adb_bounded 20 -s "$EMULATOR_SERIAL" logcat -d -t 4000 > "$DIAGNOSTICS/logcat-after-launch.txt" 2>&1 || true
adb_bounded 30 -s "$EMULATOR_SERIAL" exec-out screencap -p > "$DIAGNOSTICS/android-smoke-screen.png"

if [[ -z "$pid_after" || "$activity_after" != *"$APP_ID"* ]]; then
  echo "::error title=APP_CRASHED_AFTER_LAUNCH::The app did not remain alive in the foreground."
  exit 1
fi
if grep -A 10 'FATAL EXCEPTION' "$DIAGNOSTICS/logcat-after-launch.txt" | grep -Fq "$APP_ID"; then
  echo "::error title=APP_FATAL_EXCEPTION::Android logcat contains a fatal exception for the SirSir app."
  exit 1
fi

echo "ANDROID_SMOKE_RESULT=PASS APP_ID=$APP_ID PID=$pid_after"
