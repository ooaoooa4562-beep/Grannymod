#!/usr/bin/env bash
set -euo pipefail
apk=dist/Grandpa-0.3.0.apk
bt="$ANDROID_HOME/build-tools/35.0.0"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unzip -tq "$apk"
"$bt/apksigner" verify --verbose --print-certs "$apk" | tee "$tmp/signature"
if [[ -n "${CERT_SHA256:-}" ]]; then
  grep -Fq "certificate SHA-256 digest: $CERT_SHA256" "$tmp/signature"
fi
"$bt/aapt2" dump badging "$apk" > "$tmp/badging"
grep -F "package: name='com.nexus.grandpanoescape' versionCode='3' versionName='0.3.0'" "$tmp/badging"
grep -Fx "application-label:'Grandpa: No Escape'" "$tmp/badging"
grep -F "android.hardware.screen.landscape" "$tmp/badging"
grep -Fx "native-code: 'arm64-v8a' 'armeabi-v7a'" "$tmp/badging"
if grep -q android.permission.INTERNET "$tmp/badging"; then exit 1; fi
unzip -Z1 "$apk" > "$tmp/manifest"
for path in lib/{arm64-v8a,armeabi-v7a}/libgodot_android.so assets/{project.binary,data/ashwick.json,data/light.json,data/paths.res,game/game.gdc}; do
  grep -Fx "$path" "$tmp/manifest"
done
grep -E '^assets/.godot/imported/Keeper.glb-.*scn$' "$tmp/manifest"
test "$(grep -cE 'imported/.*wav-.*sample$' "$tmp/manifest")" = 26
if grep -Ei '(libunity|libil2cpp|index.html|\.cs$|\.keystore$|\.jks$)' "$tmp/manifest"; then exit 1; fi
(cd dist && sha256sum Grandpa-0.3.0.apk > Grandpa-0.3.0.apk.sha256)
