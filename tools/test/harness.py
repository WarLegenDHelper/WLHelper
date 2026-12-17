"""tools/test/harness.py: loads WL Helper into the fake client (wowstub.lua) the way the game does.

    from harness import Game
    g = Game('frFR')            # loads every file of WLHelper.toc, then ADDON_LOADED, PLAYER_LOGIN
    g.ok                        # False when a file failed to load or an event handler raised
    g.problems                  # what went wrong (load errors, handler errors, error-handler calls)
    g.lua.eval('...')           # Lua; the addon's namespace is the global WLH, its Writs part WLH.Writs

Needs lupa (pip install lupa). The repository root is found from this file's place."""
import io, os, re
import lupa.lua51 as LU

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
ADDON = os.path.join(REPO, 'WLHelper')


def toc_files(toc_path):
    out = []
    for line in io.open(toc_path, encoding='utf-8-sig'):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        out.append(line.replace('\\', '/'))
    return out


def toc_field(toc_path, field):
    for line in io.open(toc_path, encoding='utf-8-sig'):
        m = re.match(r'^## %s:\s*(.+)$' % re.escape(field), line.strip())
        if m:
            return m.group(1).strip()
    return None


class Game:
    def __init__(self, locale='frFR', saved=None, login=True, before_load=None):
        self.locale = locale
        self.lua = LU.LuaRuntime(unpack_returned_tuples=True)
        g = self.lua.globals()
        g.LOCALE = locale
        self.lua.execute(io.open(os.path.join(HERE, 'wowstub.lua'), encoding='utf-8').read())
        toc = os.path.join(ADDON, 'WLHelper.toc')
        self.lua.eval('function(v) STUB.version = v end')(toc_field(toc, 'Version') or '0')
        self.problems = []
        if saved:
            self.lua.execute(saved)
        if before_load:
            before_load(self)
        self.ns = self.lua.eval('{}')
        g.WLH = self.ns
        loader = self.lua.eval('''function(src, name, ns)
            local f, err = loadstring(src, "@" .. name)
            if not f then return "compile: " .. tostring(err) end
            local ok, e = pcall(f, "WLHelper", ns)
            if not ok then return "load: " .. tostring(e) end
            return nil
        end''')
        self.files = toc_files(toc)
        for rel in self.files:
            p = os.path.join(ADDON, rel)
            if not os.path.exists(p):
                self.problems.append('missing file ' + rel)
                continue
            err = loader(io.open(p, encoding='utf-8-sig', errors='replace').read(), 'Interface/AddOns/WLHelper/' + rel, self.ns)
            if err:
                self.problems.append(err)
        if login:
            self.fire('ADDON_LOADED', 'WLHelper')
            self.fire('VARIABLES_LOADED')
            self.fire('PLAYER_LOGIN')
            self.fire('PLAYER_ENTERING_WORLD', True, False)
            self.timers(10)
            self.timers(60)
        self.collect()

    def fire(self, event, *args):
        return self.lua.eval('function(e, ...) return STUB.Fire(e, ...) end')(event, *args)

    def timers(self, seconds=0):
        return self.lua.eval('function(s) return STUB.RunTimers(s) end')(seconds)

    def collect(self):
        errs = self.lua.eval('function() local t = STUB.errors; STUB.errors = {}; return t end')()
        for i in range(1, len(errs) + 1):
            self.problems.append(str(errs[i]))
        return self.problems

    def call(self, code):
        """Runs Lua code in a protected call; returns (ok, result or error text)."""
        f = self.lua.eval('function(src) local f, e = loadstring(src); if not f then return false, e end; return pcall(f) end')
        r = f(code)
        if isinstance(r, tuple):
            return r[0], (r[1] if len(r) > 1 else None)
        return r, None

    @property
    def ok(self):
        return not self.problems
