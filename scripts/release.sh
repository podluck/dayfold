#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export TZ=UTC
python3 -B scripts/privacy.py history
python3 -B scripts/privacy.py files docs/*.png
mkdir -p .build/Dayfold.iconset dist
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang"
scripts/compile.sh "$(uname -m)" test
scripts/compile.sh arm64 app
scripts/compile.sh x86_64 app
stage=$(mktemp -d "$PWD/.build/stage.XXXXXX")
app="$stage/Dayfold.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swift scripts/Icon.swift
iconutil -c icns .build/Dayfold.iconset -o "$app/Contents/Resources/Dayfold.icns"
cp scripts/Info.plist "$app/Contents/Info.plist"
binary="$app/Contents/MacOS/Dayfold"
xcrun lipo -create .build/standalone/{arm64,x86_64}/Dayfold -output "$binary"
xcrun strip -x "$binary"
if LC_ALL=C grep -aq '/Users/' "$binary"; then
    echo "Build contains a home directory. Stopping." >&2
    exit 1
fi
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
python3 -B scripts/package.py "$stage/Dayfold-macOS.zip" --app "$app"
if [[ -e dist/Dayfold.app ]]; then mv dist/Dayfold.app "$stage/previous.app"; fi
mv "$app" "$stage/Dayfold-macOS.zip" dist/
(cd dist && shasum -a 256 Dayfold-macOS.zip > SHA256SUMS.txt && cat SHA256SUMS.txt)
