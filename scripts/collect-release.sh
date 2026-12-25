#!/usr/bin/env bash
# Checks the signature and writes what a release consists of to dist/:
# the app, its checksum, and version.json, which older apps read to offer the update.
set -euo pipefail
cd "$(dirname "$0")/.."

sdk="${ANDROID_HOME:?ANDROID_HOME is not set}"
tools="$sdk/build-tools/$(ls "$sdk/build-tools" | sort -V | tail -1)"
apk=app/build/outputs/apk/release/app-release.apk

"$tools/apksigner" verify --print-certs "$apk" | grep "SHA-256"

rm -rf dist && mkdir dist
cp "$apk" dist/SevaLog.apk
(cd dist && sha256sum SevaLog.apk > SevaLog.apk.sha256)
"$tools/aapt2" dump badging "$apk" |
    sed -nE "s/^package: name='[^']+' versionCode='([0-9]+)' versionName='([^']+)'.*/{\"versionCode\":\1,\"versionName\":\"\2\"}/p" > dist/version.json
test -s dist/version.json
cat dist/version.json
