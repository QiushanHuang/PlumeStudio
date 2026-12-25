#!/bin/bash
# Package a fresh local Apple Silicon build and verify the extracted bundle.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -m)" != arm64 ]]; then
  echo "Run this on an Apple Silicon Mac using a native arm64 shell." >&2
  exit 1
fi
./build.sh
app="dist/羽标.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
archive="PlumeStudio-$version-macos-arm64.zip"
out=$(mktemp -d build/package.XXXXXX)
ditto -c -k --norsrc --noextattr --noacl --keepParent "$app" "$out/$archive"
(
  cd "$out"
  shasum -a 256 "$archive" > SHA256SUMS.txt
  shasum -a 256 -c SHA256SUMS.txt
  ditto -x -k "$archive" extracted
)
copy="$out/extracted/羽标.app"
codesign --verify --strict --verbose=2 "$copy"
test "$(lipo -archs "$copy/Contents/MacOS/Plume")" = arm64
cmp "$app/Contents/MacOS/Plume" "$copy/Contents/MacOS/Plume"
cmp LICENSE "$copy/Contents/Resources/LICENSE"
echo "Verified release in $out"
