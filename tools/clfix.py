"""Tidies the French lines of CHANGELOG.md before a release: Writ(s) capitalised, "Overview" said
"vue d'ensemble", and no "…" glyph (the game's font has none). English lines (*italic*) untouched.
Run by tools/release.sh:  python tools/clfix.py"""
import os, re
p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'CHANGELOG.md')
s = open(p, encoding='utf-8').read()
out = []
for line in s.split('\n'):
    t = line.strip()
    if t.startswith('- ') and not t.startswith('*'):   # French bullet lines only (English is the *italic* line)
        line = re.sub(r'\bwrits\b', 'Writs', line)
        line = re.sub(r'\bwrit\b', 'Writ', line)
        line = line.replace('…', '...')
        line = re.sub(r"\bl'Overview\b", "la vue d'ensemble", line)
        line = re.sub(r"\bdans l'Overview\b", "dans la vue d'ensemble", line)
        line = re.sub(r"\bOverview\b", "vue d'ensemble", line)
    out.append(line)
open(p, 'w', encoding='utf-8', newline='').write('\n'.join(out))
