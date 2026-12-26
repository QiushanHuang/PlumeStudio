#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build docs/images
swiftc -module-cache-path build/cache Sources/{Art,Language,Phrase}.swift Tools/Showcase/main.swift -o build/showcase
build/showcase
cp build/Plume.iconset/icon_256x256.png docs/images/plume.png
for suffix in '' '-en'; do
  cp "build/UI$suffix.png" "docs/images/workspace$suffix.png"
  cp "build/Dark$suffix.png" "docs/images/workspace-dark$suffix.png"
  cp "build/Draw$suffix.png" "docs/images/pixel-editor$suffix.png"
done
