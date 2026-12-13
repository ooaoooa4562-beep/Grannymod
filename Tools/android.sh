#!/usr/bin/env bash
set -euo pipefail
: "${JAVA_HOME:?}" "${ANDROID_HOME:?}"
config="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
mkdir -p "$config" dist
touch dist/.gdignore
if [[ -s "$config/editor_settings-4.7.tres" ]] && ! grep -q "ashwick-debug.keystore" "$config/editor_settings-4.7.tres"; then
  echo "Use a dedicated XDG_CONFIG_HOME for the test configuration" >&2
  exit 1
fi
key="$config/ashwick-debug.keystore"
if [[ ! -s "$key" ]]; then
  keytool -genkeypair -keystore "$key" -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=NEXUS PRODUCTION,C=US"
fi
cat > "$config/editor_settings-4.7.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
SETTINGS
