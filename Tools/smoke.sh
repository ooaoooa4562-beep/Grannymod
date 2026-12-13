#!/usr/bin/env bash
set -euo pipefail
mkdir -p smoke
adb shell getprop ro.product.cpu.abilist | tr -d '\r' | tee smoke/abis.txt
if ! grep -Eq 'arm64-v8a|armeabi-v7a' smoke/abis.txt; then
  echo "Skipped installation. Emulator does not support the APK's ARM ABIs." | tee -a "$GITHUB_STEP_SUMMARY"
  exit 0
fi
pkg=com.nexus.grandpanoescape
adb shell wm size 720x1280
adb shell wm density 280
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell svc wifi disable
adb shell svc data disable
adb install -r dist/Grandpa-0.3.0.apk
adb shell dumpsys package "$pkg" | grep -E 'versionCode=|versionName=|primaryCpuAbi=' | tee smoke/version.txt
adb logcat -c
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1
sleep 32
adb exec-out screencap -p > smoke/title.png
adb shell input tap 230 222
sleep 14
adb exec-out screencap -p > smoke/bedroom.png
adb logcat -d > smoke/android.log
grep -i "Ashwick session started" smoke/android.log
adb shell pidof "$pkg"
if grep -Ei 'Program linking failed|shader failed to compile|SCRIPT ERROR:|FATAL EXCEPTION|Failed loading scene|Failed to load script|Cannot open file.*res://|Fatal signal .*godot' smoke/android.log; then
  exit 1
fi
echo "Installed ARM APK, disabled Wi-Fi and mobile data, launched game, entered gameplay with a screen tap and checked shaders." >> "$GITHUB_STEP_SUMMARY"
