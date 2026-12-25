#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build docs/images
swiftc -module-cache-path build/cache Sources/Art.swift Tools/Showcase/main.swift -o build/showcase
build/showcase
cp build/Plume.iconset/icon_256x256.png docs/images/plume.png
cp build/UI.png docs/images/workspace.png
cp build/Dark.png docs/images/workspace-dark.png
cp build/Draw.png docs/images/pixel-editor.png
