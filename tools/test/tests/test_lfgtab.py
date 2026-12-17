"""A WL Helper tab on the game's Group Finder, under LFG Forever's (report: "can't you make a button
like that on the LFG, like LFG Forever?"). Built when Blizzard_GroupFinder_VanillaStyle loads, from
LargeSideTabButtonTemplate, under LFG Forever's tab when it exists (else the Who tab), placed again on
show; a left click closes the game's window (out of combat only) and opens Groups > Trouver un groupe;
nothing when the Groups module is off; never a field written on LFGParentFrame."""
import io, os
import lupa.lua51 as LU
from harness import ADDON
LOCALES = ('frFR',)


def run(Game, ok):
    lua = LU.LuaRuntime(unpack_returned_tuples=True)
    D = ADDON
    lua.execute(r'''
    local function Frame(name)
      local f = { _scripts = {}, _hooks = {}, _shown = true, _points = {} }
      function f:SetScript(k, fn) self._scripts[k] = fn end
      function f:HookScript(k, fn) self._hooks[k] = fn end
      function f:RegisterEvent() end
      function f:ClearAllPoints() self._points = {} end
      function f:SetPoint(...) self._points[#self._points + 1] = { ... } end
      function f:SetChecked() end
      function f:Hide() self._shown = false end
      function f:Show() self._shown = true end
      function f:SetFillToInterior() end
      function f:SetCustomOnMouseUpHandler(fn) self._up = fn end
      f.Icon = { SetTexture = function(s, t) s.tex = t end, SetSize = function() end, SetAtlas = function() end }
      if name then _G[name] = f end
      return f
    end
    FrameMaker = Frame
    CreateFrame = function(kind, name, parent, tmpl) local f = Frame(name); f.tmpl = tmpl; f.parent = parent; return f end
    COMBAT = false
    InCombatLockdown = function() return COMBAT end
    HIDDEN = 0
    HideUIPanel = function(f) HIDDEN = HIDDEN + 1 end
    OPENED = nil
    OFF = false
    ''')
    setup = lua.eval(r'''function()
      local ns = { WP = { ShowEventsTab = function(k) OPENED = k end, ShowOrdersTab = function(k) ORDERS = k end, ModuleOff = function(m) return OFF and m == "events" end,
                   ModuleOn = function(m) return not ((OFF and m == "events") or (OFFO and m == "orders")) end },
                   L = function(s) return s end }
      return { Writs = ns, LOGO = "logo" }
    end''')
    root = setup()
    src = io.open(os.path.join(D, 'Writs', 'LFGTab.lua'), encoding='utf-8').read()
    chunk = lua.eval('function(src) return loadstring(src, "LFGTab.lua") end')(src)
    chunk('WLHelper', root)
    WP = root.Writs.WP
    SAME = lua.eval('function(a, b) return rawequal(a, b) end')
    ok(WP.LFGTab() is None, 'nothing before the Group Finder exists')
    lua.execute(r'''
    LFGParentFrame = FrameMaker("LFGParentFrame")
    LFGParentFrame.WhoListingTab = FrameMaker()
    SNAP = {}; for k, v in pairs(LFGParentFrame) do SNAP[k] = v end
    ''')
    WP.BuildLFGTab()
    t = WP.LFGTab()
    ok(t is not None and t.tmpl == 'LargeSideTabButtonTemplate', 'the tab, a side tab like the game\'s')
    ok(t is not None and SAME(t.parent, lua.globals().LFGParentFrame), 'on the Group Finder')
    ok(t is not None and SAME(t._points[1][2], lua.globals().LFGParentFrame.WhoListingTab), 'under the Who tab')
    ok(t is not None and t.Icon.tex == 'logo', 'the WL Helper logo')
    lua.execute('LFGForeverBlizzardTab = FrameMaker()')
    t._hooks['OnShow'](t)
    ok(SAME(t._points[1][2], lua.globals().LFGForeverBlizzardTab), 'under LFG Forever\'s tab once it exists')
    t._up(t, 'LeftButton', True)
    ok(lua.globals().OPENED == 'find' and lua.globals().HIDDEN == 1, 'a click: the game\'s window closes, Trouver un groupe opens')
    lua.execute('OPENED = nil; COMBAT = true')
    t._up(t, 'LeftButton', True)
    ok(lua.globals().OPENED == 'find' and lua.globals().HIDDEN == 1, 'in combat: opens, the game\'s window left alone')
    lua.execute('OPENED = nil; COMBAT = false; OFF = true')
    t._up(t, 'LeftButton', True)
    ok(lua.globals().OPENED is None, 'Groups module off: nothing')
    same = lua.eval('function() for k, v in pairs(LFGParentFrame) do if SNAP[k] ~= v then return k end end for k in pairs(SNAP) do if LFGParentFrame[k] == nil then return k end end return true end')()
    ok(same is True, 'no field written on LFGParentFrame (%s)' % same)
    t2 = WP.LFGTab(2)
    ok(t2 is not None and SAME(t2._points[1][2], t), 'the crafting orders tab, under ours')
    ok(t2 is not None and 'Trade_BlackSmithing' in str(t2.Icon.tex), 'with a crafting icon')
    lua.execute('OFF = false; HIDDEN = 0')
    t2._up(t2, 'LeftButton', True)
    ok(lua.globals().ORDERS == 'find' and lua.globals().HIDDEN == 1, 'a click opens Orders > find a crafter')
    WP.BuildLFGTab()
    ok(SAME(WP.LFGTab(), t) and SAME(WP.LFGTab(2), t2), 'built once')
    lua.execute('OFF = true; OFFO = true')
    root.Writs.WP.AnchorLFGTabs()
    ok(not t._shown and not t2._shown, 'Groups and Orders modules off: both tabs hidden')
    lua.execute('OFF = true; OFFO = false')
    root.Writs.WP.AnchorLFGTabs()
    ok(not t._shown and t2._shown and SAME(t2._points[1][2], lua.globals().LFGForeverBlizzardTab), 'only Orders on: its tab moves up under the last one')
    lua.execute('OFF = false; OFFO = false')
    root.Writs.WP.AnchorLFGTabs()
    ok(t._shown and t2._shown and SAME(t2._points[1][2], t), 'both on again: both back, in order')
