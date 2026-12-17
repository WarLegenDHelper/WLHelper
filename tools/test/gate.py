"""tools/test/gate.py: WL Helper's offline test gate. Prints one line per check and
"TOTAL: N PASS, M FAIL"; exit code 1 on any FAIL. release.sh publishes only on 0 FAIL.

    python tools/test/gate.py            every check, both languages
    python tools/test/gate.py raidprep   only the module tests whose file name contains "raidprep"

Checks: every .lua compiles; the addon loads and logs in without an error (frFR, enUS); every
window, tab and settings page opens without an error; in English no shown text is left in French;
in French no shown text uses the "…" glyph (the game's font has none); then tools/test/tests/test_*.py
(each defines run(Game, check))."""
import glob, importlib.util, io, os, re, sys, traceback
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from harness import Game, ADDON, REPO
import lupa.lua51 as LU

results = []


def check(ok, name, detail=''):
    results.append((bool(ok), name, detail))
    print(('  PASS ' if ok else '  FAIL ') + name + (('  -- ' + str(detail)[:400]) if (detail and not ok) else ''))
    return bool(ok)


def compile_all():
    lua = LU.LuaRuntime()
    comp = lua.eval('function(src, name) local f, err = loadstring(src, name); return err end')
    bad = []
    n = 0
    for folder in ('WLHelper', 'WLHelper_Gear'):
        for p in glob.glob(os.path.join(REPO, folder, '**', '*.lua'), recursive=True):
            n += 1
            e = comp(io.open(p, encoding='utf-8-sig', errors='replace').read(), os.path.relpath(p, REPO))
            if e:
                bad.append(e)
    check(not bad, 'compile: %d Lua files' % n, '; '.join(bad))


# windows: (label, Lua code); each runs in a protected call, then the timers run
WINDOWS = [
    ('home', 'WLH.Writs.WP.OpenHome()'),
    ('guide', 'WLH.ShowGuide()'),
    ('guide view', 'WLH.ShowGuideView()'),
    ('picker', 'WLH.ShowPicker()'),
    ('overview', 'WLH.ShowOverview("SunkenTemple")'),
    ('summary', 'WLH.ShowSummary({ "SunkenTemple" })'),
    ('bosses', 'WLH.ShowBosses("SunkenTemple")'),
    ('whats new', 'WLH.ShowWhatsNew()'),
    ('welcome', 'WLH.Writs.WP.ShowWelcome(true)'),
    ('reputations', 'WLH.Writs.WP.ShowReps()'),
    ('raid prep', 'WLH.Writs.WP.RaidPrep.Toggle(true)'),
    ('raid prep enchants', 'WLH.Writs.WP.RaidPrep.SetTab("ench"); WLH.Writs.WP.RaidPrep.Fill(); WLH.Writs.WP.RaidPrep.SetTab("cons"); WLH.Writs.WP.RaidPrep.Fill()'),
    ('bags', 'WLH.Writs.WP.Cleaner.Toggle()'),
]
SLASH = ['', 'writs', 'orders', 'guild', 'events', 'lfg', 'gear', 'help', 'reglages', 'tracker', 'list', 'calendar', 'tactique',
         'boss', 'rapports', 'mem', 'raid', 'reps', 'pvp', 'cles', 'agenda', 'farm']
TABS = {
    'WLH.Writs.WP.ShowGuildTab': ['members', 'pvp', 'keys'],
    'WLH.Writs.WP.ShowOrdersTab': ['find', 'ask', 'board', 'mine', 'recv'],
    'WLH.Writs.WP.ShowEventsTab': ['find', 'upcoming', 'mine', 'create', 'people'],
    'WLH.Writs.WP.ShowTab': ['today', 'all', 'shop', 'favor', 'route'],
}

FRENCH = re.compile(r"[éèêàçùôîûœ«»]|\b(?:les|des|une|pour|avec|dans|sur|tes|ton|ta|clic|Réglages|ouvre)\b")
# a shown text may carry French on purpose: names of places, NPCs, items and quests the game gives
ALLOW_FR = re.compile(r"WaR LegenD|Orgrimmar|Hache-Tripes|Baie-du-Butin")


def shown_texts(g):
    f = g.lua.eval('''function()
        local out = {}
        for _, f in ipairs(STUB.frames) do
            local t = rawget(f, "_text")
            if type(t) == "string" and t ~= "" and f:IsVisible() then out[#out + 1] = t end
        end
        return out
    end''')
    t = f()
    return [t[i] for i in range(1, len(t) + 1)]


def open_everything(g, locale):
    WP = 'WLH.Writs.WP'
    for label, code in WINDOWS:
        ok, err = g.call(code)
        g.timers(1)
        probs = g.collect()
        check(ok and not probs, '%s: open %s' % (locale, label), err or '; '.join(probs[:3]))
        g.problems = []
    for cmd in SLASH:
        ok, err = g.call('SlashCmdList["WLDUNGEONTOOL"]("%s")' % cmd)
        g.timers(1)
        probs = g.collect()
        check(ok and not probs, '%s: /wlh %s' % (locale, cmd), err or '; '.join(probs[:3]))
        g.problems = []
    for fn, keys in TABS.items():
        for k in keys:
            ok, err = g.call('if %s then %s("%s") end' % (fn, fn, k))
            g.timers(1)
            probs = g.collect()
            check(ok and not probs, '%s: %s("%s")' % (locale, fn.split('.')[-1], k), err or '; '.join(probs[:3]))
            g.problems = []
    # every settings page: built and shown
    ok, err = g.call('''
        SlashCmdList["WLDUNGEONTOOL"]("reglages")
        local n, bad = 0, {}
        for _, f in ipairs(STUB.frames) do
            if type(rawget(f, "Build")) == "function" and rawget(f, "built") == false then
                n = n + 1
                local ok, e = pcall(f.Build, f)
                if not ok then bad[#bad + 1] = tostring(e) end
            end
        end
        SETTINGS_PAGES = n
        if #bad > 0 then error(table.concat(bad, " | ")) end
    ''')
    g.timers(1)
    probs = g.collect()
    n = g.lua.globals().SETTINGS_PAGES
    check(ok and not probs and (n or 0) >= 8, '%s: every settings page builds (%s)' % (locale, n), err or '; '.join(probs[:3]))
    g.problems = []


def text_checks(g, locale):
    texts = shown_texts(g)
    if locale == 'enUS':
        bad = sorted({t for t in texts if FRENCH.search(re.sub(r'\|c%x{8}|\|r|\|T[^|]*\|t', '', t)) and not ALLOW_FR.search(t)})
        BASE = os.path.join(HERE, 'french_in_english.txt')
        known = set()
        if os.path.exists(BASE):
            known = {l.rstrip('\n') for l in io.open(BASE, encoding='utf-8') if l.strip()}
        new = [t for t in bad if t not in known]
        if os.environ.get('WLH_RESET_BASELINE'):
            io.open(BASE, 'w', encoding='utf-8').write('\n'.join(bad) + '\n')
            new = []
        check(not new, 'enUS: no new French text on screen (%d known in french_in_english.txt)' % len(known), ' || '.join(new[:8]))
    else:
        bad = sorted({t for t in texts if '…' in t})
        check(not bad, 'frFR: no "…" glyph on screen', ' || '.join(bad[:5]))


def module_tests(only):
    for p in sorted(glob.glob(os.path.join(HERE, 'tests', 'test_*.py'))):
        name = os.path.basename(p)[5:-3]
        if only and only not in name:
            continue
        spec = importlib.util.spec_from_file_location('t_' + name, p)
        m = importlib.util.module_from_spec(spec)
        try:
            spec.loader.exec_module(m)
            for loc in getattr(m, 'LOCALES', ('frFR',)):
                m.run(lambda **kw: Game(loc, **kw), lambda ok, label, detail='': check(ok, '%s %s: %s' % (name, loc, label), detail))
        except Exception:
            check(False, name + ': raised', traceback.format_exc().splitlines()[-1])


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else None
    if not only:
        compile_all()
        for loc in ('frFR', 'enUS'):
            g = Game(loc)
            check(g.ok, '%s: load and log in' % loc, '; '.join(g.problems[:5]))
            g.problems = []
            open_everything(g, loc)
            text_checks(g, loc)
    module_tests(only)
    npass = sum(1 for r in results if r[0])
    nfail = len(results) - npass
    print('TOTAL: %d PASS, %d FAIL' % (npass, nfail))
    sys.exit(1 if nfail else 0)


if __name__ == '__main__':
    main()
