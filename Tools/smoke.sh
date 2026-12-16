#!/usr/bin/env bash
set -euo pipefail
mkdir -p smoke
pkg=com.nexus.grandpanoescape
collect() {
  adb logcat -d > smoke/android.log || true
  adb shell dumpsys activity activities > smoke/activity.txt || true
  adb exec-out screencap -p > smoke/final.png || true
}
trap collect EXIT
adb shell getprop ro.product.cpu.abilist | tr -d '\r' | tee smoke/abis.txt
if ! grep -Eq 'arm64-v8a|armeabi-v7a' smoke/abis.txt; then
  echo "Emulator does not support ARM APK; cannot verify installation." >&2
  exit 1
fi
adb shell wm size 720x1280
adb shell wm density 280
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell svc wifi disable
adb shell svc data disable
adb install -r dist/Grandpa-0.3.0.apk
adb shell dumpsys package "$pkg" | grep -E 'versionCode=|versionName=|primaryCpuAbi=' | tee smoke/version.txt
adb logcat -c
activity=$(adb shell cmd package resolve-activity --brief "$pkg" | tr -d '\r' | tail -1)
adb shell am start -W -n "$activity"
wait_log() {
  local pattern="$1" seconds="$2"
  for ((n=0;n<seconds;n+=2)); do
    adb logcat -d > smoke/android.log
    if grep -Fq "$pattern" smoke/android.log; then return 0; fi
    sleep 2
  done
  echo "Missing application checkpoint: $pattern" >&2
  tail -100 smoke/android.log
  return 1
}
wait_log "Ashwick menu ready" 90
adb exec-out screencap -p > smoke/title.png
# Godot expands the 1280x720 canvas to fit the actual screenshot dimensions.
read -r x y < <(python3 - <<'PY'
import struct
with open("smoke/title.png","rb") as f:
    h=f.read(24)
w,h=struct.unpack(">II",h[16:24])
assert w>h, (w,h)
scale=min(w/1280,h/720)
print(round(w*.073+176*scale),round(223.5*scale))
PY
)
echo "Play button: $x $y"
adb shell input tap "$x" "$y"
if ! wait_log "Ashwick session started" 40; then
  adb exec-out screencap -p > smoke/retry.png
  adb shell input tap "$x" "$y"
  wait_log "Ashwick session started" 45
fi
adb exec-out screencap -p > smoke/bedroom.png
adb shell pidof "$pkg"
adb logcat -d > smoke/android.log
if grep -Ei 'Program linking failed|shader failed to compile|SCRIPT ERROR:|FATAL EXCEPTION|Failed loading scene|Failed to load script|Cannot open file.*res://|Fatal signal .*godot' smoke/android.log; then exit 1; fi
echo "Installed ARM APK offline; confirmed intro, menu and actual gameplay startup." >> "$GITHUB_STEP_SUMMARY"
