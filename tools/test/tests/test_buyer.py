"""WL Helper buy window (Writs/Buyer.lua): a list bought one item after the other; each item is
looked up, quoted, and bought only on the player's click; the next comes up after a success; an
item not for sale, too dear, or a quote the game refuses outside a click."""
LOCALES = ('frFR', 'enUS')


def run(Game, ok):
    g = Game()
    lua = g.lua
    lua.globals().ROOT = g.ns
    r = lua.eval(r'''function()
      local WP = ROOT.Writs.WP
      local B = WP.Buyer
      local log = {}
      LISTINGS = { [100] = { { unitPrice = 1000, quantity = 3 }, { unitPrice = 1200, quantity = 10 } }, [200] = {} , [300] = { { unitPrice = 9000, quantity = 5 } } }
      C_AuctionHouse = C_AuctionHouse or {}
      local A = C_AuctionHouse
      A.MakeItemKey = function(id) return { itemID = id } end
      A.SendSearchQuery = function(key) log[#log + 1] = "search " .. key.itemID end
      A.GetNumCommoditySearchResults = function(id) return #(LISTINGS[id] or {}) end
      A.GetCommoditySearchResultInfo = function(id, i) return LISTINGS[id][i] end
      A.HasFullCommoditySearchResults = function() return true end
      A.StartCommoditiesPurchase = function(id, q) log[#log + 1] = "start " .. id .. "x" .. q end
      A.ConfirmCommoditiesPurchase = function(id, q) log[#log + 1] = "confirm " .. id .. "x" .. q end
      A.CancelCommoditiesPurchase = function() log[#log + 1] = "cancel" end
      A.GetItemCommodityStatus = nil
      WP.AuctionHouseOpen = function() return true end
      WP.Price = function(id) if id == 300 then return 3000 end return 1100 end
      GetMoney = function() return 1000000 end
      LATER = {}
      C_Timer.After = function(d, f) if d < 1 then f() else LATER[#LATER + 1] = f end end
      local function Later() local l = LATER; LATER = {} for _, f in ipairs(l) do f() end end
      local out = {}
      B.Start({ { id = 100, qty = 5 }, { id = 200, qty = 2 }, { id = 300, qty = 1 } })
      local st, cur = B.State()
      out.s1 = st
      B._Event("COMMODITY_SEARCH_RESULTS_UPDATED", 100)
      st, cur = B.State(); out.s2 = st; out.est = cur.estimate
      out.ask = rawget(B._Win().go.label, "_t") or ""
      out.log0 = table.concat(log, ",")
      B.Click()   -- the player's click asks for the price
      st = B.State(); out.s2b = st
      B._Event("COMMODITY_PRICE_UPDATED", 1080, 5400)
      st, cur = B.State(); out.s3 = st
      out.btn = rawget(B._Win().go.label, "_t") or ""
      B.Click()
      st = B.State(); out.s4 = st
      B._Event("COMMODITY_PURCHASE_SUCCEEDED")
      st, cur, out.pos = B.State(); out.s5 = st; out.cur5 = cur.id
      B._Event("COMMODITY_SEARCH_RESULTS_UPDATED", 200)
      st = B.State(); out.s6 = st
      B.Click()   -- "skip" when none for sale
      B._Event("COMMODITY_SEARCH_RESULTS_UPDATED", 300)
      B.Click()
      Later()     -- the game never answers
      st = B.State(); out.s7 = st
      out.nonote = rawget(B._Win().note, "_t") or ""
      B.Click()
      B._Event("COMMODITY_PRICE_UPDATED", 9000, 9000)
      out.note = rawget(B._Win().note, "_t") or ""
      B.Click()
      B._Event("COMMODITY_PURCHASE_SUCCEEDED")
      out.s8 = B.State()
      out.log = table.concat(log, ",")
      return out
    end''')()
    o = dict(r.items())
    print('     ', o)
    ok(o['s1'] == 'search' and o['s2'] == 'ask' and 'start' not in o['log0'], 'first item: listings looked up; the price is not asked before a click')
    ok(o['s2b'] == 'quote' and '~' in o['ask'], 'the click asks the price; the button showed the estimate')
    ok(o['est'] == 5400, 'cost of 5 from the cheapest listings first (3 x 10s + 2 x 12s)')
    ok('confirm' not in o['log'].split(',start 100x5')[0], 'nothing bought before the price is quoted')
    ok(o['s3'] == 'quoted' and ('54' in o['btn']), 'quoted: the button shows the exact total')
    ok(o['s4'] == 'buying' and 'confirm 100x5' in o['log'], 'one click buys the quoted amount')
    ok(o['s5'] == 'search' and o['cur5'] == 200 and o['pos'] == 2, 'after the purchase the next item comes up by itself')
    ok(o['s6'] == 'none', 'an item with no listing is said not for sale')
    ok(o['s7'] == 'ask' and ('HV' in o['nonote'] or 'AH page' in o['nonote']), 'no price from the game: asked again, with the AH page offered')
    ok('×3' in o['note'] or 'x3' in o['note'] or '3.0' in o['note'] or '3,0' in o['note'], 'a price far above the expected one is flagged: ' + o['note'])
    ok(o['s8'] == 'idle' and o['log'].count('confirm') == 2, 'the list ends after the last item; exactly 2 purchases')
