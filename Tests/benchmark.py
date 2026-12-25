"""Build an instrumented copy. The distributed app has no measurement hooks."""

import re
import sys
import tempfile
from pathlib import Path
from subprocess import run

base = Path(__file__).resolve().parent.parent
src = Path(sys.argv[1] if len(sys.argv) > 1 else 'Sources')
(base / 'build').mkdir(exist_ok=True)
stage = Path(tempfile.mkdtemp(dir=base / 'build', prefix='metrics-'))
files = []
cursor_sites = 0
for file in sorted(src.glob('*.swift')):
    if file.name == 'main.swift':
        continue
    text = file.read_text()
    if file.name == 'Art.swift':
        text = 'var perfRenders=0, perfCursors=0, perfDecodes=0\n' + text
        text, n = re.subn(r'(func render\(_ role: Role, _ side: Int\) -> CGImage \{)',
                          r'\1\n    perfRenders += 1', text)
        assert n == 1
        text, n = re.subn(r'(return CGImageSourceCreateImageAtIndex\()',
                          r'perfDecodes += 1\n    \1', text)
        assert n == 1
    cursor_sites += text.count('return NSCursor(image:')
    text = text.replace('return NSCursor(image:', 'perfCursors += 1\n      return NSCursor(image:')
    out = stage / file.name
    out.write_text(text)
    files.append(out)
assert cursor_sites == 1
flags = ['-D', 'STUDIO_CURRENT'] if (src / 'Document.swift').is_file() else []
print('Benchmark:', stage, flush=True)
(stage / 'main.swift').write_text((base / 'Tests/Benchmark/main.swift').read_text())
run(['swiftc', '-O', '-j', '1', *flags, '-module-cache-path', base / 'build/cache',
     *files, stage / 'main.swift', '-o', stage / 'bench'], check=True)
for _ in range(int(sys.argv[2]) if len(sys.argv) > 2 else 3):
    run([stage / 'bench', *sys.argv[3:]], check=True)
