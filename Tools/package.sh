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

# zipfile sets the UTF-8 filename bit for 羽标.app. Preserve executable mode
# and include only the signed bundle, without Finder metadata or sidecars.
python3 - "$app" "$out/$archive" <<'PY'
from pathlib import Path
import sys
import zipfile

app, dest = map(Path, sys.argv[1:])
with zipfile.ZipFile(dest, 'x', compression=zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in sorted(app.rglob('*')):
        if p.is_symlink():
            raise SystemExit(f'Unexpected symlink: {p}')
        if p.is_file() and p.name != '.DS_Store' and not p.name.startswith('._'):
            z.write(p, p.relative_to(app.parent))
with zipfile.ZipFile(dest) as z:
    if z.testzip() or not z.infolist():
        raise SystemExit('Invalid ZIP')
    for entry in z.infolist():
        if not entry.flag_bits & 0x800 or not entry.filename.startswith(app.name + '/'):
            raise SystemExit(f'Unexpected filename: {entry.filename!r}')
        if z.read(entry) != (app.parent / entry.filename).read_bytes():
            raise SystemExit(f'File mismatch: {entry.filename}')
PY
(
  cd "$out"
  shasum -a 256 "$archive" > SHA256SUMS.txt
  shasum -a 256 -c SHA256SUMS.txt
  ditto -x -k "$archive" extracted
)
copy="$out/extracted/羽标.app"
codesign --verify --strict --verbose=2 "$copy"
test -x "$copy/Contents/MacOS/Plume"
test "$(lipo -archs "$copy/Contents/MacOS/Plume")" = arm64
cmp "$app/Contents/MacOS/Plume" "$copy/Contents/MacOS/Plume"
cmp LICENSE "$copy/Contents/Resources/LICENSE"
echo "Verified release in $out"
