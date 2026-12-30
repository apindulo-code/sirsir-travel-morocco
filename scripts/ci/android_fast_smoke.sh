#!/usr/bin/env bash
set -Eeuo pipefail

DIAGNOSTICS="build/android-smoke-diagnostics"
mkdir -p "$DIAGNOSTICS"
APK="build/app/outputs/flutter-apk/app-debug.apk"

capture_failure_diagnostics() {
  local status=$?
  if [[ "$status" -ne 0 ]]; then
    adb devices -l > "$DIAGNOSTICS/adb-devices-at-exit.txt" 2>&1 || true
    timeout 20s adb -s emulator-5554 logcat -d -t 3000 > "$DIAGNOSTICS/logcat-at-exit.txt" 2>&1 || true
    timeout 10s adb -s emulator-5554 shell getprop > "$DIAGNOSTICS/getprop-at-exit.txt" 2>&1 || true
    [[ -f "$APK" ]] && cp "$APK" "$DIAGNOSTICS/app-debug.apk" || true
  fi
  return "$status"
}
trap capture_failure_diagnostics EXIT

if [[ ! -f "$APK" ]]; then
  echo "::error title=APK_MISSING::Prebuilt Android debug APK was not found."
  exit 2
fi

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
  echo "::error title=INFRASTRUCTURE_FAILURE::Android emulator is unavailable or ADB is offline."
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

adb logcat -c
adb install -r "$APK"
adb shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1

launched=0
for attempt in $(seq 1 30); do
  pid="$(adb shell pidof "$APP_ID" 2>/dev/null | tr -d '\\r' || true)"
  activity="$(adb shell dumpsys activity activities 2>/dev/null | tr -d '\\r' | grep -E 'mResumedActivity|topResumedActivity' | head -n 1 || true)"
  if [[ -n "$pid" && "$activity" == *"$APP_ID"* ]]; then
    launched=1
    break
  fi
  sleep 2
done

if [[ "$launched" != "1" ]]; then
  adb logcat -d -t 3000 > "$DIAGNOSTICS/logcat-launch-failure.txt" 2>&1 || true
  echo "::error title=APP_LAUNCH_FAILURE::The app process did not reach a resumed Android activity."
  exit 1
fi

# Keep the app foregrounded briefly and ensure the process remains alive.
sleep 10
pid_after="$(adb shell pidof "$APP_ID" 2>/dev/null | tr -d '\\r' || true)"
activity_after="$(adb shell dumpsys activity activities 2>/dev/null | tr -d '\\r' | grep -E 'mResumedActivity|topResumedActivity' | head -n 1 || true)"
adb logcat -d -t 4000 > "$DIAGNOSTICS/logcat-after-launch.txt" 2>&1 || true
adb exec-out screencap -p > "$DIAGNOSTICS/android-smoke-screen.png"

if [[ -z "$pid_after" || "$activity_after" != *"$APP_ID"* ]]; then
  echo "::error title=APP_CRASHED_AFTER_LAUNCH::The app did not remain alive in the foreground."
  exit 1
fi
if grep -A 10 'FATAL EXCEPTION' "$DIAGNOSTICS/logcat-after-launch.txt" | grep -Fq "$APP_ID"; then
  echo "::error title=APP_FATAL_EXCEPTION::Android logcat contains a fatal exception for the SirSir app."
  exit 1
fi

echo "ANDROID_SMOKE_RESULT=PASS APP_ID=$APP_ID PID=$pid_after"
