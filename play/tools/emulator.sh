#!/bin/bash
# Runs on the emulator at GitHub, started from play/android: the instrumented tests, then pictures of the running app.
set -uo pipefail
app=org.novrin.clankeep
mkdir -p selftest; code=0

# Waits until the log has a line like this, at most so many seconds
await() {
  local end=$((SECONDS + $2))
  until adb logcat -d -s Demo:V Fit:V | grep -qE "$1"; do
    if [ $SECONDS -ge $end ]; then echo "Waited $2 s for: $1"; return 1; fi
    sleep 0.5
  done
}
note() { adb logcat -d -s Demo:V Fit:V | tee -a selftest/log.txt; adb logcat -c; }
# The debug build shows a made-up village and says in the log when it can be seen
picture() {
  adb shell am start -n $app/.MainActivity --es demo "$1" > /dev/null
  await "Demo *: $1 is shown" 150 || code=1
  adb exec-out screencap -p > "selftest/$1-$2.png"
  note
}
# Changes the screen, and waits until the page fills it
screen() { local line=$1; shift; "$@"; await "$line" 30 || code=1; note; }

# Android goes on starting up for a while after it says that it has started, and the first page of a new phone takes long. That is no test of this app, so it is shown once before
adb logcat -c
adb install -r app/build/outputs/apk/debug/app-debug.apk || code=1
picture city first
adb shell am force-stop $app
adb logcat -c
./gradlew --no-daemon connectedDebugAndroidTest || code=1
adb logcat -d -s SelfTest:V Fit:V AndroidRuntime:E chromium:W | tee -a selftest/log.txt | tail -60
# Why a process ended, if one did: a crash, or the system that needed its memory
{ adb logcat -d -b crash; adb logcat -d -b events | grep -E 'am_(crash|kill|proc_died|anr|low_memory)'; adb logcat -d | grep -E 'lowmemorykiller|onRenderProcessGone|Fatal signal|DEBUG  *:|ANR in|Input dispatching timed out|Skipped [0-9]+ frames|Reason:|Load:'; } > selftest/ends.txt 2>&1
# What everything was busy with when something did not answer
adb shell 'su 0 sh -c "cat /data/anr/*"' > selftest/anr.txt 2>&1
grep -E 'clankeep|Fatal|sandboxed|webview' selftest/ends.txt | tail -30
adb install -r app/build/outputs/apk/debug/app-debug.apk || code=1
adb logcat -c
for name in city clash build raids; do picture $name upright; done
lie() { adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; }
screen 'Fit *: view [0-9]{4}x[0-9]{3,4}, page [0-9]{4}x[0-9]{3,4}, density [0-9.]+$' lie
for name in city clash; do picture $name lying; done
# The inner screen of a large folding phone
unfold() { adb shell settings put system user_rotation 0; adb shell wm size 1968x2184; adb shell wm density 374; }
screen 'Fit *: view 1968x2184, page [0-9]+x[0-9]+, density 2\.3375$' unfold
for name in city clash; do picture $name unfolded; done
adb shell wm size reset; adb shell wm density reset
adb shell pidof $app > /dev/null || { echo "The app is no longer running"; adb logcat -d -b crash | tail -40; code=1; }
exit $code
