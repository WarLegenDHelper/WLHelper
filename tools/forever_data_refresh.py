"""Keeps WLHelper_ForeverData (LibForeverData shipped with WL Helper) on Polestar's latest release.
Run by release.sh before the gate: finds the newest "lib-v*" release of fitzforge/polestar, and when
it is newer than our copy, downloads it into a fresh folder, checks SHA256SUMS, and replaces our copy
(the .toc renamed WLHelper_ForeverData.toc, its title and notes marked, the NOTICE section added).
Prints what it did; exit 1 on any failure (release.sh then stops)."""
import json, os, re, shutil, subprocess, sys, hashlib, zipfile, tempfile
REPO = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "WLHelper_ForeverData")
TOC = os.path.join(REPO, "WLHelper_ForeverData.toc")
NOTICE_ADD = """
## Shipped with WL Helper

This folder is an unmodified copy of LibForeverData (Polestar contributors,
https://github.com/fitzforge/polestar/tree/main/forever-db), renamed WLHelper_ForeverData so that WowUp
installs it with WL Helper. Only the .toc's file name, title and notes differ. When the standalone
LibForeverData (or Polestar) is installed too, the newer copy fills the library and the other one skips.
"""
def ver(s): return tuple(int(x) for x in s.split("."))
def ours():
    m = re.search(r"^## Version: (\S+)", open(TOC, encoding="utf-8").read(), re.M)
    return m.group(1)
def gh(*a): return subprocess.run(["gh", *a], capture_output=True, text=True, check=True).stdout
tags = [l.split("\t") for l in gh("release", "list", "-R", "fitzforge/polestar", "-L", "40").splitlines()]
libs = [t[2] for t in tags if len(t) > 2 and t[2].startswith("lib-v")]
if not libs: print("forever-data: no lib release found, kept " + ours()); sys.exit(0)
latest = max(libs, key=lambda t: ver(t[5:]))
have = ours()
if ver(latest[5:]) <= ver(have): print("forever-data: up to date (" + have + ")"); sys.exit(0)
tmp = tempfile.mkdtemp(prefix="lfd_")
gh("release", "download", latest, "-R", "fitzforge/polestar", "-D", tmp)
sums = {}
for l in open(os.path.join(tmp, "SHA256SUMS"), encoding="utf-8"):
    h, n = l.split(); sums[n.lstrip("*")] = h
zname = "LibForeverData-%s.zip" % latest[5:]
if hashlib.sha256(open(os.path.join(tmp, zname), "rb").read()).hexdigest() != sums.get(zname):
    print("forever-data: checksum mismatch, nothing changed"); sys.exit(1)
x = os.path.join(tmp, "x")
z = zipfile.ZipFile(os.path.join(tmp, zname))
for n in z.namelist():
    if n.startswith("/") or ".." in n.split("/") or not n.startswith("LibForeverData/"):
        print("forever-data: unexpected path " + n); sys.exit(1)
z.extractall(x)
src = os.path.join(x, "LibForeverData")
toc = open(os.path.join(src, "LibForeverData.toc"), encoding="utf-8").read()
if "## Version: " + latest[5:] not in toc: print("forever-data: toc version differs"); sys.exit(1)
toc = toc.replace("## Title: LibForeverData", "## Title: WL Helper - Forever data (LibForeverData)")
toc = toc.replace("## Notes: ", "## Notes: LibForeverData, shipped with WL Helper (its Bags window and quest facts need it). ", 1)
os.remove(os.path.join(src, "LibForeverData.toc"))
open(os.path.join(src, "WLHelper_ForeverData.toc"), "w", encoding="utf-8", newline="").write(toc)
with open(os.path.join(src, "NOTICE.md"), "a", encoding="utf-8", newline="") as f: f.write(NOTICE_ADD)
shutil.rmtree(REPO)
shutil.copytree(src, REPO)
shutil.rmtree(tmp, ignore_errors=True)
print("forever-data: %s -> %s" % (have, latest[5:]))
