"""'Prépa raid' (Writs/RaidPrep.lua + RaidPrepData.lua): the consumables and enchants of a spec, what you
have, prices from the AH scan, the cheapest of a "pick the cheapest" line, the player's own pick and
amounts, the buy queue (nothing already held, nothing the scan saw absent), enchants read on the gear
(two-hander vs one-hander, known enchant number -> done, none -> missing), the window, and the data
(every class has specs, every line has items)."""
LOCALES = ('frFR', 'enUS')


def run(Game, ok):
    g = Game()
    lua = g.lua
    lua.globals().ROOT = g.ns
    lua.execute(r'''
    UnitClass = function() return "Mage", "MAGE" end
    BAGS = { [13512] = 1, [40] = 5 }
    C_Item = C_Item or {}
    C_Item.GetItemCount = function(id) return BAGS[id] or 0 end
    GetItemCount = C_Item.GetItemCount
    LINKS = { [16] = "item:900:0:", [9] = "item:901:7665:", [10] = "item:902:0:", [1] = "item:903:2588:" }
    GetInventoryItemLink = function(_, slot) return LINKS[slot] and ("|cff|H" .. LINKS[slot] .. "|h[x]|h|r") or nil end
    local INV = { [900] = "INVTYPE_2HWEAPON", [910] = "INVTYPE_WEAPON", [920] = "INVTYPE_2HWEAPON", [921] = "INVTYPE_2HWEAPON" }
    local WSUB = { [920] = 10, [921] = 8 }
    C_Item.GetItemInfoInstant = function(id) return id, "", "", INV[id] or "INVTYPE_HEAD", 0, WSUB[id] and 2 or 4, WSUB[id] or 1 end
    GetItemInfoInstant = C_Item.GetItemInfoInstant
    local now = time()
    WLWritsDB.ah = { [20] = { p = 30000, q = 5, t = now }, [21] = { p = 10000, q = 9, t = now }, [22] = { p = 50000, q = 2, t = now },
      [30] = { p = 0, q = 0, t = now }, [13512] = { p = 200000, q = 3, t = now } }
    local RP = ROOT.Writs.WP.RaidPrep
    REAL = RP.DATA
    RP.DATA = setmetatable({}, { __index = REAL })
    RP.DATA["MAGE/testspec"] = { date = "test", ench = {
        { slot = "2h", spell = 1, ids = { 7662 }, fx = "+65 Spell Power" }, { slot = "mh", spell = 2, ids = { 8217 } },
        { slot = "wrist", spell = 3, ids = { 7665 }, fx = "+16 Spell Power" }, { slot = "hands", spell = 4, ids = { 2615 } },
        { slot = "head", item = 5 } },
      cons = {
        { k = "flask", items = { 13512 }, fx = "+150 Spell Power" },
        { k = "elixir", items = { 20, 21, 22 }, any = true, fx = "+2% Critical Strike Chance" },
        { k = "food", items = { 40, 41 }, fx = "+28 Spell Power" },
        { k = "potion", items = { 30 } },
        { k = "prot", items = { 22 }, opt = true, note = "Onyxia" },
      } }
    RP.SetSpec("MAGE/testspec")
    ''')
    r = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      local out = {}
      local lines = RP.Lines(RP.SpecKey())
      for _, l in ipairs(lines) do out[#out + 1] = string.format("%s pick=%d qty=%d have=%d need=%d price=%s src=%s", l.kind, l.pick, l.qty, l.have, l.need, tostring(l.price), tostring(l.src)) end
      return table.concat(out, "\n"), RP.SpecKey()
    end''')()
    txt, spec = r
    print('      ' + txt.replace('\n', '\n      '))
    ok(spec == 'MAGE/testspec', 'the chosen spec is kept')
    L = dict((l.split()[0], l) for l in txt.split('\n'))
    ok('pick=13512 qty=1 have=1 need=0' in L['flask'], 'flask: one held, nothing to buy')
    ok('pick=21' in L['elixir'] and 'need=2' in L['elixir'], '"pick the cheapest": the cheapest of three, two per raid')
    ok('have=5 need=0' in L['food'], 'food held counts')
    ok('src=absent' in L['potion'], 'potion the scan saw absent is marked')
    ok('qty=0' in L['prot'], 'optional line starts at 0')
    order = [l.split()[0] for l in txt.split('\n')]
    ok(order == ['flask', 'elixir', 'food', 'potion', 'prot'], f'lines in kind order: {order}')
    b = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      local spec = RP.SpecKey()
      local l = RP.Lines(spec)
      local q = RP.BuyList(spec)
      local s = {}
      for _, e in ipairs(q) do s[#s + 1] = e.id .. "x" .. e.qty end
      local m, cost, unk = RP.Totals(l)
      -- the player's own pick and amount
      RP.SetQty(l[3].key, 7)
      ROOT.Writs.WP.RaidPrep.Fill()
      WLWritsCharDB.raidPrep.pick[l[2].key] = 22
      local l2 = RP.Lines(spec)
      local q2 = RP.BuyList(spec)
      local s2 = {}
      for _, e in ipairs(q2) do s2[#s2 + 1] = e.id .. "x" .. e.qty end
      return table.concat(s, ","), m, cost, table.concat(s2, ","), l2[2].pick
    end''')()
    print('      buy', b[0], 'to get', b[1], 'cost', b[2], '| after', b[3])
    ok(b[0] == '21x2', 'buy list: only the missing elixirs (potion absent, rest held)')
    ok(b[1] == 6 and b[2] == 20000, 'totals: 6 to get, only the 2 priced elixirs cost (2 g)')
    ok(b[4] == 22 and '22x2' in b[3] and '40x2' in b[3], 'own pick and own amount are kept')
    e = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      local s = {}
      for _, r in ipairs(RP.Enchants(RP.SpecKey())) do s[#s + 1] = r.slot .. "=" .. r.state end
      LINKS[16] = "item:910:8217:"
      local s2 = {}
      for _, r in ipairs(RP.Enchants(RP.SpecKey())) do s2[#s2 + 1] = r.slot .. "=" .. r.state end
      return table.concat(s, " "), table.concat(s2, " ")
    end''')()
    print('      ench', e[0], '|', e[1])
    ok('2h=missing' in e[0] and 'mh=' not in e[0], 'two-hander worn: the 2H line, no one-hand line')
    ok('wrist=done' in e[0] and 'hands=missing' in e[0], 'known enchant number -> done, none -> missing')
    ok('head=enchanted' in e[0], 'an arcanum with no known number: "enchanted"')
    ok('mh=done' in e[1] and '2h=' not in e[1], 'one-hander worn: the one-hand line')
    m = lua.eval(r"""function()
      local RP = ROOT.Writs.WP.RaidPrep
      RP.REAGENTS[4] = { 20, 2, 21, 3, 30, 1 }    -- 2 x 3 g, 3 x 1 g, one absent
      BAGS[21] = 1
      local e = { slot = "hands", spell = 4 }
      local c, unk = RP.EnchantCost(e)
      local q = RP.EnchantBuyList(e)
      local s = {}
      for _, x in ipairs(q) do s[#s + 1] = x.id .. "x" .. x.qty end
      local row = { slot = "hands", list = { e, { slot = "hands", spell = 6 } } }
      local p1 = RP.EnchantPick("S", row).spell
      RP.SetEnchantPick("S", "hands", row.list[2])
      local p2 = RP.EnchantPick("S", row).spell
      local mt = RP.MaterialsText(e)
      BAGS[21] = nil
      return c, unk, table.concat(s, ","), p1, p2, RP.EnchantCost({ spell = 999999 }) == nil, mt
    end""")()
    print('      enchant cost', m[0], m[1], m[2], m[3], m[4])
    ok(m[0] == 90000 and m[1] is True, 'enchant materials cost: priced ones summed, an absent one flagged')
    ok(m[2] == '20x2,21x2', 'materials to buy: held ones subtracted, absent ones skipped')
    ok(m[3] == 4 and m[4] == 6, "the guide's first enchant by default, the player's pick kept")
    ok(m[5], 'an enchant with no known materials has no cost')
    print('      materials', m[6])
    ok(m[6].count('2 ×') == 2 and '1 ×' in m[6], 'the row says what to buy, what you hold taken off')
    w = lua.eval(r"""function()
      local RP = ROOT.Writs.WP.RaidPrep
      local d = RP.DATA["MAGE/testspec"]
      d.ench[1].sub, d.ench[2].sub = 1378, 256
      local function weap()
        for _, r in ipairs(RP.Enchants(RP.SpecKey())) do
          if r.slot == "2h" then local s = {} for _, e in ipairs(r.list) do s[#s + 1] = e.spell end return table.concat(s, ",") end
        end
      end
      local old = LINKS[16]
      LINKS[16] = "item:920:0:"; local staff = weap()
      LINKS[16] = "item:921:0:"; local sword = weap()
      LINKS[16] = old
      d.ench[1].sub, d.ench[2].sub = nil, nil
      return staff, sword
    end""")()
    print('      weapon enchants staff', w[0], '| 2H sword', w[1])
    ok(w[0] == '1' and w[1] == '1,2', 'an enchant whose weapon mask leaves staves out is not offered for a staff')
    d = lua.eval(r"""function()
      local RP = ROOT.Writs.WP.RaidPrep
      local g = { k = "elixir", items = { 250337 } }
      local f = { k = "food", items = { 13933 } }
      local o = { k = "weapon", items = { 20750 } }
      RP.SetRaid("none")
      local a, b, c = RP.Qty("x1", g, 250337), RP.Qty("x2", f, 13933), RP.Qty("x3", o, 20750)
      RP.SetRaid("ony")
      local a2, b2 = RP.Qty("x1", g, 250337), RP.Qty("x2", f, 13933)
      local p = RP.Qty("x4", { k = "potion", items = { 13444 } }, 13444)
      RP.SetRaid("none")
      return a, b, c, a2, b2, p
    end""")()
    print('      durations', list(d))
    ok(list(d) == [4, 8, 1, 1, 2, 4], '30-min elixir x4, 15-min food x8, one oil per 2 h raid; Onyxia 30 min: 1 and 2; potions unchanged')
    w = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      local ok, err = pcall(RP.Toggle, true)
      if not ok then return "ERR " .. tostring(err) end
      local f = RP._Win()
      local ok2, err2 = pcall(RP.Fill)
      if not ok2 then return "FILLERR " .. tostring(err2) end
      return tostring(RP.Shown()) .. "|" .. tostring(f and rawget(f.count, "_t")) .. "|" .. tostring(f and rawget(f.countSub, "_t"))
    end''')()
    print('      window', w)
    ok(w.startswith('true|'), 'the window opens')
    ok(('manque' in w or 'missing' in w), 'header says what is missing and the cost')
    ok(('enchantements' in w or 'enchants' in w), 'header counts the enchants')
    u = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      local f = RP._Win()
      local out = {}
      local spec = RP.SpecKey()
      local m = {}
      for _, l in ipairs(RP.Lines(spec)) do m[#m + 1] = l.kind .. "=" .. RP.Moment(l) end
      out[#out + 1] = table.concat(m, ",")
      out[#out + 1] = tostring(RP.Tab()) .. ":" .. tostring(f.buyAll.count) .. ":" .. tostring(rawget(f.buyAll.label, "_t") or "") .. ":" .. #RP.BuyList(spec)
      RP.SetTab("ench"); RP.Fill()
      out[#out + 1] = tostring(RP.Tab()) .. ":" .. tostring(f.buyAll.count) .. ":" .. #RP.EnchantsBuyList(spec)
      RP.SetTab("cons"); RP.Fill()
      out[#out + 1] = tostring(RP.Tab())
      return table.concat(out, "|")
    end''')()
    print('      tabs', u)
    uu = u.split('|')
    ok('flask=pre' in uu[0] and 'potion=fight' in uu[0], 'flask before the pull, potions in combat')
    ok(uu[1].split(':')[1] == uu[1].split(':')[-1] and uu[1].split(':')[1] != '0', 'consumables tab: one button buys every missing line (%s)' % uu[1])
    ok(uu[2].startswith('ench:') and uu[2].split(':')[1] == uu[2].split(':')[2], 'enchants tab: the button buys the merged materials')
    ok(uu[3] == 'cons', 'back to the consumables tab')
    rr = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      RP.SetRaid("ony")
      local s = {}
      for _, l in ipairs(RP.Lines(RP.SpecKey())) do if l.kind == "prot" then s[#s + 1] = l.pick .. "x" .. l.qty end end
      local ids = table.concat(RP.ScanIDs(RP.SpecKey()), ",")
      RP.SetRaid("hyjal")
      local h = {}
      for _, l in ipairs(RP.Lines(RP.SpecKey())) do if l.kind == "flask" then h[#h + 1] = l.pick .. "x" .. l.qty end end
      RP.SetRaid("none")
      return table.concat(s, " "), ids, table.concat(h, " ")
    end''')()
    print('      ony', rr[0], '| hyjal', rr[2])
    ok('13457x2' in rr[0], 'Onyxia adds two Greater Fire Protection Potions')
    ok('13457' in rr[1], 'the scan asks the raid line too')
    ok('274273x0' in rr[2] and '13512x1' in rr[2], 'Hyjal adds the Natural flasks as an optional line')
    # the real data
    d = lua.eval(r'''function()
      local s, bad, classes = {}, {}, {}
      for k, v in pairs(REAL) do
        s[#s + 1] = k
        classes[k:match("^(%u+)/")] = true
        if type(v.cons) ~= "table" or #v.cons == 0 then bad[#bad + 1] = k .. " no consumables" end
        for _, g in ipairs(v.cons or {}) do if #g.items == 0 then bad[#bad + 1] = k .. " empty line" end end
        if type(v.ench) ~= "table" or #v.ench == 0 then bad[#bad + 1] = k .. " no enchants" end
      end
      local n = 0
      for _ in pairs(classes) do n = n + 1 end
      table.sort(s)
      return #s, n, table.concat(bad, "; "), table.concat(s, " ")
    end''')()
    print('      data', d[0], 'specs,', d[1], 'classes:', d[3])
    ok(d[0] >= 20 and d[1] == 9, 'data: every class, most specs')
    ok(d[2] == '', 'data: every spec has consumables and enchants ' + d[2])
    lst = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      RP.SetSpec(nil); RP.DATA = REAL
      local s = {}
      for _, x in ipairs(RP.SpecList("MAGE")) do s[#s + 1] = x[1] end
      return table.concat(s, " "), RP.SpecKey()
    end''')()
    print('      mage specs', lst[0], 'default', lst[1])
    ok('MAGE/frost' in lst[0] and lst[1] is not None and lst[1].startswith('MAGE/'), 'mage specs listed, one chosen by default')
    rend = lua.eval(r'''function()
      local RP = ROOT.Writs.WP.RaidPrep
      local bad, n = {}, 0
      for _, cls in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
        UnitClass = function() return cls, cls end
        for _, sp in ipairs(RP.SpecList(cls)) do
          RP.SetSpec(sp[1]); RP.SetRaid("ony")
          local ok, err = pcall(RP.Fill)
          n = n + 1
          if not ok then bad[#bad + 1] = sp[1] .. ": " .. tostring(err) end
        end
      end
      return n, table.concat(bad, "; ")
    end''')()
    print('      rendered', rend[0], 'specs')
    ok(rend[0] == 28 and rend[1] == '', 'every spec of every class draws: ' + rend[1])
