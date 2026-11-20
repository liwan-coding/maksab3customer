#!/usr/bin/env bash
# Real-touch home scroll benchmark (see docs/PERFORMANCE_PLAN.md, Phase 0).
# Usage: tool/perf_real_swipes.sh <device-id>
# Keeps the screen on while plugged in (restores it after), runs
# integration_test/perf_home_real_input_test.dart and sends 12 down + 6 up
# swipes through Android's input pipeline once the test prints PERF_READY.
set -u
DEV="${1:?device id}"
ADB="${ADB:-adb}"
command -v "$ADB" >/dev/null || ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
STAY=$("$ADB" -s "$DEV" shell settings get global stay_on_while_plugged_in | tr -d '\r')
"$ADB" -s "$DEV" shell svc power stayon usb
"$ADB" -s "$DEV" shell input keyevent KEYCODE_WAKEUP
"$ADB" -s "$DEV" logcat -c
(
  for i in $(seq 1 900); do "$ADB" -s "$DEV" logcat -d -s flutter | grep -q PERF_READY && break; sleep 1; done
  sleep 1
  for i in $(seq 1 12); do "$ADB" -s "$DEV" shell input swipe 540 1700 540 700 90; sleep 1.2; done
  for i in $(seq 1 6); do "$ADB" -s "$DEV" shell input swipe 540 700 540 1900 80; sleep 1.0; done
) &
SWIPES=$!
flutter drive --profile --no-dds --keep-app-running --driver=test_driver/perf_driver.dart \
  --target=integration_test/perf_home_real_input_test.dart -d "$DEV"
wait $SWIPES
"$ADB" -s "$DEV" shell settings put global stay_on_while_plugged_in "${STAY:-0}"
cat build/home_scroll_real_input_offsets.json
