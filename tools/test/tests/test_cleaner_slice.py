"""Bags cleaner (Writs/Cleaner.lua): the quest index is built in slices of a few ms (it froze slower
machines: "script ran too long"), the list waits while it is built, and it is right once done."""
LOCALES = ('frFR', 'enUS')


def run(Game, ok):
    g = Game(login=False)
    lua = g.lua
    lua.globals().ROOT = g.ns
    g.fire('ADDON_LOADED', 'WLHelper'); g.fire('PLAYER_LOGIN')
    r = lua.eval(r'''function()
      local CL = ROOT.Writs.WP.Cleaner
      local QUESTS = {}
      local ids = {}
      for i = 1, 400 do ids[i] = 5000 + i; QUESTS[5000 + i] = { name = "Q" .. i, objectives = { { kind = "item", target = 70000 + i } } } end
      local oldLib = _G.LibForeverData
      _G.LibForeverData = { Get = function(kind, id) if kind == "quest" then return QUESTS[id] end end,
                            Ids = function(kind) return kind == "quest" and ids or {} end }
      local t = 0
      local oldClock = debugprofilestop
      debugprofilestop = function() t = t + 1; return t end   -- every call: 1 ms later
      local out = {}
      local alreadyBuilt = CL._IndexReady()
      if alreadyBuilt then debugprofilestop = oldClock; _G.LibForeverData = oldLib; return "built" end
      out[#out + 1] = tostring(CL._BuildIndex(4))
      out[#out + 1] = tostring(CL._Indexing())
      local n = 0
      while not CL._BuildIndex(4) and n < 1000 do n = n + 1 end
      out[#out + 1] = tostring(n)
      out[#out + 1] = tostring(CL._Indexing())
      debugprofilestop = oldClock
      _G.LibForeverData = oldLib
      return table.concat(out, ",")
    end''')()
    print('      slices', r)
    p = r.split(',')
    if r == 'built':
        ok(False, 'the index was built before the test could slice it')
    else:
        ok(p[0] == 'false' and p[1] == 'true', 'one slice of 4 ms does not build 400 quests; the index says it is on its way')
        ok(int(p[2]) >= 2, 'it takes several slices (%s more)' % p[2])
        ok(p[3] == 'false', 'once done, no longer building')
