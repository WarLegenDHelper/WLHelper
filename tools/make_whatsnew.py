# Builds WLHelper/WhatsNew.lua from CHANGELOG.md: the last 15 versions, with their date and, per
# entry, its section (added / changed / fixed), a French title + description (from "**Title** : text")
# and the English title + description (from the italic line under it, "Title: text").
# Run by tools/release.sh:  python tools/make_whatsnew.py [repo root]
import io, re, sys
import os
dev = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
log = io.open(dev + '/CHANGELOG.md', encoding='utf-8').read()
parts = re.split(r'(?m)^## \[(.+?)\]([^\n]*)\n', log)
SECT = {'ajout': 'add', 'modifi': 'chg', 'corrig': 'fix', 'retir': 'chg', 'sécurité': 'fix'}

def clean(t):
    t = re.sub(r'\s*\(T-\d+(?:,\s*T-\d+)*\)', '', t)         # ticket refs stay in the changelog
    t = t.replace('`', '')
    return re.sub(r'\s+', ' ', t).strip()

def split_fr(t):
    m = re.match(r'^\*\*(.+?)\*\*\s*(\([^)]*\))?\s*[:：]?\s*(.*)$', t)
    if m:
        title = clean(m.group(1))
        rest = clean(m.group(3) or '')
        return title, rest[:1].upper() + rest[1:]
    t = clean(re.sub(r'\*\*(.+?)\*\*', r'\1', t))
    return '', t

def split_en(t):
    t = clean(t)
    i = t.find(': ')
    if 0 < i < 60:
        d = t[i + 2:]
        return t[:i], d[:1].upper() + d[1:]
    return t, ''

out = []
i = 1
while i + 2 < len(parts) + 1 and i < len(parts):
    ver, body = parts[i], parts[i + 2]
    dm = re.search(r'\d{4}-\d{2}-\d{2}', parts[i + 1] or '')
    date = dm.group(0) if dm else ''
    i += 3
    if ver.lower() == 'unreleased':
        continue
    items, sect, cur = [], 'chg', None
    for line in body.splitlines():
        s = line.strip()
        if not s:
            continue
        if s.startswith('### '):
            low = s[4:].lower()
            sect = next((v for k, v in SECT.items() if low.startswith(k)), 'chg')
            continue
        m = re.match(r'^\*(.+)\*$', s)
        if m and cur is not None:
            cur['en'] = split_en(m.group(1))
            continue
        if s.startswith('- '):
            cur = {'s': sect, 'fr': split_fr(s[2:]), 'en': None}
            items.append(cur)
        elif cur is not None and not m:
            # a wrapped French line
            t, d = cur['fr']
            cur['fr'] = (t, clean(d + ' ' + s))
    out.append((ver, date, items))
    if len(out) >= 15:
        break

def q(s):
    return '"' + (s or '').replace('\\', '\\\\').replace('"', '\\"') + '"'

lines = ['-- WhatsNew.lua: generated from CHANGELOG.md by the release (make_whatsnew.py; do not edit by hand).',
         '-- Per version: v, date, items = { { s = "add"|"chg"|"fix", fr = { title, text }, en = { title, text } } }',
         'local _, ns = ...', 'ns.WHATSNEW = {']
for ver, date, items in out:
    lines.append('  { v = %s, date = %s, items = {' % (q(ver), q(date)))
    for it in items:
        en = it['en'] or ('', '')
        lines.append('    { s = %s, fr = { %s, %s }, en = { %s, %s } },' % (q(it['s']), q(it['fr'][0]), q(it['fr'][1]), q(en[0]), q(en[1])))
    lines.append('  } },')
lines.append('}')
io.open(dev + '/WLHelper/WhatsNew.lua', 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')
print(len(out), 'versions')
