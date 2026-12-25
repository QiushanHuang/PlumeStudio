#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
files=()
for source in Sources/*.swift; do
  if [[ "$source" != "Sources/main.swift" ]]; then files+=("$source"); fi
done
swiftc -whole-module-optimization -Onone -j 1 -module-cache-path build/cache "${files[@]}" Tests/main.swift -o build/tests
build/tests
