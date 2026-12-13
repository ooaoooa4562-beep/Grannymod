#!/usr/bin/env bash
set -euo pipefail
umask 077
sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:?Android SDK required}}"
bt="$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
printf '%s' "$KEYSTORE" | base64 --decode > "$temp/key.jks"
unset KEYSTORE
keytool -exportcert -keystore "$temp/key.jks" -storepass:env STOREPASS -alias "$KEYALIAS" > "$temp/cert.der"
expected="$(sha256sum "$temp/cert.der" | cut -d' ' -f1)"
apk=Grandpa-0.2.0.apk
mkdir -p dist
"$bt/zipalign" -P 16 -f 4 "build/Android/$apk" "$temp/aligned.apk"
"$bt/apksigner" sign --ks "$temp/key.jks" --ks-key-alias "$KEYALIAS" \
  --ks-pass env:STOREPASS --key-pass env:KEYPASS --v4-signing-enabled false \
  --out "dist/$apk" "$temp/aligned.apk"
cd dist
"$bt/zipalign" -P 16 -c 4 "$apk"
"$bt/apksigner" verify --print-certs --verbose "$apk" | tee "$temp/verify"
grep -Fq "certificate SHA-256 digest: $expected" "$temp/verify"
"$bt/aapt" dump badging "$apk" > "$temp/metadata"
grep -Fq "package: name='com.nexus.grandpanoescape' versionCode='2' versionName='0.2.0'" "$temp/metadata"
grep -Fq "sdkVersion:'26'" "$temp/metadata"
if grep -q 'android.permission.INTERNET' "$temp/metadata"; then
  echo "Unexpected network permission" >&2
  exit 1
fi
unzip -Z1 "$apk" > "$temp/files"
for abi in arm64-v8a armeabi-v7a; do
  grep -Fxq "lib/$abi/libil2cpp.so" "$temp/files"
  grep -Fxq "lib/$abi/libunity.so" "$temp/files"
done
sha256sum "$apk" > "$apk.sha256"
