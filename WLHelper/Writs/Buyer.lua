-- Writs/Buyer.lua: a shopping list bought from one small window beside the auction house.
-- WP.Buyer.Start({ { id = itemID, qty = n }, ... }). For each item in turn the window looks up the
-- listings, asks the game for the exact price of the amount wanted, and shows one button
-- "Buy 4 x Major Mana Potion: 3g 36s". One click on it buys; the next item comes up by itself.
-- The game wants a click from the player for every purchase (ConfirmCommoditiesPurchase), as it
-- does for every addon: nothing is ever bought without that click.
-- A price far above the expected one (WP.Price: scan, Auctionator, TSM) is shown in red first.
-- Items that are not commodities (one auction each) open Blizzard's buy page instead.
-- On WoW Forever the game answers a price request only when it comes from a click (seen in game
-- 2026-12-11: asked by itself after the listings came in, no price ever arrived), so each item
-- takes two clicks on the same button: "See the price", then "Buy: 3g 36s". When the game gives
-- no price, the window says so and offers Blizzard's buy page for that item.
local ADDON, root = ...
local ns = root.Writs
local WP = ns.WP
local L = ns.L

local B = WP.Buyer or {}
WP.Buyer = B

ns.AddEnglish({
    ["Achats"] = "Purchases",
    ["Achat %d sur %d"] = "Purchase %d of %d",
    ["Recherche des ventes..."] = "Looking up the listings...",
    ["Demande du prix..."] = "Asking for the price...",
    ["Achat en cours..."] = "Buying...",
    ["Acheter : %s"] = "Buy: %s",
    ["Voir le prix"] = "See the price",
    ["Passer"] = "Skip",
    ["Page de l'HV"] = "AH page",
    ["Voir le prix (~%s)"] = "See the price (~%s)",
    ["Le jeu n'a pas donné de prix : reclique, ou achète-le avec « Page de l'HV »."] = "The game gave no price: click again, or buy it with \"AH page\".",
    ["Arrêter"] = "Stop",
    ["%s l'unité · prévu %s"] = "%s each · expected %s",
    ["%s l'unité"] = "%s each",
    ["Plus cher que prévu (×%.1f) : vérifie avant d'acheter."] = "Dearer than expected (×%.1f): check before buying.",
    ["Seulement %d en vente : j'achète ceux-là."] = "Only %d for sale: buying those.",
    ["Pas en vente en ce moment."] = "None for sale right now.",
    ["Pas assez d'or (%s)."] = "Not enough gold (%s).",
    ["Le prix a changé ou l'achat a échoué : nouvelle recherche."] = "The price moved or the purchase failed: looking again.",
    ["Achète-le dans la fenêtre de l'hôtel des ventes, puis clique « Suivant »."] = "Buy it in the auction house window, then click \"Next\".",
    ["Suivant"] = "Next",
    ["Achats terminés : %d acheté(s) pour %s."] = "Purchases done: %d bought for %s.",
    ["Achats arrêtés."] = "Purchases stopped.",
    ["Deux clics par objet : voir le prix, puis acheter. Le jeu l'exige pour chaque addon ; l'objet suivant s'affiche tout seul."] =
        "Two clicks per item: see the price, then buy. The game asks it of every addon; the next item comes up by itself.",
})

local api = C_AuctionHouse
local S, C = ns.S, ns.S and ns.S.C
local win
local list, pos = {}, 0
local state = "idle"     -- idle | search | quote | quoted | buying | page | none | short | poor | ask
local cur                -- { id, qty, want, unit, total, listed }
local spent, bought = 0, 0
local manualQuote = true   -- price asked on the player's click (see above)
local timer

local function safe(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    return unpack(r, 2)
end
local function Money(c) return S and S.Money and S.Money(c) or tostring(c) end
local function Name(id) return (WP.ItemName and WP.ItemName(id)) or ("#" .. tostring(id)) end

function B.Active() return state ~= "idle" end
function B.State() return state, cur, pos, #list end

local Paint, Next, Search

local function Watch(secs, want, onTimeout)
    timer = (timer or 0) + 1
    local my = timer
    if C_Timer and C_Timer.After then
        C_Timer.After(secs, function() if timer == my and state == want then onTimeout() end end)
    end
end

local function IsCommodity(id)
    if not (api and api.GetItemCommodityStatus) then return true end
    local s = safe(api.GetItemCommodityStatus, id)
    local E = Enum and Enum.ItemCommodityStatus
    if E and s == E.Item then return false end
    return true
end

-- the listings for cur.id came in: what the wanted amount costs, cheapest first
local function Listed()
    local n = safe(api.GetNumCommoditySearchResults, cur.id) or 0
    local left, total, have = cur.want, 0, 0
    for i = 1, n do
        local r = safe(api.GetCommoditySearchResultInfo, cur.id, i)
        if type(r) == "table" and (r.quantity or 0) > 0 then
            local take = math.min(left, r.quantity - (r.numOwnerItems or 0))
            if take > 0 then
                total = total + take * (r.unitPrice or 0)
                left, have = left - take, have + take
            end
            if left <= 0 then break end
        end
    end
    if have < cur.want and api.HasFullCommoditySearchResults and not safe(api.HasFullCommoditySearchResults, cur.id)
        and api.RequestMoreCommoditySearchResults and not cur.more then
        cur.more = true
        safe(api.RequestMoreCommoditySearchResults, cur.id)
        return
    end
    cur.listed = have
    if have == 0 then
        state = "none"; Paint()
        return
    end
    cur.qty = have
    cur.estimate = total
    if manualQuote then state = "ask"; Paint(); return end
    B.Quote()
end

function B.Quote()
    if not cur then return end
    state = "quote"
    Paint()
    Watch(8, "quote", function()
        cur.noPrice = (cur.noPrice or 0) + 1
        safe(api.CancelCommoditiesPurchase)
        state = "ask"; Paint()
    end)
    safe(api.StartCommoditiesPurchase, cur.id, cur.qty)
end

Search = function()
    if not cur then return end
    if not IsCommodity(cur.id) then
        state = "page"
        if WP.Scan and WP.Scan.OpenToBuy then WP.Scan.OpenToBuy(cur.id, cur.want) end
        Paint()
        return
    end
    state = "search"
    cur.more = nil
    Paint()
    local key = api.MakeItemKey and safe(api.MakeItemKey, cur.id)
    local E = Enum and Enum.AuctionHouseSortOrder
    local sorts = { { sortOrder = E and E.Price or 0, reverseSort = false } }
    Watch(10, "search", function() state = "none"; Paint() end)
    if key then safe(api.SendSearchQuery, key, sorts, true) end
end

Next = function()
    if state == "quoted" or state == "quote" then safe(api.CancelCommoditiesPurchase) end
    pos = pos + 1
    local e = list[pos]
    if not e then B.Stop(true); return end
    cur = { id = e.id, want = math.max(1, e.qty or 1), qty = math.max(1, e.qty or 1) }
    local p = WP.Price and WP.Price(cur.id)
    cur.expected = type(p) == "number" and p or nil
    Search()
end

function B.Start(items)
    if not (api and api.StartCommoditiesPurchase and api.ConfirmCommoditiesPurchase) then
        if WP.Scan and WP.Scan.BuyQueue then WP.Scan.BuyQueue(items) end
        return
    end
    if not (WP.AuctionHouseOpen and WP.AuctionHouseOpen()) then
        WP.Print(L("Ouvre l'hôtel des ventes d'abord."), true)
        return
    end
    if state ~= "idle" then B.Stop() end
    list, pos, spent, bought = {}, 0, 0, 0
    for _, e in ipairs(items or {}) do
        if e.id and (e.qty or 0) > 0 then list[#list + 1] = { id = e.id, qty = e.qty } end
    end
    if #list == 0 then return end
    B.Show()
    Next()
end

function B.Stop(done)
    if state == "quote" or state == "quoted" then safe(api.CancelCommoditiesPurchase) end
    local was = state
    state, cur, list, pos = "idle", nil, {}, 0
    timer = (timer or 0) + 1
    if was ~= "idle" then
        if done then WP.Print(string.format(L("Achats terminés : %d acheté(s) pour %s."), bought, Money(spent)))
        else WP.Print(L("Achats arrêtés.")) end
    end
    if win then win:Hide() end
    if WP.OnScanProgress then pcall(WP.OnScanProgress) end
end

-- the one button: buy what is quoted (the player's click), or ask for the price, or go on
function B.Click()
    if state == "quoted" and cur then
        if (GetMoney and GetMoney() or math.huge) < (cur.total or 0) then
            state = "poor"; Paint(); return
        end
        state = "buying"
        Paint()
        Watch(10, "buying", function() Search() end)
        safe(api.ConfirmCommoditiesPurchase, cur.id, cur.qty)
    elseif state == "ask" then
        B.Quote()
    elseif state == "page" or state == "none" or state == "poor" then
        Next()
    end
end
function B.Skip() if state ~= "idle" then Next() end end
-- Blizzard's own buy page for this item (when the game gives this window no price)
function B.Page()
    if not cur then return end
    if state == "quote" or state == "quoted" then safe(api.CancelCommoditiesPurchase) end
    state = "page"
    if WP.Scan and WP.Scan.OpenToBuy then WP.Scan.OpenToBuy(cur.id, cur.qty or cur.want) end
    Paint()
end

-- ---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
for _, e in ipairs({ "COMMODITY_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED", "COMMODITY_PRICE_UPDATED",
    "COMMODITY_PRICE_UNAVAILABLE", "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED",
    "AUCTION_HOUSE_CLOSED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "AUCTION_HOUSE_PURCHASE_COMPLETED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
function B._Event(e, a1, a2)
    if e == "AUCTION_HOUSE_CLOSED" then if state ~= "idle" then B.Stop() end return end
    if state == "idle" or not cur then return end
    if e == "ADDON_ACTION_BLOCKED" or e == "ADDON_ACTION_FORBIDDEN" then
        -- the quote needs a click on this client: ask for one from now on
        if a1 == ADDON and type(a2) == "string" and a2:find("StartCommoditiesPurchase") then
            manualQuote = true
            if state == "quote" then state = "ask"; Paint() end
        end
    elseif (e == "COMMODITY_SEARCH_RESULTS_UPDATED" or e == "COMMODITY_SEARCH_RESULTS_ADDED") and state == "search" then
        if a1 == nil or a1 == cur.id then Listed() end
    elseif e == "COMMODITY_PRICE_UPDATED" and (state == "quote" or state == "quoted" or state == "ask") then
        cur.unit, cur.total = a1, a2
        state = "quoted"
        Paint()
    elseif e == "COMMODITY_PRICE_UNAVAILABLE" and (state == "quote" or state == "quoted") then
        WP.Print(L("Le prix a changé ou l'achat a échoué : nouvelle recherche."))
        Search()
    elseif e == "COMMODITY_PURCHASE_SUCCEEDED" and state == "buying" then
        bought = bought + (cur.qty or 0)
        spent = spent + (cur.total or 0)
        if C_Timer and C_Timer.After then C_Timer.After(0.3, Next) else Next() end
    elseif e == "COMMODITY_PURCHASE_FAILED" and state == "buying" then
        WP.Print(L("Le prix a changé ou l'achat a échoué : nouvelle recherche."))
        Search()
    elseif e == "AUCTION_HOUSE_PURCHASE_COMPLETED" and state == "page" then
        Next()
    end
end
ev:SetScript("OnEvent", function(_, e, ...) B._Event(e, ...) end)

-- ---------------------------------------------------------------- window
local W, PAD = 320, 14
local function Build()
    if win or not S then return win end
    win = S.Window("WLHelperBuyer", W, 210, L("Achats"), nil, WLWritsDB, "buyerPos", { header = 44, minH = 160, noHome = true })
    if not (WLWritsDB and WLWritsDB.buyerPos) then
        win:ClearAllPoints()
        if AuctionHouseFrame then win:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 12, 0)
        else win:SetPoint("CENTER") end
    end
    win.step = S.Text(win, S.F.meta, C.muted); win.step:SetJustifyH("LEFT")
    win.icon = win:CreateTexture(nil, "ARTWORK"); win.icon:SetSize(32, 32)
    win.name = S.Text(win, S.F.label, C.fg, true); win.name:SetJustifyH("LEFT"); win.name:SetWordWrap(true)
    win.price = S.Text(win, S.F.meta, C.text); win.price:SetJustifyH("LEFT")
    win.note = S.Text(win, S.F.meta, C.muted); win.note:SetJustifyH("LEFT"); win.note:SetWordWrap(true)
    win.go = S.Button(win, L("Acheter"), W - 2 * PAD, 34, "primary", function() B.Click() end)
    win.skip = S.Button(win, L("Passer"), 100, 24, "secondary", function() B.Skip() end)
    win.stop = S.Button(win, L("Arrêter"), 100, 24, "ghost", function() B.Stop() end)
    win.page = S.Button(win, L("Page de l'HV"), 100, 24, "secondary", function() B.Page() end)
    local y = (win.headerH or 44) + 10
    win.step:SetPoint("TOPLEFT", PAD, -y); win.step:SetWidth(W - 2 * PAD)
    win.icon:SetPoint("TOPLEFT", PAD, -(y + 18))
    win.name:SetPoint("TOPLEFT", PAD + 40, -(y + 18)); win.name:SetWidth(W - 2 * PAD - 40)
    win.price:SetPoint("TOPLEFT", PAD + 40, -(y + 36)); win.price:SetWidth(W - 2 * PAD - 40)
    win.note:SetPoint("TOPLEFT", PAD, -(y + 58)); win.note:SetWidth(W - 2 * PAD)
    win.go:SetPoint("TOPLEFT", PAD, -(y + 92))
    win.skip:SetPoint("TOPLEFT", PAD, -(y + 134))
    win.stop:SetPoint("TOPRIGHT", -PAD, -(y + 134))
    win.page:SetPoint("LEFT", win.skip, "RIGHT", 8, 0)
    win:SetHeight(y + 134 + 24 + PAD)
    win:SetScript("OnHide", function() if state ~= "idle" then B.Stop() end end)
    return win
end
function B.Show() if Build() then win:Show(); Paint() end end
function B._Win() return win end

Paint = function()
    if not (win and win:IsShown()) then return end
    if not cur then return end
    win.step:SetText(string.format(L("Achat %d sur %d"), pos, #list))
    local icon = C_Item and C_Item.GetItemIconByID and safe(C_Item.GetItemIconByID, cur.id)
    win.icon:SetTexture(icon or 134400)
    win.name:SetText(string.format("%d × %s", cur.qty or cur.want, Name(cur.id)))
    local unit = cur.unit or (cur.estimate and cur.qty and cur.qty > 0 and cur.estimate / cur.qty) or nil
    if unit and cur.expected then win.price:SetText(string.format(L("%s l'unité · prévu %s"), Money(unit), Money(cur.expected)))
    elseif unit then win.price:SetText(string.format(L("%s l'unité"), Money(unit)))
    else win.price:SetText("") end
    local note, warn = L("Deux clics par objet : voir le prix, puis acheter. Le jeu l'exige pour chaque addon ; l'objet suivant s'affiche tout seul."), false
    if cur.listed and cur.listed < cur.want then note = string.format(L("Seulement %d en vente : j'achète ceux-là."), cur.listed) end
    if unit and cur.expected and cur.expected > 0 and unit > cur.expected * 1.5 then
        note, warn = string.format(L("Plus cher que prévu (×%.1f) : vérifie avant d'acheter."), unit / cur.expected), true
    end
    local label, enabled = L("Acheter"), false
    if state == "search" then label = L("Recherche des ventes...")
    elseif state == "quote" then label = L("Demande du prix...")
    elseif state == "buying" then label = L("Achat en cours...")
    elseif state == "quoted" then label, enabled = string.format(L("Acheter : %s"), Money(cur.total or 0)), true
    elseif state == "ask" then
        label, enabled = L("Voir le prix"), true
        if cur.estimate then label = string.format(L("Voir le prix (~%s)"), Money(cur.estimate)) end
        if (cur.noPrice or 0) > 0 then
            note, warn = L("Le jeu n'a pas donné de prix : reclique, ou achète-le avec « Page de l'HV »."), true
        end
    elseif state == "none" then label, enabled, note, warn = L("Passer"), true, L("Pas en vente en ce moment."), true
    elseif state == "poor" then label, enabled, note, warn = L("Passer"), true, string.format(L("Pas assez d'or (%s)."), Money(cur.total or 0)), true
    elseif state == "page" then label, enabled, note = L("Suivant"), true, L("Achète-le dans la fenêtre de l'hôtel des ventes, puis clique « Suivant ».")
    end
    win.note:SetText(note)
    local c = warn and (C.warn or C.gold) or C.muted
    if c then win.note:SetTextColor(c[1], c[2], c[3]) end
    win.go:SetText(label)
    win.go:SetEnabled(enabled)
    win.skip:SetShown(pos < #list or state ~= "quoted")
    win.page:SetShown(state ~= "page" and state ~= "buying")
end
