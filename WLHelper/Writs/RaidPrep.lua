-- Writs/RaidPrep.lua: "Prépa raid" ("/wlh raid"). For your class and spec, the consumables and the
-- enchants Wowhead's WoW Forever guides recommend (Writs/RaidPrepData.lua, one entry per spec), with
-- what you already have (bags and bank), the price of each from the addon's own auction house scan
-- (WP.Price: the scan, then Auctionator, then TSM), the cheaper choices of each line, and one button
-- that buys every missing item in turn from WL Helper's buy window (WP.Buyer: one click per
-- purchase, as the game requires). Enchants are read on the gear you wear.
local ADDON, root = ...
local ns = root.Writs
local WP = ns.WP
local L = ns.L

local RP = WP.RaidPrep or {}
WP.RaidPrep = RP
RP.DATA = RP.DATA or {}

ns.AddEnglish({
    ["Avant le pull"] = "Before the pull",
    ["En combat"] = "In combat",
    ["Situationnel"] = "Situational",
    ["Situationnel (%d)"] = "Situational (%d)",
    ["Déjà dans tes sacs : %s"] = "Already in your bags: %s",
    ["Acheter ce qui manque (%d)"] = "Buy what's missing (%d)",
    ["Acheter les composants (%d)"] = "Buy the materials (%d)",
    ["Clic : afficher"] = "Click: show",
    ["Clic : masquer"] = "Click: hide",
    ["Ouvre la fenêtre « Achats » avec tout ce qui manque : pour chaque objet, « Voir le prix » puis « Acheter »."] =
        "Opens the Purchases window with everything missing: for each item, See the price, then Buy.",
    ["Les composants des enchantements manquants, dans la fenêtre « Achats »."] = "The materials of the missing enchants, in the Purchases window.",
    ["Prépa raid"] = "Raid prep",
    ["Prépa raid (%s)"] = "Raid prep (%s)",
    ["Consommables"] = "Consumables",
    ["Enchantements"] = "Enchants",
    ["Flacon"] = "Flask", ["Élixir"] = "Elixir", ["Nourriture"] = "Food", ["Arme"] = "Weapon",
    ["Parchemin"] = "Scroll", ["Potion"] = "Potion", ["Rune"] = "Rune", ["Protection"] = "Protection",
    ["Explosif"] = "Explosive", ["Autre"] = "Other",
    ["Scanner les prix"] = "Scan prices",
    ["Arrêter le scan"] = "Stop the scan",
    ["Tout acheter"] = "Buy all",
    ["Acheter"] = "Buy",
    ["Ouvre l'hôtel des ventes d'abord."] = "Open the auction house first.",
    ["Rien à acheter : tu as tout."] = "Nothing to buy: you have everything.",
    ["Il manque %d objets · %s à l'HV"] = "%d items missing · %s at the AH",
    ["Tout est prêt"] = "All set",
    ["%d/%d enchantements faits"] = "%d/%d enchants done",
    ["Fait"] = "Done",
    ["Manquant"] = "Missing",
    ["Autre enchantement"] = "Other enchant",
    ["Enchanté"] = "Enchanted",
    ["Rien d'équipé"] = "Nothing worn",
    ["pas en vente"] = "not for sale",
    ["prix inconnu"] = "price unknown",
    ["le moins cher"] = "the cheapest",
    ["conseillé"] = "recommended",
    ["optionnel"] = "optional",
    ["%d choix possibles"] = "%d options",
    ["Clic : choisir celui-ci"] = "Click: pick this one",
    ["Clic gauche : +1 · clic droit : -1"] = "Left-click: +1 · right-click: -1",
    ["Quantité pour un raid"] = "Amount for one raid",
    ["Dure %d min ; compté pour un raid de %d min."] = "Lasts %d min; counted for a %d-min raid.",
    ["Ta spé :"] = "Your spec:",
    ["Source : guides « Enchants & Consumables » de Wowhead (WoW Forever), %s. Prix : scan de l'HV de WL Helper, sinon Auctionator ou TSM."] =
        "Source: Wowhead's \"Enchants & Consumables\" guides (WoW Forever), %s. Prices: WL Helper's AH scan, else Auctionator or TSM.",
    ["Pas encore de guide pour cette spé."] = "No guide for this spec yet.",
    ["Tu en as %d (sacs et banque), il en faut %d."] = "You have %d (bags and bank), %d needed.",
    ["Prix : %s (%s)"] = "Price: %s (%s)",
    ["Demande à un enchanteur ; requis : %s"] = "Ask an enchanter; requires: %s",
    ["Requis : %s"] = "Requires: %s",
    ["Maj-clic : le lien dans la discussion"] = "Shift-click: link it in chat",
    ["Achat dans la fenêtre « Achats », objet par objet : « Voir le prix », puis « Acheter »."] =
        "Buying in the \"Purchases\" window, item by item: \"See the price\", then \"Buy\".",
    ["Farouche (tank)"] = "Feral (tank)",
    ["Raid :"] = "Raid:",
    ["Composants"] = "Materials",
    ["Composants :"] = "Materials:",
    ["composants ?"] = "materials ?",
    ["Composants : tu as tout"] = "Materials: you have them all",
    ["À acheter : %s"] = "To buy: %s",
    ["Composants inconnus : demande à l'enchanteur"] = "Materials unknown: ask the enchanter",
    ["Tu as déjà tous les composants."] = "You already have every material.",
    ["composants des manquants : ~%s"] = "materials for the missing ones: ~%s",
    ["Aucun raid précis"] = "No raid in particular",
})

local S, C = ns.S, ns.S and ns.S.C
local INSET, ICON, ROW_H, ALT_H, TOG_H = 16, 20, 30, 28, 26

-- the kinds of consumable, in the window's order, with their default amount for one raid
RP.KINDS = {
    { "flask", "Flacon", 1 }, { "elixir", "Élixir", 2 }, { "food", "Nourriture", 2 }, { "weapon", "Arme", 2 },
    { "scroll", "Parchemin", 2 }, { "potion", "Potion", 4 }, { "rune", "Rune", 4 }, { "prot", "Protection", 2 },
    { "explosive", "Explosif", 5 }, { "other", "Autre", 1 },
}
local KIND = {}
for i, k in ipairs(RP.KINDS) do KIND[k[1]] = { order = i, label = k[2], qty = k[3] } end

-- the inventory slots an enchant goes on (GetInventoryItemLink)
RP.SLOTS = {
    head = { 1, "Tête" }, neck = { 2, "Cou" }, shoulder = { 3, "Épaules" }, back = { 15, "Dos" }, chest = { 5, "Torse" },
    wrist = { 9, "Poignets" }, hands = { 10, "Mains" }, legs = { 7, "Jambes" }, feet = { 8, "Pieds" },
    ["2h"] = { 16, "Deux mains" }, mh = { 16, "Main droite" }, oh = { 17, "Main gauche" }, shield = { 17, "Bouclier" },
    ranged = { 18, "À distance" },
}
local SLOT_ORDER = { "2h", "mh", "oh", "shield", "ranged", "head", "neck", "shoulder", "back", "chest", "wrist", "hands", "legs", "feet" }

-- ---------------------------------------------------------------- helpers
local function Plain(v)
    if root.IsSecret and root.IsSecret(v) then return nil end
    return v
end
local function safe(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    return unpack(r, 2)
end
local function Class()
    local _, c = safe(UnitClass, "player")
    return Plain(c)
end
local function CharDB()
    WLWritsCharDB = WLWritsCharDB or {}
    WLWritsCharDB.raidPrep = WLWritsCharDB.raidPrep or {}
    local d = WLWritsCharDB.raidPrep
    d.qty = d.qty or {}; d.pick = d.pick or {}
    return d
end

-- English effect text (Wowhead's) said in French: the words that come back in the guides
local FX_FR = {
    { "Cheaper choice, not in the guide", "moins cher, hors guide" }, { "%(found recipe%)", "(formule trouvée en jeu)" },
    { "%(trainer%)", "(maître)" }, { "%(vendor%)", "(formule chez un marchand)" }, { "Not in the guide", "hors guide" }, { "casting speed", "vitesse d'incantation" }, { "Enchanting", "Enchantement" },
    { "Absorbs fire damage", "absorbe les dégâts de Feu" }, { "Deep Breath", "Souffle profond" },
    { "%+2%% hit, crit, haste or less dodge/parry there", "+2 %% toucher, critique, hâte ou moins d'esquive/parade là-bas" },
    { "Engineering", "Ingénierie" }, { "Undead", "Morts-vivants" }, { "Elementals", "Élémentaires" },
    { "if no priest in the raid", "s'il n'y a pas de prêtre dans le raid" }, { "Pick the cheapest", "Le moins cher" },
    { "Spell Power", "puissance des sorts" }, { "Spell Damage", "dégâts des sorts" }, { "Healing Power", "puissance des soins" },
    { "Healing", "soins" }, { "Critical Strike Chance", "chances de coup critique" }, { "Critical Strike", "coup critique" },
    { "Hit Chance", "chances de toucher" }, { "Attack Power", "puissance d'attaque" }, { "Strength", "Force" },
    { "Agility", "Agilité" }, { "Stamina", "Endurance" }, { "Intellect", "Intelligence" }, { "Spirit", "Esprit" },
    { "Armor", "armure" }, { "Defense", "défense" }, { "Movement Speed", "vitesse de déplacement" }, { "movespeed", "vitesse" },
    { "Mana", "mana" }, { "Health", "points de vie" }, { "HP", "PV" }, { "MP5", "mana toutes les 5 s" },
    { "Frost", "Givre" }, { "Fire", "Feu" }, { "Shadow", "Ombre" }, { "Arcane", "Arcanes" }, { "Nature", "Nature" },
    { "Holy", "Sacré" }, { "Haste", "hâte" }, { "Dodge", "esquive" }, { "Parry", "parade" }, { "Block", "blocage" },
    { "Resistance", "résistance" }, { "Threat", "menace" }, { "Weapon Damage", "dégâts de l'arme" }, { "Damage", "dégâts" },
    { " sec", " s" }, { " for ", " pendant " }, { " to ", " à " }, { " and ", " et " }, { " or ", " ou " },
}
function RP.Effect(text)
    if type(text) ~= "string" or text == "" then return "" end
    local fr = (root.lang == "fr") or (GetLocale and GetLocale() == "frFR" and root.lang ~= "en")
    if not fr then return text end
    for _, p in ipairs(FX_FR) do text = text:gsub(p[1], p[2]) end
    return text
end

local function ItemName(id)
    local n = WP.ItemName and WP.ItemName(id)
    if n then return n end
    local name = safe(GetItemInfo, id)
    if not name and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return Plain(name)
end
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local n = safe(C_Spell.GetSpellName, id)
        if n then return Plain(n) end
    end
    return Plain((safe(GetSpellInfo, id)))
end
-- bags and bank
function RP.Have(id)
    local f = (C_Item and C_Item.GetItemCount) or GetItemCount
    local n = safe(f, id, true)
    return tonumber(Plain(n)) or 0
end
-- price of one: copper, source label, quantity listed (own scan only); "absent" when the scan saw none
function RP.Price(id)
    if not WP.Price then return nil end
    local p, src, _, q = WP.Price(id)
    if src == "Absent" then return nil, "absent", 0 end
    return p, src, q
end

-- what one raid adds to every spec's list (RP.SetRaid): Onyxia's Deep Breath is fire; the Forever
-- "Natural" flasks give their extra (hit, crit, haste...) only in Mount Hyjal, Hyjal Summit and the
-- Barrow Deeps (their tooltips on Wowhead, read 2026-12-09)
RP.RAIDS = {
    { "none", "Aucun raid précis", nil, 120 },
    { "ony", "Onyxia", { { k = "prot", items = { 13457 }, qty = 2, fx = "Absorbs fire damage", note = "Onyxia: Deep Breath" } }, 30 },
    { "hyjal", "Hyjal / Barrow Deeps", { { k = "flask", items = { 274273, 274274, 274275, 274276 }, opt = true,
        fx = "+30 Stamina; +2% hit, crit, haste or less dodge/parry there", note = "Hyjal, Barrow Deeps" } }, 120 },
}
-- how long a buff lasts, in minutes, read on each item's Wowhead WoW Forever page (2026-12-09):
-- Forever's new elixirs and Mongoose last 30 min, Greater Arcane 1 h, Well Fed food 15 min, the flask
-- 2 h, Elixir of Frost Power 30 min, the Imbue Precision and Cat Familiar scrolls 1 h; Wizard Oil
-- lasts 30 min but one bottle holds 5 charges
RP.DUR = {
    [13512] = 120, [13454] = 60, [13452] = 30, [250337] = 30, [250338] = 30, [250348] = 30, [250351] = 30,
    [250341] = 30, [250335] = 30, [13933] = 15, [13935] = 15, [20750] = 150, [17708] = 30,
    [277502] = 60, [277493] = 60,
}
-- minutes of buff one raid needs (the raid's length: Onyxia ~30 min, a full raid ~2 h)
function RP.RaidMinutes() return RP.Raid()[4] or 120 end
function RP.Raid()
    local r = CharDB().raid
    for _, x in ipairs(RP.RAIDS) do if x[1] == r then return x end end
    return RP.RAIDS[1]
end
function RP.SetRaid(key) CharDB().raid = key end

-- ---------------------------------------------------------------- spec
-- data key of a spec: "MAGE/frost"; druids have a feral tank entry of their own
local function OurSpecKey()
    local W = WP.Weights
    local s = W and W.Spec and safe(W.Spec)
    return type(s) == "table" and s[1] or nil
end
function RP.SpecList(class)
    class = class or Class()
    local W = WP.Weights
    local list = {}
    for _, s in ipairs((W and W.SPECS and W.SPECS[class]) or {}) do
        local key = class .. "/" .. s[1]
        if RP.DATA[key] then list[#list + 1] = { key, W.SpecName and W.SpecName(s) or s[3] } end
        if class == "DRUID" and s[1] == "feral" and RP.DATA["DRUID/feraltank"] then
            list[#list + 1] = { "DRUID/feraltank", L("Farouche (tank)") }
        end
    end
    return list
end
function RP.SpecKey()
    local class = Class()
    if not class then return nil end
    local pick = CharDB().spec
    if pick and RP.DATA[pick] and pick:find("^" .. class .. "/") then return pick end
    local own = OurSpecKey()
    if own and RP.DATA[class .. "/" .. own] then return class .. "/" .. own end
    local list = RP.SpecList(class)
    return list[1] and list[1][1] or nil
end
function RP.SetSpec(key) CharDB().spec = key end

-- ---------------------------------------------------------------- consumables
local function GroupKey(spec, g, i) return spec .. "#" .. (g.k or "other") .. "#" .. i end
local TIMED = { flask = true, elixir = true, food = true, weapon = true, scroll = true }
function RP.Qty(gkey, g, pick)
    local q = CharDB().qty[gkey]
    if q then return q end
    if g.qty then return g.qty end
    if g.opt then return 0 end
    local dur = pick and RP.DUR[pick]
    if dur and TIMED[g.k] then return math.max(1, math.ceil(RP.RaidMinutes() / dur)) end
    return (KIND[g.k] or KIND.other).qty
end
function RP.SetQty(gkey, q) CharDB().qty[gkey] = math.max(0, math.min(99, q)) end

-- the item a line buys: the player's pick, else the guide's first, or the cheapest when the guide
-- says "pick the cheapest" (g.any)
local function Pick(gkey, g)
    local p = CharDB().pick[gkey]
    if p then for _, id in ipairs(g.items) do if id == p then return id, true end end end
    if g.any and #g.items > 1 then
        local best, bestP
        for _, id in ipairs(g.items) do
            local pr = RP.Price(id)
            if pr and (not bestP or pr < bestP) then best, bestP = id, pr end
        end
        if best then return best, false end
    end
    return g.items[1], false
end

-- Lines of the spec: { key, g, kind, pick, alts = { ids }, qty, have, need, price, src, listed, cost }
function RP.Lines(spec)
    local d = RP.DATA[spec or ""]
    local out = {}
    if not d then return out end
    local groups = {}
    for i, g in ipairs(d.cons or {}) do groups[#groups + 1] = { g, GroupKey(spec, g, i) } end
    local raid = RP.Raid()
    for i, g in ipairs(raid[3] or {}) do groups[#groups + 1] = { g, "raid#" .. raid[1] .. "#" .. i } end
    for i, pair in ipairs(groups) do
        local g, key = pair[1], pair[2]
        local id = Pick(key, g)
        local qty = RP.Qty(key, g, id)
        -- what you hold of any item of the line counts (one food for another)
        local have = 0
        for _, it in ipairs(g.items) do have = have + RP.Have(it) end
        local price, src, listed = RP.Price(id)
        local need = math.max(0, qty - have)
        out[#out + 1] = { key = key, g = g, kind = g.k or "other", pick = id, qty = qty, have = have, need = need,
            price = price, src = src, listed = listed, cost = price and price * need or nil, order = i }
    end
    table.sort(out, function(a, b)
        local ka, kb = (KIND[a.kind] or KIND.other).order, (KIND[b.kind] or KIND.other).order
        if ka ~= kb then return ka < kb end
        return a.order < b.order
    end)
    return out
end

function RP.Totals(lines)
    local missing, cost, unknown = 0, 0, 0
    for _, l in ipairs(lines) do
        if l.need > 0 then
            missing = missing + l.need
            if l.cost then cost = cost + l.cost else unknown = unknown + 1 end
        end
    end
    return missing, cost, unknown
end

-- every item of the spec's lines (for the scan)
function RP.ScanIDs(spec)
    local ids, seen = {}, {}
    for _, l in ipairs(RP.Lines(spec)) do
        for _, id in ipairs(l.g.items) do if not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
    end
    return ids
end

-- the buy queue: the missing lines that can be bought
function RP.BuyList(spec)
    local list = {}
    for _, l in ipairs(RP.Lines(spec)) do
        if l.need > 0 and l.src ~= "absent" then list[#list + 1] = { id = l.pick, qty = l.need } end
    end
    return list
end

-- ---------------------------------------------------------------- enchants
local function Equipped(slot)
    local link = Plain(safe(GetInventoryItemLink, "player", slot))
    if type(link) ~= "string" then return nil end
    local id, ench = link:match("item:(%d+):(%-?%d*)")
    return tonumber(id), tonumber(ench) or 0
end
local function IsTwoHand(itemID)
    local GetInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, loc = safe(GetInfo, itemID)
    return loc == "INVTYPE_2HWEAPON"
end
local function WeaponSubclass(itemID)
    local GetInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, _, _, classID, subID = safe(GetInfo, itemID)
    if classID == 2 and type(subID) == "number" then return subID end
end
-- does the enchant go on this kind of weapon? (sub: the weapon subclasses it takes, as a bit mask;
-- 2H enchants already skip one-handers; this drops e.g. a spear-only or sword-only enchant)
function RP.FitsWeapon(e, subID)
    if not (e.sub and subID) then return true end
    return math.floor(e.sub / 2 ^ subID) % 2 == 1
end
local function IsShield(itemID)
    local GetInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, loc = safe(GetInfo, itemID)
    return loc == "INVTYPE_SHIELD"
end

-- Rows: { slot, label, e (the entry), state = "done" | "other" | "missing" | "empty" }
function RP.Enchants(spec)
    local d = RP.DATA[spec or ""]
    local rows = {}
    if not d then return rows end
    local mh = Equipped(16)
    local twoHand = mh and IsTwoHand(mh)
    local oh = Equipped(17)
    local bySlot = {}
    for _, e in ipairs(d.ench or {}) do
        bySlot[e.slot] = bySlot[e.slot] or {}
        table.insert(bySlot[e.slot], e)
    end
    -- a two-hander takes one-hand enchants too (Crusader): the 2H picks first, then those
    if twoHand and bySlot.mh then
        local both = {}
        for _, e in ipairs(bySlot["2h"] or {}) do both[#both + 1] = e end
        for _, e in ipairs(bySlot.mh) do both[#both + 1] = e end
        bySlot["2h"], bySlot.mh = both, nil
    end
    -- keep only the enchants the worn weapon takes (its subclass in the enchant's weapon mask)
    local wsub = mh and WeaponSubclass(mh)
    for _, slot in ipairs({ "2h", "mh" }) do
        local list = bySlot[slot]
        if list and wsub then
            local fit = {}
            for _, e in ipairs(list) do if RP.FitsWeapon(e, wsub) then fit[#fit + 1] = e end end
            if #fit > 0 then bySlot[slot] = fit end
        end
    end
    for _, slot in ipairs(SLOT_ORDER) do
        local list = bySlot[slot]
        local skip = (slot == "2h" and mh and not twoHand)
            or ((slot == "oh" or slot == "shield") and (twoHand or (oh and ((slot == "oh") == IsShield(oh)) and bySlot[slot == "oh" and "shield" or "oh"])))
        if list and not skip then
            local s = RP.SLOTS[slot]
            local id, ench = Equipped(s[1])
            local state
            if not id then state = "empty"
            elseif ench == 0 then state = "missing"
            else
                state = "other"
                for _, e in ipairs(list) do
                    for _, want in ipairs(e.ids or {}) do if want == ench then state = "done" end end
                end
                -- no enchant number known for this one: an enchant is there, we cannot say which
                if state == "other" then
                    local known = false
                    for _, e in ipairs(list) do if e.ids and #e.ids > 0 then known = true end end
                    if not known then state = "enchanted" end
                end
            end
            rows[#rows + 1] = { slot = slot, label = L(s[2]), list = list, state = state }
        end
    end
    return rows
end

function RP.EnchantName(e)
    if e.item then local n = ItemName(e.item); if n then return n end end
    if e.spell then local n = SpellName(e.spell); if n then return n end end
    return e.name or "?"
end

-- ---------------------------------------------------------------- enchant materials
-- What an enchant takes, read on its Wowhead WoW Forever page (2026-12-09): { item, count, ... }.
-- Any other enchant: Naowh Professions' recipe data when that addon is installed (read live).
RP.REAGENTS = {
    [1219580] = { 20725, 3, 16204, 24, 12938, 1, 8831, 6 },              -- 2H Weapon - Spellblasting
    [1248805] = { 11083, 8, 11084, 6, 11082, 2, 249409, 2, 249410, 4 },  -- Weapon - Revelation
    [1219579] = { 14344, 6, 16204, 18, 7082, 1, 7080, 1 },               -- Off-Hand - Wisdom
    [1249057] = { 11175, 5, 11178, 2, 11176, 8, 249409, 2, 249430, 2 },  -- Necklace - Spell Power
    [20028] = { 16203, 3, 14343, 1 },                                    -- Chest - Major Intellect
    [1220624] = { 16203, 3, 16204, 9, 12808, 12, 8831, 2 },              -- Bracer - Greater Spellpower
    [25074] = { 20725, 3, 14344, 10, 7080, 4 },                          -- Gloves - Frost Power
    [1328948] = { 11178, 2, 11176, 8, 11175, 2, 12361, 1 },              -- Boots - Speed
    [13948] = { 11178, 1, 8153, 1 },                                     -- Gloves - Minor Haste
    [13917] = { 11175, 1 },                                              -- Chest - Superior Intellect
    [20008] = { 16202, 2 },                                              -- Bracer - Greater Intellect
}
local naowhTried = false
local function NaowhReagents(spell)
    local N = _G.NaowhForever
    local P = type(N) == "table" and N.Professions
    if type(P) ~= "table" then return nil end
    if not P.RecipeReagents and not naowhTried then
        naowhTried = true
        local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
        if load and not (InCombatLockdown and InCombatLockdown()) then pcall(load, "NaowhForever_ProfessionsData") end
    end
    local t = type(P.RecipeReagents) == "table" and P.RecipeReagents[spell]
    return type(t) == "table" and t or nil
end
function RP.Reagents(e)
    if not (e and e.spell) then return nil end
    return RP.REAGENTS[e.spell] or NaowhReagents(e.spell)
end
-- copper for the materials at the AH prices; true when some material has no price
function RP.EnchantCost(e)
    local r = RP.Reagents(e)
    if not r then return nil end
    local total, unknown = 0, false
    for i = 1, #r - 1, 2 do
        local p = RP.Price(r[i])
        if p then total = total + p * r[i + 1] else unknown = true end
    end
    return total, unknown
end
-- the materials still to buy (what you hold counts)
function RP.EnchantBuyList(e)
    local r = RP.Reagents(e)
    local list = {}
    for i = 1, #(r or {}) - 1, 2 do
        local need = r[i + 1] - RP.Have(r[i])
        local _, src = RP.Price(r[i])
        if need > 0 and src ~= "absent" then list[#list + 1] = { id = r[i], qty = need } end
    end
    return list
end
-- the enchant chosen for a slot (the guide's first unless the player picked another)
function RP.EnchantPick(spec, row)
    local key = (spec or "") .. "#" .. row.slot
    local p = CharDB().epick and CharDB().epick[key]
    for _, e in ipairs(row.list) do if p and (e.spell or e.item) == p then return e end end
    return row.list[1]
end
function RP.SetEnchantPick(spec, slot, e)
    local d = CharDB()
    d.epick = d.epick or {}
    d.epick[(spec or "") .. "#" .. slot] = e and (e.spell or e.item) or nil
end

-- buys a list from the WL Helper buy window (WP.Buyer: one click per purchase, the price checked
-- first), else opens Blizzard's buy pages in turn
function RP.Buy(list)
    if WP.Buyer and WP.Buyer.Start then WP.Buyer.Start(list)
    elseif WP.Scan then WP.Scan.BuyQueue(list) end
end

-- when a line is used: "pre" before the pull (flask, elixirs, food, oil, scrolls, protection),
-- "fight" during it (potions, runes, explosives), "situ" the optional or zero-amount lines
local FIGHT = { potion = true, rune = true, explosive = true }
function RP.Moment(line)
    if line.g.opt or line.qty == 0 or line.kind == "other" then return "situ" end
    return FIGHT[line.kind] and "fight" or "pre"
end
RP.MOMENTS = { { "pre", "Avant le pull" }, { "fight", "En combat" }, { "situ", "Situationnel" } }

-- the materials of every missing enchant (its chosen one), merged
function RP.EnchantsBuyList(spec)
    local sum, order = {}, {}
    for _, row in ipairs(RP.Enchants(spec)) do
        if row.state == "missing" then
            for _, it in ipairs(RP.EnchantBuyList(RP.EnchantPick(spec, row))) do
                if not sum[it.id] then order[#order + 1] = it.id; sum[it.id] = 0 end
                sum[it.id] = sum[it.id] + it.qty
            end
        end
    end
    local out = {}
    for _, id in ipairs(order) do out[#out + 1] = { id = id, qty = sum[id] } end
    return out
end

-- the window's tab: "cons" (consumables) or "ench" (enchants)
function RP.Tab() return CharDB().tab == "ench" and "ench" or "cons" end
function RP.SetTab(t) CharDB().tab = (t == "ench") and "ench" or nil end

-- ---------------------------------------------------------------- window
local win
local open = {}           -- [line key] = true: its other choices shown
local pools = {}
local function Take(kind, maker, parent)
    local p = pools[kind] or {}
    pools[kind] = p
    p.n = (p.n or 0) + 1
    local f = p[p.n]
    if not f then f = maker(parent); p[p.n] = f end
    f:Show()
    return f
end
local function Hex(c) return string.format("%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
local function Colored(text, c) return "|cff" .. Hex(c) .. text .. "|r" end

local function ItemTip(self, id, lines)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not (id and pcall(GameTooltip.SetItemByID, GameTooltip, id)) then GameTooltip:SetText(tostring(id or "")) end
    for _, l in ipairs(lines or {}) do GameTooltip:AddLine(l, C.hint[1], C.hint[2], C.hint[3], true) end
    GameTooltip:Show()
end

local function PriceText(id)
    local p, src = RP.Price(id)
    if src == "absent" then return Colored(L("pas en vente"), C.faint), nil end
    if not p then return Colored(L("prix inconnu"), C.faint), nil end
    return S.Money(p), src
end

local function MakeLine(parent)
    local r = CreateFrame("Button", nil, parent)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.bg = S.Solid(r, "BACKGROUND", C.cardFill); r.bg:SetAllPoints()
    r.hl = S.Solid(r, "BORDER", C.hoverFill); r.hl:SetAllPoints(); r.hl:Hide()
    r.kind = S.Text(r, S.F.meta, C.muted); r.kind:SetJustifyH("LEFT"); r.kind:SetWordWrap(false)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(ICON, ICON)
    r.name = S.Text(r, S.F.label, C.fg); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.fx = S.Text(r, S.F.meta, C.muted); r.fx:SetJustifyH("LEFT"); r.fx:SetWordWrap(false)
    r.count = CreateFrame("Button", nil, r)
    r.count:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.count.text = S.Text(r.count, S.F.label, C.fg); r.count.text:SetAllPoints(); r.count.text:SetJustifyH("CENTER")
    r.count:SetScript("OnClick", function(_, btn)
        if not r.line then return end
        RP.SetQty(r.line.key, r.line.qty + (btn == "RightButton" and -1 or 1))
        RP.Fill()
    end)
    r.count:SetScript("OnEnter", function(self)
        if not r.line then return end
        local t = { L("Quantité pour un raid"), string.format(L("Tu en as %d (sacs et banque), il en faut %d."), r.line.have, r.line.qty) }
        local dur = RP.DUR[r.line.pick]
        if dur and r.line.kind ~= "prot" then
            t[#t + 1] = string.format(L("Dure %d min ; compté pour un raid de %d min."), dur, RP.RaidMinutes())
        end
        t[#t + 1] = L("Clic gauche : +1 · clic droit : -1")
        S.Tip(self, t)
    end)
    r.count:SetScript("OnLeave", S.HideTip)
    r.price = S.Text(r, S.F.label, C.text); r.price:SetJustifyH("RIGHT"); r.price:SetWordWrap(false)
    r.more = CreateFrame("Button", nil, r)
    r.more.text = S.Text(r.more, S.F.meta, C.muted); r.more.text:SetPoint("RIGHT"); r.more.text:SetJustifyH("RIGHT")
    r.more:SetScript("OnClick", function() if r.line then open[r.line.key] = not open[r.line.key] or nil; RP.Fill() end end)
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        local lines = {}
        if self.line then
            local fx = RP.Effect(self.line.g.fx or "")
            if fx ~= "" then lines[#lines + 1] = fx end
        end
        local p, src = RP.Price(self.itemID)
        if p then lines[#lines + 1] = string.format(L("Prix : %s (%s)"), S.Money(p), src or "?") end
        if self.alt then lines[#lines + 1] = L("Clic : choisir celui-ci") end
        lines[#lines + 1] = L("Maj-clic : le lien dans la discussion")
        ItemTip(self, self.itemID, lines)
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide(); GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if self.itemID and IsModifiedClick and IsModifiedClick("CHATLINK") then
            local _, link = safe(GetItemInfo, self.itemID)
            if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
            return
        end
        if self.alt and self.line then CharDB().pick[self.line.key] = self.itemID; RP.Fill() end
    end)
    return r
end

local function PaintLine(r, W, line, id, alt)
    r.line, r.itemID, r.alt = line, id, alt
    r:SetSize(W, alt and ALT_H or ROW_H)
    r.bg:SetShown(not alt)
    local x = 8
    local k = KIND[line.kind] or KIND.other
    r.kind:SetShown(not alt); r.kind:SetText(L(k.label)); r.kind:ClearAllPoints(); r.kind:SetPoint("LEFT", 8, 0); r.kind:SetWidth(80)
    x = x + 84
    r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", x, 0)
    S.Painted(r.icon, S.ItemIcon(id)); r.icon:SetAlpha(alt and 0.8 or 1)
    x = x + ICON + 8
    -- right side: price, count, choices
    local right = 8
    local ptxt = PriceText(id)
    r.price:SetText(ptxt); r.price:SetWidth(96); r.price:ClearAllPoints(); r.price:SetPoint("RIGHT", -right, 0)
    right = right + 96 + 10
    if alt then r.count:Hide()
    else
        local c = line.need > 0 and C.warn or C.ok
        if line.qty == 0 then c = C.faint end
        r.count.text:SetText(Colored(string.format("%d/%d", math.min(line.have, line.qty), line.qty), c))
        r.count:SetSize(56, 22); r.count:ClearAllPoints(); r.count:SetPoint("RIGHT", -right, 0); r.count:Show()
    end
    right = right + 56 + 10
    if not alt and #line.g.items > 1 then
        r.more.text:SetText(string.format(L("%d choix possibles"), #line.g.items) .. (open[line.key] and " «" or " »"))
        local mw = math.ceil(root.TextWidth and root.TextWidth(r.more.text) or 52) + 4
        r.more:SetSize(mw, 20); r.more:ClearAllPoints(); r.more:SetPoint("RIGHT", -right, 0); r.more:Show()
        right = right + mw + 10
    else r.more:Hide() end
    local textW = math.max(60, W - x - right)
    local qc = S.QualityColor(id) or C.fg
    local name = ItemName(id) or ("#" .. id)
    if alt and id == line.pick then name = "✓ " .. name end
    local tags = {}
    if not alt then
        if line.g.note then tags[#tags + 1] = RP.Effect(line.g.note) end
        if line.g.any and #line.g.items > 1 then tags[#tags + 1] = L("le moins cher") end
        if line.g.opt then tags[#tags + 1] = L("optionnel") end
    elseif id == line.g.items[1] and not line.g.any then tags[#tags + 1] = L("conseillé") end
    if #tags > 0 then name = name .. "  " .. Colored(table.concat(tags, " · "), C.gold) end
    r.name:SetText(name); r.name:SetTextColor(qc[1], qc[2], qc[3])
    r.name:SetWidth(textW); r.name:ClearAllPoints(); r.name:SetPoint("LEFT", x, 0)
    r.fx:Hide()
end

local function MakeEnchant(parent)
    local r = CreateFrame("Button", nil, parent)
    r.bg = S.Solid(r, "BACKGROUND", C.cardFill); r.bg:SetAllPoints()
    r.hl = S.Solid(r, "BORDER", C.hoverFill); r.hl:SetAllPoints(); r.hl:Hide()
    r.slot = S.Text(r, S.F.meta, C.muted); r.slot:SetJustifyH("LEFT"); r.slot:SetWordWrap(false)
    r.name = S.Text(r, S.F.label, C.fg); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
    r.fx = S.Text(r, S.F.meta, C.muted); r.fx:SetJustifyH("LEFT"); r.fx:SetWordWrap(false)
    r.mats = S.Text(r, S.F.meta, C.text); r.mats:SetJustifyH("LEFT"); r.mats:SetWordWrap(false)
    r.state = S.Text(r, S.F.label, C.ok); r.state:SetJustifyH("RIGHT"); r.state:SetWordWrap(false)
    r.cost = S.Text(r, S.F.label, C.text); r.cost:SetJustifyH("RIGHT"); r.cost:SetWordWrap(false)
    r.more = CreateFrame("Button", nil, r)
    r.more.text = S.Text(r.more, S.F.meta, C.muted); r.more.text:SetPoint("RIGHT"); r.more.text:SetJustifyH("RIGHT")
    r.more:SetScript("OnClick", function() if r.okey then open[r.okey] = not open[r.okey] or nil; RP.Fill() end end)
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        local e = self.e
        if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local ok = false
        if e.item then ok = pcall(GameTooltip.SetItemByID, GameTooltip, e.item) end
        if not ok and e.spell and GameTooltip.SetSpellByID then ok = pcall(GameTooltip.SetSpellByID, GameTooltip, e.spell) end
        if not ok then GameTooltip:SetText(RP.EnchantName(e)) end
        if e.req then GameTooltip:AddLine(string.format(L("Demande à un enchanteur ; requis : %s"), RP.Effect(e.req)), C.hint[1], C.hint[2], C.hint[3], true) end
        local rg = RP.Reagents(e)
        if rg then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L("Composants :"), C.muted[1], C.muted[2], C.muted[3])
            for i = 1, #rg - 1, 2 do
                local p = RP.Price(rg[i])
                GameTooltip:AddDoubleLine(string.format("%d × %s  (%d)", rg[i + 1], ItemName(rg[i]) or ("#" .. rg[i]), RP.Have(rg[i])),
                    p and S.Money(p * rg[i + 1]) or "?", C.fg[1], C.fg[2], C.fg[3], C.text[1], C.text[2], C.text[3])
            end
        end
        if self.alt then GameTooltip:AddLine(L("Clic : choisir celui-ci"), C.hint[1], C.hint[2], C.hint[3]) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide(); GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if self.alt and self.row then RP.SetEnchantPick(RP.SpecKey(), self.row.slot, self.e); RP.Fill() end
    end)
    return r
end

local STATE = {
    done = { "Fait", "ok" }, enchanted = { "Enchanté", "ok" }, other = { "Autre enchantement", "gold" },
    missing = { "Manquant", "warn" }, empty = { "Rien d'équipé", "faint" },
}
local EROW_H, EALT_H = 58, 52
-- "To buy: 3 × Nexus Crystal, 24 × Illusion Dust" (what you hold taken off), or what is needed
function RP.MaterialsText(e)
    local r = RP.Reagents(e)
    if not r then return e.item and "" or nil end
    local buy, held = {}, true
    for i = 1, #r - 1, 2 do
        local need = r[i + 1] - RP.Have(r[i])
        if need > 0 then
            held = false
            buy[#buy + 1] = string.format("%d × %s", need, ItemName(r[i]) or ("#" .. r[i]))
        end
    end
    if held then return L("Composants : tu as tout") end
    return string.format(L("À acheter : %s"), table.concat(buy, ", "))
end
local function CostText(e)
    local c, unknown = RP.EnchantCost(e)
    if not c then return Colored(L("composants ?"), C.faint) end
    return "~" .. S.Money(c) .. (unknown and " +?" or "")
end
-- one enchant line: the slot's pick (alt: one of the guide's other choices, indented)
local function PaintEnchant(r, W, row, e, alt, spec)
    r.e, r.row, r.alt = e, row, alt
    r.okey = "ench#" .. row.slot
    r:SetSize(W, alt and EALT_H or EROW_H)
    r.bg:SetShown(not alt)
    r.slot:SetShown(not alt)
    r.slot:SetText(row.label); r.slot:ClearAllPoints(); r.slot:SetPoint("LEFT", 8, 0); r.slot:SetWidth(88)
    local right = 8
    r.cost:SetText(CostText(e)); r.cost:SetWidth(110); r.cost:ClearAllPoints(); r.cost:SetPoint("RIGHT", -right, 0)
    right = right + 110 + 10
    if alt then r.state:Hide()
    else
        local st = STATE[row.state] or STATE.missing
        r.state:SetText(L(st[1])); local c = C[st[2]] or C.fg; r.state:SetTextColor(c[1], c[2], c[3])
        r.state:SetWidth(120); r.state:ClearAllPoints(); r.state:SetPoint("RIGHT", -right, 0); r.state:Show()
    end
    right = right + 120 + 10
    if not alt and #row.list > 1 then
        r.more.text:SetText(string.format(L("%d choix possibles"), #row.list) .. (open[r.okey] and " «" or " »"))
        local mw = math.ceil(root.TextWidth and root.TextWidth(r.more.text) or 52) + 4
        r.more:SetSize(mw, 20); r.more:ClearAllPoints(); r.more:SetPoint("RIGHT", -right, 0); r.more:Show()
        right = right + mw + 10
    else r.more:Hide() end
    local x = 100
    local textW = math.max(60, W - x - right)
    local pick = RP.EnchantPick(spec, row)
    local name = RP.EnchantName(e)
    if alt and e == pick then name = "✓ " .. name end
    r.name:SetText(name); r.name:SetWidth(textW); r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", x, alt and -4 or -5)
    local fx = RP.Effect(e.fx or "")
    if e.note then fx = (fx ~= "" and (fx .. "  ·  ") or "") .. Colored(RP.Effect(e.note), C.gold) end
    if e.req then fx = (fx ~= "" and (fx .. "  ·  ") or "") .. string.format(L("Requis : %s"), RP.Effect(e.req)) end
    r.fx:SetText(fx); r.fx:SetWidth(textW); r.fx:ClearAllPoints(); r.fx:SetPoint("TOPLEFT", x, alt and -18 or -21)
    local mats = RP.MaterialsText(e)
    if not mats then mats = Colored(L("Composants inconnus : demande à l'enchanteur"), C.faint) end
    r.mats:SetText(mats); r.mats:SetWidth(textW); r.mats:ClearAllPoints(); r.mats:SetPoint("TOPLEFT", x, alt and -32 or -37)
end

local function Header(child, text, count, y, W)
    local hd = Take("heads", function(p) return S.SectionHeader(p, "", 0, nil, nil, true) end, child)
    hd:Set(text, count)
    hd:ClearAllPoints(); hd:SetPoint("TOPLEFT", 0, -y); hd:SetWidth(W)
    return y + 32 + 4
end

-- a thin row that folds or unfolds a part of the list ("Déjà dans tes sacs : ...", "Situationnel (3)")
local function MakeToggle(parent)
    local r = CreateFrame("Button", nil, parent)
    r.hl = S.Solid(r, "BACKGROUND", C.hoverFill); r.hl:SetAllPoints(); r.hl:Hide()
    r.text = S.Text(r, S.F.meta, C.muted); r.text:SetJustifyH("LEFT"); r.text:SetWordWrap(false)
    r.text:SetPoint("LEFT", 8, 0); r.text:SetPoint("RIGHT", -8, 0)
    r:SetScript("OnClick", function(self) if self.okey then open[self.okey] = not open[self.okey] or nil; RP.Fill() end end)
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        S.Tip(self, { open[self.okey] and L("Clic : masquer") or L("Clic : afficher") })
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide(); S.HideTip() end)
    return r
end
local function Toggle(child, okey, text, y, W)
    local r = Take("toggles", MakeToggle, child)
    r.okey = okey
    r.text:SetText(text .. (open[okey] and " «" or " »"))
    r:SetSize(W, TOG_H); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y)
    return y + TOG_H + 2
end
local function DrawLine(child, l, y, W)
    local r = Take("lines", MakeLine, child)
    PaintLine(r, W, l, l.pick, false)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y)
    y = y + ROW_H + 2
    if open[l.key] then
        for _, id in ipairs(l.g.items) do
            local ar = Take("lines", MakeLine, child)
            PaintLine(ar, W, l, id, true)
            ar:ClearAllPoints(); ar:SetPoint("TOPLEFT", 0, -y)
            y = y + ALT_H + 2
        end
    end
    return y
end

function RP.Fill()
    if not (win and win:IsShown()) then return end
    for _, p in pairs(pools) do for i = 1, #p do p[i]:Hide() end; p.n = 0 end
    local spec = RP.SpecKey()
    local d = spec and RP.DATA[spec]
    local W = math.floor((win:GetWidth() or 820) - 2 * INSET - 8)
    local child = win.list.child
    child:SetWidth(W)
    local y = 0
    local lines = d and RP.Lines(spec) or {}
    local missing, cost, unknown = RP.Totals(lines)
    if missing > 0 then
        win.count:SetText(string.format(L("Il manque %d objets · %s à l'HV"), missing, S.Money(cost) .. (unknown > 0 and " +?" or "")))
    else
        win.count:SetText(L("Tout est prêt"))
    end
    local ench = d and RP.Enchants(spec) or {}
    local done = 0
    for _, e in ipairs(ench) do if e.state == "done" or e.state == "enchanted" then done = done + 1 end end
    local ecost, eunk = 0, false
    for _, row in ipairs(ench) do
        if row.state == "missing" then
            local c, u = RP.EnchantCost(RP.EnchantPick(spec, row))
            if c then ecost = ecost + c else eunk = true end
            if u then eunk = true end
        end
    end
    local sub = #ench > 0 and string.format(L("%d/%d enchantements faits"), done, #ench) or ""
    if ecost > 0 then sub = sub .. "  ·  " .. string.format(L("composants des manquants : ~%s"), S.Money(ecost) .. (eunk and " +?" or "")) end
    win.countSub:SetText(sub)
    local tab = RP.Tab()
    win.missingCons, win.missingEnch = missing, #ench - done
    if d and tab == "cons" then
        -- by moment; what you already hold folds into one line per moment; "Situationnel" folded
        local groups = { pre = {}, fight = {}, situ = {} }
        for _, l in ipairs(lines) do local g = groups[RP.Moment(l)]; g[#g + 1] = l end
        for _, m in ipairs(RP.MOMENTS) do
            local list = groups[m[1]]
            if #list > 0 then
                if m[1] == "situ" then
                    y = y + 6
                    y = Toggle(child, "situ", string.format(L("Situationnel (%d)"), #list), y, W)
                    if open.situ then for _, l in ipairs(list) do y = DrawLine(child, l, y, W) end end
                else
                    y = Header(child, L(m[2]), #list, y, W)
                    local ready = {}
                    for _, l in ipairs(list) do
                        if l.need > 0 then y = DrawLine(child, l, y, W) else ready[#ready + 1] = l end
                    end
                    if #ready > 0 then
                        local names = {}
                        for _, l in ipairs(ready) do names[#names + 1] = L((KIND[l.kind] or KIND.other).label) end
                        local rk = "ready#" .. m[1]
                        y = Toggle(child, rk, Colored(string.format(L("Déjà dans tes sacs : %s"), table.concat(names, ", ")), C.ok), y, W)
                        if open[rk] then for _, l in ipairs(ready) do y = DrawLine(child, l, y, W) end end
                    end
                    y = y + 10
                end
            end
        end
    elseif d then
        for _, row in ipairs(ench) do
            local r = Take("ench", MakeEnchant, child)
            PaintEnchant(r, W, row, RP.EnchantPick(spec, row), false, spec)
            r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y)
            y = y + EROW_H + 2
            if open["ench#" .. row.slot] then
                for _, e in ipairs(row.list) do
                    local ar = Take("ench", MakeEnchant, child)
                    PaintEnchant(ar, W, row, e, true, spec)
                    ar:ClearAllPoints(); ar:SetPoint("TOPLEFT", 0, -y)
                    y = y + EALT_H + 2
                end
            end
        end
    end
    win.empty:SetShown(not d)
    local date = d and d.date or ""
    win.introText = string.format(L("Source : guides « Enchants & Consumables » de Wowhead (WoW Forever), %s. Prix : scan de l'HV de WL Helper, sinon Auctionator ou TSM."), date)
    win.listH = y
    -- buttons
    local ahOpen = WP.AuctionHouseOpen and WP.AuctionHouseOpen()
    local busy = WP.Scan and WP.Scan.Busy and WP.Scan.Busy()
    win.scan:SetText(busy and L("Arrêter le scan") or L("Scanner les prix"))
    win.scan:SetEnabled(ahOpen and true or false)
    local n = tab == "cons" and #RP.BuyList(spec) or (d and #RP.EnchantsBuyList(spec) or 0)
    win.buyAll:SetText(string.format(L(tab == "cons" and "Acheter ce qui manque (%d)" or "Acheter les composants (%d)"), n))
    win.buyAll.count = n
    win.buyAll:SetEnabled(ahOpen and n > 0 and true or false)
    win.Layout()
end

local function SpecOptions()
    local opts = {}
    for _, s in ipairs(RP.SpecList()) do opts[#opts + 1] = { s[1], s[2] } end
    return opts
end

local function Build()
    local w0 = (root.WinSize and root.WinSize("workspace")) or 900
    win = S.Window("WLHelperRaidPrep", w0, 640, L("Prépa raid"), nil, WLWritsDB, "raidPrepPos", { header = S.HEADER_H, minH = 360, size = "workspace" })
    win.OnResize = function() RP.Fill() end
    local top = win:ContentTop()
    win.count = S.Text(win, S.F.title, C.fg); win.count:SetJustifyH("LEFT")
    win.countSub = S.Text(win, S.F.label, C.muted); win.countSub:SetJustifyH("LEFT")
    win.specLabel = S.Text(win, S.F.label, C.muted); win.specLabel:SetText(L("Ta spé :"))
    win.spec = S.Dropdown(win, SpecOptions(), function() return RP.SpecKey() end, function(v) RP.SetSpec(v); RP.Fill() end, 200)
    win.raidLabel = S.Text(win, S.F.label, C.muted); win.raidLabel:SetText(L("Raid :"))
    local raids = {}
    for _, x in ipairs(RP.RAIDS) do raids[#raids + 1] = { x[1], L(x[2]) } end
    win.raid = S.Dropdown(win, raids, function() return RP.Raid()[1] end, function(v) RP.SetRaid(v); RP.Fill() end, 200)
    win.scan = S.Button(win, L("Scanner les prix"), 150, 28, "secondary", function()
        if not WP.Scan then return end
        if WP.Scan.Busy() then WP.Scan.Stop() else WP.Scan.Start(RP.ScanIDs(RP.SpecKey())) end
        RP.Fill()
    end)
    win.scan:SetDisabledReason(L("Ouvre l'hôtel des ventes d'abord."))
    win.buyAll = S.Button(win, L("Tout acheter"), 230, 28, "primary", function()
        local spec = RP.SpecKey()
        local list = RP.Tab() == "cons" and RP.BuyList(spec) or RP.EnchantsBuyList(spec)
        if #list == 0 then WP.Print(L("Rien à acheter : tu as tout.")); return end
        RP.Buy(list)
    end)
    if win.buyAll.HookScript then
        win.buyAll:HookScript("OnEnter", function(self)
            S.Tip(self, { RP.Tab() == "cons" and L("Ouvre la fenêtre « Achats » avec tout ce qui manque : pour chaque objet, « Voir le prix » puis « Acheter ».")
                or L("Les composants des enchantements manquants, dans la fenêtre « Achats ».") })
        end)
        win.buyAll:HookScript("OnLeave", S.HideTip)
    end
    win.tabs = S.Tabs(win, { { "cons", L("Consommables") }, { "ench", L("Enchantements") } },
        function() return RP.Tab() end,
        function(t) RP.SetTab(t); if win.list.ScrollTo then win.list:ScrollTo(0, true) end; RP.Fill() end,
        function(k) if k == "cons" then return win.missingCons or 0 end return win.missingEnch or 0 end)
    win.buyAll:SetDisabledReason(L("Ouvre l'hôtel des ventes d'abord."))
    win.intro = S.Text(win, S.F.meta, C.muted); win.intro:SetJustifyH("LEFT"); win.intro:SetJustifyV("TOP")
    win.list = S.ScrollArea(win)
    win.empty = S.EmptyState(win, "bag", L("Pas encore de guide pour cette spé."), "")
    function win.Layout()
        local W = math.floor((win:GetWidth() or 820) - 2 * INSET)
        local y = top + 14
        win.count:ClearAllPoints(); win.count:SetPoint("TOPLEFT", INSET, -y)
        win.buyAll:ClearAllPoints(); win.buyAll:SetPoint("TOPRIGHT", -INSET, -(y - 2))
        win.scan:ClearAllPoints(); win.scan:SetPoint("RIGHT", win.buyAll, "LEFT", -8, 0)
        y = y + S.F.title + 4
        win.countSub:ClearAllPoints(); win.countSub:SetPoint("TOPLEFT", INSET, -y)
        y = y + S.F.label + 12
        win.specLabel:ClearAllPoints(); win.specLabel:SetPoint("TOPLEFT", INSET, -(y + 6))
        win.spec:ClearAllPoints(); win.spec:SetPoint("TOPLEFT", INSET + (math.ceil(root.TextWidth and root.TextWidth(win.specLabel) or 60) + 8), -y)
        win.raidLabel:ClearAllPoints(); win.raidLabel:SetPoint("LEFT", win.spec, "RIGHT", 20, 0)
        win.raid:ClearAllPoints(); win.raid:SetPoint("LEFT", win.raidLabel, "RIGHT", 8, 0)
        y = y + 28 + 10
        win.tabs:ClearAllPoints(); win.tabs:SetPoint("TOPLEFT", 0, -y); win.tabs:SetPoint("TOPRIGHT", 0, -y)
        if win.tabs.Update then win.tabs:Update() end
        if win.tabs.Paint then win.tabs:Paint() end
        y = y + (S.TABS_H or 32) + 8
        win.intro:SetText(win.introText or "")
        win.intro:ClearAllPoints(); win.intro:SetPoint("TOPLEFT", INSET, -y)
        y = y + S.FitText(win.intro, 0, W, win) + 8
        win.list:ClearAllPoints()
        win.list:SetPoint("TOPLEFT", INSET, -y); win.list:SetPoint("BOTTOMRIGHT", -INSET + 8, 12)
        win.list:SetContentHeight(win.listH or 0)
        win.empty:ClearAllPoints(); win.empty:SetPoint("TOP", win.list, "TOP", 0, -24)
        if win.empty.Fit then win.empty:Fit() end
    end
    win:SetScript("OnShow", function() RP.Fill() end)
    win:Hide()
end

function RP.Toggle(show)
    if not win then Build() end
    if win:IsShown() and not show then win:Hide(); return end
    win:Show(); win:Raise()
    RP.Fill()
end
function RP.Shown() return win and win:IsShown() or false end
function RP._Win() return win end   -- test access

-- redraws: scan progress, purchases, bags, gear, the auction house opening or closing
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "GET_ITEM_INFO_RECEIVED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local queued = false
    local function Soon()
        if queued or not (win and win:IsShown()) then return end
        queued = true
        local function go() queued = false; RP.Fill() end
        if C_Timer and C_Timer.After then C_Timer.After(0.3, go) else go() end
    end
    ev:SetScript("OnEvent", Soon)
    RP._Soon = Soon
    local prev = WP.OnScanProgress
    WP.OnScanProgress = function(...)
        if prev then prev(...) end
        Soon()
    end
end
