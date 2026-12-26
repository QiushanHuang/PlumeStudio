#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build dist
app="$(mktemp -d build/release.XXXXXX)/Plume.app"
mkdir -p build "$app/Contents/MacOS" "$app/Contents/Resources"
swiftc -module-cache-path build/cache Sources/{Art,Language,Phrase}.swift Tools/main.swift -o build/icon
build/icon
iconutil -c icns build/Plume.iconset -o "$app/Contents/Resources/Plume.icns"
cp Info.plist "$app/Contents/"
cp LICENSE "$app/Contents/Resources/LICENSE"
for lang in en zh-Hans; do
  plutil -lint "Resources/$lang.lproj/Localizable.strings" "Resources/$lang.lproj/InfoPlist.strings"
  cp -R "Resources/$lang.lproj" "$app/Contents/Resources/"
done
swiftc -O -whole-module-optimization -j 1 -target "$(uname -m)-apple-macosx14.0" -module-cache-path build/cache Sources/*.swift -o "$app/Contents/MacOS/Plume"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
swiftc -parse-as-library -module-cache-path build/cache Tools/Publish.swift -o build/publish
build/publish "$app" "dist/羽标.app"
codesign --verify --strict --verbose "dist/羽标.app"
