#!/bin/bash
# tools/release.sh N "commit message": publishes WL Helper 1.0.0-beta.N, only when the gate is clean.
# Expects CHANGELOG.md already holding the "## [1.0.0-beta.N] — date" section and the toc at beta.N-1.
# Steps: LibForeverData refresh, toc bump, CHANGELOG tidy, WhatsNew.lua, gate (tools/test/gate.py)
# must say "0 FAIL", commit, package in the wt37 worktree, tag, push, GitHub release (latest, never
# a prerelease: WowUp skips those), then install into the game's AddOns folder.
set -u
N="$1"; MSG="$2"
DEV="/g/World of Warcraft/_forever_/_dev/WLHelper"
WT="/g/World of Warcraft/_forever_/_dev/wt37"
PREV=$((N-1))
NOTES="$(mktemp -t wlhnotes.XXXXXX)"
cd "$DEV" || exit 1
export PYTHONIOENCODING=utf-8
python -I tools/forever_data_refresh.py || { echo "ABORT: forever data"; exit 1; }
sed -i "s/^## Version: 1.0.0-beta.$PREV\$/## Version: 1.0.0-beta.$N/" WLHelper/WLHelper.toc
grep -q "^## Version: 1.0.0-beta.$N\$" WLHelper/WLHelper.toc || { echo "ABORT: toc version"; exit 1; }
grep -q "^## \[1.0.0-beta.$N\]" CHANGELOG.md || { echo "ABORT: no CHANGELOG section for beta.$N"; exit 1; }
python tools/clfix.py || { echo "ABORT: clfix"; exit 1; }
python tools/make_whatsnew.py >/dev/null || { echo "ABORT: whatsnew"; exit 1; }
OUT=$(python tools/test/gate.py 2>&1 < /dev/null | grep -E "^TOTAL|  FAIL ")
echo "$OUT"
echo "$OUT" | grep -q "^TOTAL: [0-9]* PASS, 0 FAIL" || { echo "ABORT: gate not clean, nothing published"; exit 1; }
git add -A WLHelper WLHelper_Gear WLHelper_ForeverData tools docs CHANGELOG.md && git add -u
git commit -q -m "$MSG

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" || { echo "ABORT: commit"; exit 1; }
HEAD=$(git rev-parse HEAD)
cd "$WT" || exit 1
git fetch -q && git checkout -q --detach "$HEAD" || exit 1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/package.ps1 2>&1 | tail -1
sed -i "s/beta\.[0-9]*/beta.$N/g" dist/release.json
git tag "v1.0.0-beta.$N" && git push -q origin HEAD:main "v1.0.0-beta.$N" || { echo "ABORT: push"; exit 1; }
awk "/^## \\[1.0.0-beta.$N\\]/{f=1;next} /^## \\[1.0.0-beta.$PREV\\]/{f=0} f" "$DEV/CHANGELOG.md" > "$NOTES"
gh release create "v1.0.0-beta.$N" "dist/WLHelper-1.0.0-beta.$N.zip" dist/release.json --title "1.0.0-beta.$N" --notes-file "$NOTES" --latest | tail -1
echo "prerelease: $(gh release view v1.0.0-beta.$N --json isPrerelease -q .isPrerelease)"
rm -f "$NOTES"
powershell -NoProfile -ExecutionPolicy Bypass -File tools/install.ps1 2>&1 | tail -1
