#!/usr/bin/env bash
set -euo pipefail
mkdir -p smoke
adb shell getprop ro.product.cpu.abilist | tr -d '\r' | tee smoke/abis.txt
if ! grep -Eq 'arm64-v8a|armeabi-v7a' smoke/abis.txt; then
  echo "Skipped installation. Emulator does not support the APK's ARM ABIs." | tee -a "$GITHUB_STEP_SUMMARY"
  exit 0
fi
pkg=com.nexus.grandpanoescape
adb shell svc wifi disable
adb shell svc data disable
adb install -r dist/Grandpa-0.3.0.apk
adb shell dumpsys package "$pkg" | grep -E 'versionCode=|versionName=|primaryCpuAbi=' | tee smoke/version.txt
adb logcat -c
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1
sleep 32
adb logcat -d > smoke/android.log
adb exec-out screencap -p > smoke/title.png
adb shell pidof "$pkg"
if grep -Ei 'SCRIPT ERROR:|FATAL EXCEPTION|Failed loading scene|Failed to load script|Cannot open file.*res://|Fatal signal .*godot' smoke/android.log; then
  exit 1
fi
echo "Installed ARM APK, disabled Wi-Fi and mobile data, launched game, confirmed process alive after 32 seconds." >> "$GITHUB_STEP_SUMMARY"
