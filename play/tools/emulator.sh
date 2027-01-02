#!/bin/bash
# Runs on the emulator at GitHub, started from play/android: the instrumented tests, then pictures of the running app.
set -uo pipefail
mkdir -p selftest; code=0
adb logcat -c
./gradlew --no-daemon connectedDebugAndroidTest || code=1
adb logcat -d -s SelfTest:V Fit:V AndroidRuntime:E chromium:W | tee selftest/log.txt | tail -60
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell am start -W -n org.novrin.clankeep/.MainActivity; sleep 20
adb exec-out screencap -p > selftest/upright.png
adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; sleep 6
adb exec-out screencap -p > selftest/lying.png
# The inner screen of a large folding phone
adb shell settings put system user_rotation 0; adb shell wm size 1968x2184; adb shell wm density 374; sleep 8
adb exec-out screencap -p > selftest/unfolded.png
adb logcat -d -s Fit:V | tee -a selftest/log.txt
adb shell wm size reset; adb shell wm density reset
adb shell pidof org.novrin.clankeep > /dev/null || { echo "The app is no longer running"; adb logcat -d -b crash | tail -40; code=1; }
exit $code
