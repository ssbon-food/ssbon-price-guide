"""릴리스용: version.json과 모든 페이지의 BUILD 상수를 함께 올림.
사용: python3 tools/bump_version.py 1.12.2 "변경 요약"
"""
import json, re, sys, glob, datetime
ver, note = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else '')
v = json.load(open('version.json', encoding='utf-8'))
v.update(version=ver, date=datetime.date.today().isoformat(), note=note or v.get('note', ''))
json.dump(v, open('version.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
n = 0
for fn in glob.glob('*.html'):
    s = open(fn, encoding='utf-8').read()
    s2, k = re.subn(r"var BUILD='[^']*'", f"var BUILD='{ver}'", s)
    if k:
        open(fn, 'w', encoding='utf-8').write(s2); n += 1
print(f'version {ver}: version.json + {n} pages')
