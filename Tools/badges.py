"""Generate the self-contained linked badges used in the bilingual README."""
from html import escape
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / 'docs' / 'badges'
OUT.mkdir(exist_ok=True)

# Small monochrome line icons on a 20 × 20 grid.
ICONS = {
    'language': '<circle cx="10" cy="10" r="8"/><ellipse cx="10" cy="10" rx="3.6" ry="8"/><path d="M2 10h16"/>',
    'download': '<path d="M10 2v10m-4-4 4 4 4-4M3 12v4a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-4"/>',
    'release': '<path d="M2.5 3h8l7 7-7.5 7.5-7.5-7.5z"/><circle cx="7" cy="7" r="1.3"/>',
    'verify': '<path d="M10 2 3.5 4.5V10c0 4 4 7 6.5 8 2.5-1 6.5-4 6.5-8V4.5zM7 10l2 2 4-4"/>',
    'guide': '<path d="M10 5C8 3 4.5 3 2 4v12c2.5-1 6-1 8 1 2-2 5.5-2 8-1V4c-2.5-1-6-1-8 1v12"/>',
    'code': '<path d="M6 5 1.5 10 6 15m8-10 4.5 5L14 15M12 3 8 17"/>',
    'speed': '<path d="M3 15a8 8 0 1 1 14 0M10 12l4-5"/><circle cx="10" cy="12" r="1.5"/>',
    'license': '<path d="M5 2h7l4 4v12H5zM12 2v5h4M8 11h5M8 14h4"/>',
    'mac': '<rect x="2" y="3" width="16" height="11" rx="2"/><path d="M10 14v3m-4 0h8"/>',
    'issues': '<path d="M4 3h12a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H9l-5 3v-3a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM6 8h8M6 11h5"/>',
}
VIOLET = '#5645CC'
TEAL = '#09695F'
NAVY = '#293047'
GRAY = '#48536B'
BADGES = [
    ('english', 'language', 'English', 102, NAVY),
    ('zh-hans', 'language', '简体中文', 109, VIOLET),
    ('download-en', 'download', 'Download for Mac', 171, VIOLET),
    ('download-zh', 'download', '下载 Mac 版', 131, VIOLET),
    ('release-en', 'release', 'Release 1.3', 129, NAVY),
    ('release-zh', 'release', '1.3 更新说明', 132, NAVY),
    ('checksum', 'verify', 'SHA-256', 106, TEAL),
    ('mac', 'mac', 'macOS 14+ · arm64', 186, NAVY),
    ('guide-en', 'guide', 'User guide', 121, NAVY),
    ('guide-zh', 'guide', '使用手册', 106, NAVY),
    ('build-en', 'code', 'Build', 81, GRAY),
    ('build-zh', 'code', '源码构建', 108, GRAY),
    ('speed-en', 'speed', 'Benchmarks', 136, TEAL),
    ('speed-zh', 'speed', '性能测试', 108, TEAL),
    ('license', 'license', 'MIT', 73, GRAY),
    ('issues-en', 'issues', 'Report an issue', 153, NAVY),
    ('issues-zh', 'issues', '反馈问题', 108, NAVY),
    ('code-en', 'code', 'Implementation', 154, GRAY),
    ('code-zh', 'code', '实现与参考', 123, GRAY),
]

for name, icon, label, width, color in BADGES:
    title = escape(label)
    svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="32" viewBox="0 0 {width} 32" role="img" aria-label="{title}">
  <title>{title}</title>
  <rect x=".5" y=".5" width="{width-1}" height="31" rx="8" fill="{color}" stroke="#ffffff" stroke-opacity=".22"/>
  <g transform="translate(11 6)" fill="none" stroke="#ffffff" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round">{ICONS[icon]}</g>
  <text x="{width/2+12}" y="21" text-anchor="middle" font-family="Arial, Helvetica, PingFang SC, Microsoft YaHei, sans-serif" font-size="13.5" font-weight="600" fill="#ffffff">{title}</text>
</svg>
"""
    (OUT / f'{name}.svg').write_text(svg, encoding='utf-8')
