#!/usr/bin/env bash
set -euo pipefail
umask 077
: "${ANDROID_KEYSTORE_BASE64:?}" "${ANDROID_KEYSTORE_PASS:?}" "${ANDROID_KEYALIAS_NAME:?}" "${ANDROID_KEYALIAS_PASS:?}"
tmp=$(mktemp -d)
cp export_presets.cfg "$tmp/preset"
trap 'cp "$tmp/preset" export_presets.cfg; rm -rf "$tmp"' EXIT
sed -i 's/package\/signed=true/package\/signed=false/' export_presets.cfg
godot --headless --path . --export-release Android "$tmp/game.apk"
printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$tmp/release.jks"
export CERT_SHA256
CERT_SHA256=$(keytool -exportcert -keystore "$tmp/release.jks" -storepass:env ANDROID_KEYSTORE_PASS -alias "$ANDROID_KEYALIAS_NAME" | sha256sum | cut -d' ' -f1)
bt="$ANDROID_HOME/build-tools/35.0.0"
"$bt/zipalign" -P 16 -f 4 "$tmp/game.apk" "$tmp/aligned.apk"
"$bt/apksigner" sign --ks "$tmp/release.jks" --ks-key-alias "$ANDROID_KEYALIAS_NAME" \
  --ks-pass env:ANDROID_KEYSTORE_PASS --key-pass env:ANDROID_KEYALIAS_PASS \
  --out dist/Grandpa-0.3.0.apk "$tmp/aligned.apk"
bash Tools/verify.sh
