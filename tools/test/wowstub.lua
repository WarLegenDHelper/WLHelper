-- tools/test/wowstub.lua: a fake WoW client for WL Helper's offline tests (tools/test/gate.py).
-- Frames, textures and font strings are one kind of object: they keep what is set on them (size,
-- points, text, shown, scripts) and answer the Get*/Is* questions from it; any method the stub does
-- not know does nothing. Globals the addon reads are defined below; an unknown global stays nil, as
-- for a player without that addon. STUB.errors collects geterrorhandler() calls.
STUB = { frames = {}, errors = {}, events = {}, timers = {}, now = 1000, locale = LOCALE or "frFR" }

local Frame = {}
local FrameMeta
local function NewObject(kind, name, parent)
  local f = setmetatable({ _kind = kind, _name = name, _parent = parent, _shown = true, _points = {},
    _scripts = {}, _hooks = {}, _w = 0, _h = 0, _text = nil, _alpha = 1, _events = {}, _children = {} }, FrameMeta)
  if parent and type(parent) == "table" and rawget(parent, "_children") then table.insert(parent._children, f) end
  if name and type(name) == "string" then _G[name] = f end
  STUB.frames[#STUB.frames + 1] = f
  return f
end
STUB.NewObject = NewObject

local function noop() end
local NUMERIC = { Width = true, Height = true, Left = true, Right = true, Top = true, Bottom = true,
  Scale = 1, EffectiveScale = 1, Alpha = 1, FrameLevel = true, NumPoints = true, Value = true,
  StringWidth = true, StringHeight = true, UnboundedStringWidth = true, NumLines = 1, VerticalScroll = true,
  HorizontalScroll = true, VerticalScrollRange = true, HorizontalScrollRange = true, ID = true, Rotation = true,
  CenterX = true, Duration = true, Progress = true, Elapsed = true, Spacing = true, NumRegions = true, NumChildren = true }

FrameMeta = { __index = function(self, k)
  local m = Frame[k]
  if m then return m end
  if type(k) ~= "string" or not k:match("^%u") then return nil end
  local stem = k:match("^Get(.+)$")
  if stem then
    if NUMERIC[stem] then local v = NUMERIC[stem]; v = (v == true) and 0 or v; return function() return v end end
    return noop
  end
  if k:match("^Is") or k:match("^Has") or k:match("^Can") then return function() return false end end
  if k:match("^Create") then return function(s, name) return NewObject(k:sub(7), name, s) end end
  return noop
end }

function Frame:GetName() return self._name end
function Frame:GetParent() return self._parent end
function Frame:SetParent(p) self._parent = p end
function Frame:GetObjectType() return self._kind or "Frame" end
function Frame:IsObjectType(t) return (self._kind or "Frame") == t or t == "Frame" end
function Frame:GetDebugName() return self._name or "anon" end
function Frame:SetSize(w, h) self._w, self._h = tonumber(w) or 0, tonumber(h) or 0 end
function Frame:SetWidth(w) self._w = tonumber(w) or 0 end
function Frame:SetHeight(h) self._h = tonumber(h) or 0 end
function Frame:GetWidth() return self._w end
function Frame:GetHeight() return self._h end
function Frame:GetSize() return self._w, self._h end
function Frame:GetRect() return 0, 0, self._w, self._h end
function Frame:SetPoint(...)
  local a = select(1, ...)
  if a == nil then error("SetPoint: no point", 2) end
  self._points[#self._points + 1] = { ... }
end
function Frame:GetPoint(i) local p = self._points[i or 1]; if p then return unpack(p) end end
function Frame:GetNumPoints() return #self._points end
function Frame:ClearAllPoints() self._points = {} end
function Frame:SetAllPoints() self._points = { { "TOPLEFT" }, { "BOTTOMRIGHT" } } end
function Frame:Show() if not self._shown then self._shown = true; local s = self._scripts.OnShow; if s then s(self) end; local h = self._hooks.OnShow; if h then for _, fn in ipairs(h) do fn(self) end end end end
function Frame:Hide() if self._shown then self._shown = false; local s = self._scripts.OnHide; if s then s(self) end; local h = self._hooks.OnHide; if h then for _, fn in ipairs(h) do fn(self) end end end end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:IsShown() return self._shown end
function Frame:IsVisible()
  local f = self
  while f do if rawget(f, "_shown") == false then return false end; f = rawget(f, "_parent") end
  return true
end
function Frame:SetText(t) self._text = t; self._t = t end
function Frame:GetText() return self._text end
function Frame:SetFormattedText(fmt, ...) self._text = string.format(fmt, ...); self._t = self._text end
function Frame:GetStringWidth() return #(tostring(self._text or "")) * 6 end
function Frame:GetUnboundedStringWidth() return #(tostring(self._text or "")) * 6 end
function Frame:GetStringHeight() return 12 end
function Frame:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
function Frame:SetAlpha(a) self._alpha = a end
function Frame:GetAlpha() return self._alpha end
function Frame:SetScript(k, fn) self._scripts[k] = fn end
function Frame:GetScript(k) return self._scripts[k] end
function Frame:HasScript() return true end
function Frame:HookScript(k, fn) self._hooks[k] = self._hooks[k] or {}; table.insert(self._hooks[k], fn) end
function Frame:RegisterEvent(e) self._events[e] = true; STUB.events[e] = STUB.events[e] or {}; STUB.events[e][self] = true end
function Frame:RegisterUnitEvent(e) self:RegisterEvent(e) end
function Frame:UnregisterEvent(e) self._events[e] = nil; if STUB.events[e] then STUB.events[e][self] = nil end end
function Frame:UnregisterAllEvents() for e in pairs(self._events) do self:UnregisterEvent(e) end end
function Frame:IsEventRegistered(e) return self._events[e] and true or false end
function Frame:GetChildren() return unpack(self._children) end
function Frame:GetRegions() return end
function Frame:GetNumChildren() return #self._children end
function Frame:SetID(i) self._id = i end
function Frame:GetID() return self._id or 0 end
function Frame:SetChecked(v) self._checked = v end
function Frame:GetChecked() return self._checked end
function Frame:SetValue(v) self._value = v end
function Frame:GetValue() return self._value or 0 end
function Frame:GetMinMaxValues() return 0, 100 end
function Frame:SetEnabled(v) self._enabled = v and true or false end
function Frame:Enable() self._enabled = true end
function Frame:Disable() self._enabled = false end
function Frame:IsEnabled() return self._enabled ~= false end
function Frame:SetScrollChild(c) self._scrollChild = c end
function Frame:GetScrollChild() return self._scrollChild end
function Frame:GetFontString() self._fs = self._fs or NewObject("FontString", nil, self); return self._fs end
function Frame:GetTexture() return self._tex end
function Frame:SetTexture(t) self._tex = t end
function Frame:GetTextColor() return 1, 1, 1, 1 end
function Frame:GetVertexColor() return 1, 1, 1, 1 end
function Frame:GetCenter() return 400, 300 end
function Frame:GetLeft() return 0 end
function Frame:GetRight() return self._w end
function Frame:GetTop() return 600 end
function Frame:GetBottom() return 600 - self._h end
function Frame:GetEffectiveScale() return 1 end
function Frame:GetScale() return 1 end
function Frame:GetFrameLevel() return 1 end
function Frame:GetFrameStrata() return "MEDIUM" end
function Frame:IsMouseOver() return false end
function Frame:IsProtected() return false end
function Frame:IsForbidden() return false end
function Frame:GetAttribute(k) return self._attr and self._attr[k] end
function Frame:SetAttribute(k, v) self._attr = self._attr or {}; self._attr[k] = v end
function Frame:Click(btn) local s = self._scripts.OnClick; if s then s(self, btn or "LeftButton", false) end end
function Frame:GetLineHeight() return 12 end
function Frame:GetNumLines() return 1 end
function Frame:IsTruncated() return false end
function Frame:CreateAnimationGroup() local g = NewObject("AnimationGroup", nil, self); return g end
function Frame:GetCursorPosition() return 0 end
function Frame:GetNumLetters() return #(tostring(self._text or "")) end
function Frame:HasFocus() return false end
function Frame:GetHitRectInsets() return 0, 0, 0, 0 end
function Frame:GetClampRectInsets() return 0, 0, 0, 0 end
function Frame:GetMaxLetters() return 0 end
function Frame:GetTextInsets() return 0, 0, 0, 0 end
function Frame:GetTexCoord() return 0, 1, 0, 1 end
function Frame:GetAtlas() return nil end
function Frame:GetDrawLayer() return "ARTWORK", 0 end
function Frame:GetJustifyH() return "LEFT" end
function Frame:GetJustifyV() return "MIDDLE" end
function Frame:GetBackdrop() return nil end
function Frame:GetHyperlinksEnabled() return false end
function Frame:GetMovieSize() return 0, 0 end

function CreateFrame(kind, name, parent, template)
  local f = NewObject(kind or "Frame", name, parent)
  f._template = template
  if template and type(template) == "string" then
    if template:find("LargeSideTabButtonTemplate") then f.Icon = NewObject("Texture", nil, f) end
    if template:find("UIPanelScrollFrameTemplate") or template:find("ScrollFrameTemplate") then f.ScrollBar = NewObject("Slider", nil, f) end
  end
  return f
end

-- UIParent and the Blizzard frames the addon touches
for _, n in ipairs({ "UIParent", "WorldFrame", "Minimap", "MinimapCluster", "GameTooltip", "ItemRefTooltip", "WorldMapFrame",
  "DEFAULT_CHAT_FRAME", "ChatFrame1", "QuestFrame", "GossipFrame", "MerchantFrame", "CharacterFrame", "PlayerFrame",
  "TargetFrame", "ObjectiveTrackerFrame", "QuestLogFrame", "SpellBookFrame", "ContainerFrame1", "TaxiFrame", "FlightMapFrame",
  "LFGParentFrame", "PVEFrame", "AuctionHouseFrame", "TradeSkillFrame", "ClassTrainerFrame", "BankFrame", "MailFrame",
  "UIErrorsFrame", "ShoppingTooltip1", "ShoppingTooltip2", "GameMenuFrame", "StaticPopup1", "QuestNPCModelTextFrame",
  "PaperDollFrame", "CommunitiesFrame", "MinimapZoneText", "SettingsPanel", "InterfaceOptionsFrame", "PlayerTalentFrame",
  "ChatFrame1EditBox", "WorldMapFrameCloseButton", "GameTooltipTextLeft1", "QuestMapFrame", "ContainerFrameCombinedBags" }) do
  _G[n] = NewObject("Frame", nil, nil)
  _G[n]._name = n
end
UIParent._w, UIParent._h = 1920, 1080
WorldMapFrame.ScrollContainer = NewObject("Frame", nil, WorldMapFrame)
WorldMapFrame.ScrollContainer.Child = NewObject("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.BorderFrame = NewObject("Frame", nil, WorldMapFrame)
WorldMapFrame.GetMapID = function() return 1454 end
LFGParentFrame.WhoListingTab = NewObject("Frame", nil, LFGParentFrame)
WorldMapFrame._shown, LFGParentFrame._shown, AuctionHouseFrame._shown, GameTooltip._shown = false, false, false, false
DEFAULT_CHAT_FRAME.AddMessage = function(self, t) STUB.chat = STUB.chat or {}; table.insert(STUB.chat, tostring(t)) end
ChatFrame1.AddMessage = DEFAULT_CHAT_FRAME.AddMessage
GameTooltip.SetOwner = noop
GameTooltip.NumLines = function() return 0 end
UISpecialFrames = {}
NUM_BAG_SLOTS, NUM_BANKBAGSLOTS, BACKPACK_CONTAINER, BANK_CONTAINER = 4, 7, 0, -1
STANDARD_TEXT_FONT, UNIT_NAME_FONT, DAMAGE_TEXT_FONT = "Fonts\\FRIZQT__.TTF", "Fonts\\FRIZQT__.TTF", "Fonts\\FRIZQT__.TTF"
for _, n in ipairs({ "GameFontNormal", "GameFontHighlight", "GameFontNormalSmall", "GameFontHighlightSmall", "GameFontNormalLarge",
  "GameFontHighlightLarge", "GameFontDisable", "GameFontDisableSmall", "ChatFontNormal", "SystemFont_Shadow_Med1", "NumberFontNormal",
  "GameFontNormalHuge", "GameFontWhite", "GameFontRed", "GameFontGreen", "GameTooltipText", "GameTooltipHeaderText", "QuestFont" }) do
  _G[n] = NewObject("Font", n, nil)
end
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, colorStr = "ffffffff", GenerateHexColor = function() return "ffffffff" end } end })
ITEM_QUALITY_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, hex = "|cffffffff" } end })
CLASS_ICON_TCOORDS = setmetatable({}, { __index = function() return { 0, 1, 0, 1 } end })
ERR_INV_FULL, ERR_QUEST_ALREADY_DONE = "Inventory is full.", "You have completed that quest."
LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
WOW_PROJECT_ID, WOW_PROJECT_MAINLINE = 1, 1
Enum = setmetatable({ ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
  ItemClass = { Weapon = 2, Armor = 4, Consumable = 0, Reagent = 5, Tradegoods = 7, Recipe = 9, Questitem = 12, Miscellaneous = 15 } },
  { __index = function(t, k) local v = setmetatable({}, { __index = function() return 0 end }); rawset(t, k, v); return v end })

-- time and timers: C_Timer.After runs nothing on its own; STUB.RunTimers() runs what is due
function GetTime() return STUB.now end
function time(t) if t then return os.time(t) end return 1797000000 + math.floor(STUB.now) end
date = os.date
function debugprofilestop() return STUB.now * 1000 end
function GetServerTime() return time() end
local function addTimer(d, fn) STUB.timers[#STUB.timers + 1] = { at = STUB.now + (tonumber(d) or 0), fn = fn } end
C_Timer = {
  After = function(d, fn) addTimer(d, fn) end,
  NewTimer = function(d, fn) local t = { cancelled = false }; addTimer(d, function() if not t.cancelled then fn(t) end end); t.Cancel = function(s) s.cancelled = true end; t.IsCancelled = function(s) return s.cancelled end; return t end,
  NewTicker = function(d, fn, n) local t = { cancelled = false }; t.Cancel = function(s) s.cancelled = true end; t.IsCancelled = function(s) return s.cancelled end
    local left = n
    local function tick() if t.cancelled then return end; fn(t); if left then left = left - 1; if left <= 0 then return end end; addTimer(d, tick) end
    addTimer(d, tick); return t end,
}
function STUB.RunTimers(seconds, maxRuns)
  STUB.now = STUB.now + (seconds or 0)
  local runs = 0
  while runs < (maxRuns or 2000) do
    local due
    for i, t in ipairs(STUB.timers) do if t.at <= STUB.now then due = i; break end end
    if not due then break end
    local t = table.remove(STUB.timers, due)
    runs = runs + 1
    local ok, err = pcall(t.fn)
    if not ok then STUB.errors[#STUB.errors + 1] = "timer: " .. tostring(err) end
  end
  return runs
end

-- events
function STUB.Fire(e, ...)
  local list = {}
  for f in pairs(STUB.events[e] or {}) do list[#list + 1] = f end
  for _, f in ipairs(list) do
    local s = f._scripts.OnEvent
    if s then
      local ok, err = pcall(s, f, e, ...)
      if not ok then STUB.errors[#STUB.errors + 1] = e .. ": " .. tostring(err) end
    end
  end
  return #list
end

-- errors, secure calls, hooks
function geterrorhandler() return function(err) STUB.errors[#STUB.errors + 1] = tostring(err) end end
function seterrorhandler() end
function securecall(f, ...) if type(f) == "string" then f = _G[f] end; if f then return f(...) end end
function securecallfunction(f, ...) return f(...) end
function hooksecurefunc(a, b, c)
  local t, name, hook = _G, a, b
  if type(a) == "table" then t, name, hook = a, b, c end
  local orig = t[name]
  if type(orig) ~= "function" then return end
  t[name] = function(...) local r = { orig(...) }; hook(...); return unpack(r) end
end
function issecretvalue() return false end
function issecure() return true end
function InCombatLockdown() return STUB.combat or false end
function CombatLogGetCurrentEventInfo() return end

-- strings and tables (WoW globals)
strsplit = function(sep, s, n)
  local out, i = {}, 1
  s = tostring(s or "")
  while true do
    if n and #out == n - 1 then out[#out + 1] = s:sub(i); break end
    local a, b = s:find(sep, i, true)
    if not a then out[#out + 1] = s:sub(i); break end
    out[#out + 1] = s:sub(i, a - 1); i = b + 1
  end
  return unpack(out)
end
strtrim = function(s, chars) s = tostring(s or ""); return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
strjoin = function(sep, ...) return table.concat({ ... }, sep) end
strlower, strupper, strlen, strsub, strfind, strmatch, gsub, format, strrep, strbyte, strchar =
  string.lower, string.upper, string.len, string.sub, string.find, string.match, string.gsub, string.format, string.rep, string.byte, string.char
tinsert, tremove, wipe, sort, tContains, tconcat = table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end, table.sort, nil, table.concat
function tContains(t, v) for _, x in pairs(t or {}) do if x == v then return true end end return false end
function tInvert(t) local o = {}; for k, v in pairs(t) do o[v] = k end; return o end
function CopyTable(t) local o = {}; for k, v in pairs(t) do o[k] = type(v) == "table" and CopyTable(v) or v end; return o end
function Mixin(o, ...) for _, m in ipairs({ ... }) do for k, v in pairs(m) do o[k] = v end end return o end
function CreateFromMixins(...) return Mixin({}, ...) end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGB = function(s) return s.r, s.g, s.b end, GetRGBA = function(s) return s.r, s.g, s.b, s.a end,
  WrapTextInColorCode = function(s, t) return t end, GenerateHexColor = function() return "ffffffff" end } end
floor, ceil, abs, max, min, sqrt, mod = math.floor, math.ceil, math.abs, math.max, math.min, math.sqrt, math.fmod
fastrandom = math.random
bit = bit or { band = function(a, b) local r, p = 0, 1; a, b = math.floor(a), math.floor(b); while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + p end; a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2 end; return r end,
  bor = function(a, b) local r, p = 0, 1; a, b = math.floor(a), math.floor(b); while a > 0 or b > 0 do if a % 2 == 1 or b % 2 == 1 then r = r + p end; a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2 end; return r end,
  lshift = function(a, n) return math.floor(a) * 2 ^ n end, rshift = function(a, n) return math.floor(math.floor(a) / 2 ^ n) end,
  bxor = function(a, b) local r, p = 0, 1; a, b = math.floor(a), math.floor(b); while a > 0 or b > 0 do if (a % 2) ~= (b % 2) then r = r + p end; a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2 end; return r end,
  bnot = function(a) return -1 - a end }
function GetLocale() return STUB.locale end
function GetCVar() return nil end
function GetCVarBool() return false end
function SetCVar() end
function GetBuildInfo() return "1.15.8", "60000", "Dec 1 2026", 11508 end
function GetAddOnMetadata(_, k) if k == "Version" then return STUB.version or "1.0.0-beta.0" end return nil end
C_AddOns = { GetAddOnMetadata = GetAddOnMetadata, IsAddOnLoaded = function() return false end, LoadAddOn = function() return false, "MISSING" end,
  GetNumAddOns = function() return 0 end, GetAddOnInfo = function() return end, DisableAddOn = function() end, GetAddOnEnableState = function() return 0 end,
  EnableAddOn = function() end, IsAddOnLoadOnDemand = function() return false end }
IsAddOnLoaded, LoadAddOn, GetNumAddOns, GetAddOnInfo = C_AddOns.IsAddOnLoaded, C_AddOns.LoadAddOn, C_AddOns.GetNumAddOns, C_AddOns.GetAddOnInfo
function UpdateAddOnMemoryUsage() end
function GetAddOnMemoryUsage() return 1000 end
function GetFramerate() return 60 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function GetCursorPosition() return 0, 0 end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
function IsModifiedClick() return false end
function IsMouseButtonDown() return false end
function GetMouseFocus() return nil end
function GetBindingKey() return nil end
function GetBindingAction() return "" end
function SetBinding() return true end
function SaveBindings() end
function GetCurrentBindingSet() return 1 end
function PlaySound() end
function PlaySoundFile() end
function StopSound() end
function RegisterAddonMessagePrefix() return true end
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function(...) STUB.sent = STUB.sent or {}; table.insert(STUB.sent, { ... }); return true end,
  IsAddonMessagePrefixRegistered = function() return true end, GetChannelName = function() return 0 end, SendAddonMessageLogged = function() return true end }
SendAddonMessage = C_ChatInfo.SendAddonMessage
function SendChatMessage() end
function GetChannelName() return 0 end
function JoinTemporaryChannel() end
function ChatFrame_AddMessageEventFilter() end
function ChatFrame_RemoveMessageEventFilter() end
function ChatEdit_InsertLink() return false end
function ChatFrame_OpenChat() end
SlashCmdList = {}
hash_SlashCmdList = {}
function StaticPopup_Show() end
function StaticPopup_Hide() end
StaticPopupDialogs = {}
function ShowUIPanel(f) if f then f:Show() end end
function HideUIPanel(f) if f then f:Hide() end end
function ToggleFrame(f) if f then f:SetShown(not f:IsShown()) end end
function CloseDropDownMenus() end
function UIDropDownMenu_Initialize() end
function EasyMenu() end
function SetPortraitTexture() end
function SetPortraitToTexture() end
function SetItemRef() end
function GameTooltip_Hide() end
function FCF_GetCurrentChatFrame() return DEFAULT_CHAT_FRAME end
function GetMinimapShape() return "ROUND" end
function ToggleWorldMap() end
function OpenWorldMap() end
function Screenshot() end
function ReloadUI() end
function Logout() end
function DoEmote() end
function RequestRaidInfo() end
function GetNumSavedInstances() return 0 end
function GetSavedInstanceInfo() return end
function GetQuestResetTime() return 3600 end
function GetGameTime() return 12, 0 end
function GetSessionTime() return 600 end
function GetMoney() return STUB.money or 3690000 end
function GetCoinTextureString(c) return tostring(c) end
function GetMoneyString(c) return tostring(c) end
function BreakUpLargeNumbers(n) return tostring(n) end
function FormatLargeNumber(n) return tostring(n) end
function AbbreviateNumbers(n) return tostring(n) end
function SecondsToTime(s) return tostring(s) end

-- the player
STUB.player = { name = "Alandir", realm = "Sheeplover", class = "MAGE", classID = 8, level = 60, race = "Troll", faction = "Horde", guild = "WaR LegenD" }
function UnitName(u) if u == "player" then return STUB.player.name, nil end return nil end
function UnitFullName(u) if u == "player" then return STUB.player.name, STUB.player.realm end end
function GetRealmName() return STUB.player.realm end
function GetNormalizedRealmName() return STUB.player.realm end
function UnitGUID(u) if u == "player" then return "Player-1-0000ABCD" end end
function UnitClass(u) local p = STUB.player; return (p.class == "MAGE" and "Mage" or p.class), p.class, p.classID end
function UnitClassBase(u) return STUB.player.class, STUB.player.classID end
function UnitRace() return STUB.player.race, STUB.player.race, 8 end
function UnitLevel(u) if u == "player" then return STUB.player.level end return 0 end
function UnitEffectiveLevel(u) return UnitLevel(u) end
function UnitFactionGroup(u) return STUB.player.faction, STUB.player.faction end
function UnitSex() return 2 end
function UnitExists(u) return u == "player" end
function UnitIsUnit(a, b) return a == b end
function UnitIsPlayer(u) return u == "player" end
function UnitIsDead() return false end
function UnitIsDeadOrGhost() return false end
function UnitIsGhost() return false end
function UnitIsAFK() return false end
function UnitIsConnected() return true end
function UnitAffectingCombat() return false end
function UnitInParty() return false end
function UnitInRaid() return nil end
function UnitIsGroupLeader() return false end
function UnitHealth() return 100 end
function UnitHealthMax() return 100 end
function UnitPower() return 100 end
function UnitPowerMax() return 100 end
function UnitXP() return 0 end
function UnitXPMax() return 1 end
function GetXPExhaustion() return nil end
function UnitCreatureType() return nil end
function UnitClassification() return "normal" end
function UnitReaction() return 4 end
function UnitCanAttack() return false end
function UnitIsFriend() return true end
function UnitIsEnemy() return false end
function UnitIsTapDenied() return false end
function UnitPosition() return 0, 0, 0, 0 end
function UnitOnTaxi() return false end
function UnitIsPVP() return false end
function UnitHonorLevel() return 0 end
function UnitAura() return nil end
function UnitBuff() return nil end
function UnitDebuff() return nil end
function UnitCastingInfo() return nil end
function UnitChannelInfo() return nil end
function UnitStat() return 50, 50, 0, 0 end
function UnitArmor() return 1000, 1000 end
function UnitAttackPower() return 0, 0, 0 end
function UnitRangedAttackPower() return 0, 0, 0 end
function UnitDamage() return 1, 2, 1, 2, 0, 0, 1 end
function UnitAttackSpeed() return 2 end
function UnitDetailedThreatSituation() return nil end
function GetSpellBonusDamage() return 300 end
function GetSpellBonusHealing() return 300 end
function GetSpellCritChance() return 5 end
function GetCritChance() return 5 end
function GetRangedCritChance() return 5 end
function GetHitModifier() return 0 end
function GetSpellHitModifier() return 0 end
function GetCombatRating() return 0 end
function GetCombatRatingBonus() return 0 end
function GetDodgeChance() return 5 end
function GetParryChance() return 5 end
function GetBlockChance() return 5 end
function GetManaRegen() return 1, 1 end
function GetSpecialization() return nil end
function GetNumTalentTabs() return 3 end
function GetTalentTabInfo(i) return ({ "Arcane", "Fire", "Frost" })[i], nil, i == 3 and 31 or 0, "Mage" .. i end
function GetNumTalents() return 0 end
function GetTalentInfo() return nil end
function GetActiveTalentGroup() return 1 end
function GetNumGroupMembers() return 0 end
function GetNumSubgroupMembers() return 0 end
function IsInGroup() return false end
function IsInRaid() return false end
function IsInGuild() return true end
function IsInInstance() return false, "none" end
function GetInstanceInfo() return "Kalimdor", "none", 0, "", 5, 0, false, 1, 0 end
function GetGuildInfo(u) if u == "player" then return STUB.player.guild, "Officier", 1, STUB.player.realm end end
function GetNumGuildMembers() return 0, 0, 0 end
function GetGuildRosterInfo() return nil end
function GuildRoster() end
C_GuildInfo = { GuildRoster = function() end, GetGuildRankOrder = function() return 1 end, CanSpeakInGuildChat = function() return true end }
function GetGuildRosterShowOffline() return true end
function SetGuildRosterShowOffline() end
function GetNumFriends() return 0 end
C_FriendList = { GetNumFriends = function() return 0 end, GetNumOnlineFriends = function() return 0 end, ShowFriends = function() end, IsFriend = function() return false end,
  SendWho = function() end, GetNumWhoResults = function() return 0, 0 end, GetWhoInfo = function() return nil end, SetWhoToUi = function() end }
function GetRaidRosterInfo() return nil end
function GetZoneText() return "Orgrimmar" end
function GetRealZoneText() return "Orgrimmar" end
function GetSubZoneText() return "" end
function GetMinimapZoneText() return "Orgrimmar" end
function GetZonePVPInfo() return "sanctuary" end
function GetBindLocation() return "Orgrimmar" end
function IsResting() return true end
function IsFlying() return false end
function IsMounted() return false end
function IsSwimming() return false end
function IsIndoors() return false end
function IsOutdoors() return true end
function IsFalling() return false end
function IsPlayerMoving() return false end
function GetUnitSpeed() return 0, 7, 7, 4.7 end
function HasFullControl() return true end
function IsInCinematicScene() return false end
function InCinematic() return false end
function GetXPExhaustion() return nil end
function GetRestState() return 1, "Rested", 1 end
function GetPVPLifetimeStats() return 0, 0, 0 end
function GetPVPSessionStats() return 0, 0 end
function GetPVPThisWeekStats() return 0, 0 end
function GetPVPYesterdayStats() return 0, 0 end
function GetPVPLastWeekStats() return 0, 0, 0, 0 end
function GetHonorCurrency() return 0 end
function GetPVPRankInfo() return "", 0 end
function UnitPVPRank() return 0 end
function GetBattlefieldStatus() return "none" end
function GetMaxBattlefieldID() return 3 end
function GetNumBattlegroundTypes() return 0 end
function GetBattlegroundInfo() return nil end
function GetNumWorldPVPAreas() return 0 end
function GetHonorRestedBonus() return 0 end
function GetInventoryItemLink() return nil end
function GetInventoryItemID() return nil end
function GetInventoryItemTexture() return nil end
function GetInventoryItemDurability() return nil end
function GetInventoryItemCount() return 0 end
function GetInventorySlotInfo(n) return 1, "" end
function GetAverageItemLevel() return 60, 60 end
function GetItemCount() return 0 end
function GetItemInfo(id) return nil end
function GetItemInfoInstant(id) return nil end
function GetItemIcon() return 134400 end
function GetItemQualityColor() return 1, 1, 1, "ffffffff" end
function GetItemSpell() return nil end
function GetItemStats() return {} end
function GetItemCooldown() return 0, 0, 1 end
function GetItemSubClassInfo() return "" end
function GetItemClassInfo() return "" end
function IsEquippableItem() return false end
function IsEquippedItem() return false end
function IsUsableItem() return false end
function IsCurrentItem() return false end
function IsConsumableItem() return false end
function IsUsableSpell() return false end
function GetSpellInfo(id) return nil end
function GetSpellTexture() return 136243 end
function GetSpellCooldown() return 0, 0, 1 end
function GetSpellLink() return nil end
function GetSpellDescription() return "" end
function IsSpellKnown() return false end
function IsPlayerSpell() return false end
function GetNumSpellTabs() return 0 end
function GetSpellTabInfo() return nil end
function GetSpellBookItemInfo() return nil end
function GetSpellBookItemName() return nil end
function GetNumShapeshiftForms() return 0 end
function GetShapeshiftForm() return 0 end
function HasPetUI() return false end
function GetNumSkillLines() return 0 end
function GetSkillLineInfo() return nil end
function GetProfessions() return nil end
function GetProfessionInfo() return nil end
function GetNumTradeSkills() return 0 end
function GetTradeSkillLine() return "UNKNOWN", 0, 0 end
function GetTradeSkillInfo() return nil end
function GetTradeSkillItemLink() return nil end
function GetTradeSkillNumReagents() return 0 end
function GetTradeSkillReagentInfo() return nil end
function GetTradeSkillReagentItemLink() return nil end
function GetTradeSkillRecipeLink() return nil end
function GetTradeSkillCooldown() return nil end
function GetCraftInfo() return nil end
function GetNumCrafts() return 0 end
function GetCraftDisplaySkillLine() return nil end
function GetNumFactions() return 0 end
function GetFactionInfo() return nil end
function GetFactionInfoByID() return nil end
function GetWatchedFactionInfo() return nil end
function ExpandFactionHeader() end
function CollapseFactionHeader() end
function GetNumQuestLogEntries() return 0, 0 end
function GetQuestLogTitle() return nil end
function GetQuestLogSelection() return 0 end
function SelectQuestLogEntry() end
function GetQuestLogLeaderBoard() return nil end
function GetNumQuestLeaderBoards() return 0 end
function GetQuestLogQuestText() return "", "" end
function GetQuestLogIndexByID() return 0 end
function IsQuestComplete() return false end
function IsQuestFlaggedCompleted() return false end
function GetQuestsCompleted(t) return t or {} end
function GetQuestID() return 0 end
function GetTitleText() return "" end
function GetObjectiveText() return "" end
function GetQuestText() return "" end
function GetRewardText() return "" end
function GetProgressText() return "" end
function GetNumQuestChoices() return 0 end
function GetNumQuestRewards() return 0 end
function GetNumQuestItems() return 0 end
function GetQuestItemInfo() return nil end
function GetQuestItemLink() return nil end
function GetNumActiveQuests() return 0 end
function GetNumAvailableQuests() return 0 end
function GetActiveTitle() return nil end
function GetAvailableTitle() return nil end
function GetGossipActiveQuests() return end
function GetGossipAvailableQuests() return end
function GetNumGossipActiveQuests() return 0 end
function GetNumGossipAvailableQuests() return 0 end
function GetNumGossipOptions() return 0 end
function GetGossipOptions() return end
function AcceptQuest() end
function CompleteQuest() end
function GetQuestReward() end
function DeclineQuest() end
function SelectGossipActiveQuest() end
function SelectGossipAvailableQuest() end
function SelectActiveQuest() end
function SelectAvailableQuest() end
function QuestLogPushQuest() end
function GetQuestLogPushable() return false end
function GetQuestLink() return nil end
function GetQuestDifficultyColor() return { r = 1, g = 1, b = 0 } end
function GetQuestGreenRange() return 10 end
function GetMaxPlayerLevel() return 60 end
function GetNumTrackedAchievements() return 0 end
function GetMerchantNumItems() return 0 end
function GetMerchantItemInfo() return nil end
function GetMerchantItemLink() return nil end
function BuyMerchantItem() end
function CanMerchantRepair() return false end
function GetRepairAllCost() return 0, false end
function RepairAllItems() end
function GetNumTrainerServices() return 0 end
function GetTrainerServiceInfo() return nil end
function IsTradeskillTrainer() return false end
function GetContainerNumSlots() return 0 end
function GetContainerItemInfo() return nil end
function GetContainerItemLink() return nil end
function GetContainerItemID() return nil end
function GetContainerNumFreeSlots() return 16, 0 end
function PickupContainerItem() end
function UseContainerItem() end
function ClearCursor() end
function CursorHasItem() return false end
function GetCursorInfo() return nil end
function DeleteCursorItem() end
function PickupItem() end
function TakeTaxiNode() end
function NumTaxiNodes() return 0 end
function TaxiNodeName() return "" end
function TaxiNodeGetType() return "NONE" end
function TaxiNodePosition() return 0, 0 end
function GetNumRoutes() return 0 end
function TaxiGetNodeSlot() return 0 end
function UnitInVehicle() return false end
function CanInspect() return false end
function NotifyInspect() end
function ClearInspectPlayer() end
function GetInspectSpecialization() return 0 end
function InviteUnit() end
C_PartyInfo = { InviteUnit = function() end, LeaveParty = function() end, ConfirmLeaveParty = function() end }
function LeaveParty() end
function SetRaidTarget() end
function GetRaidTargetIndex() return nil end
function TargetUnit() end
function AssistUnit() end
function FollowUnit() end
function GetNumLootItems() return 0 end
function GetLootSlotInfo() return nil end
function GetLootSlotLink() return nil end
function GetLootMethod() return "freeforall" end
function GetCurrentMapAreaID() return 1454 end
function GetPlayerFacing() return 0 end
function GetCorpseMapPosition() return nil end
function GetNumMapLandmarks() return 0 end
function GetMacroInfo() return nil end
function GetNumMacros() return 0, 0 end
function CreateMacro() return 1 end
function EditMacro() end
function GetMacroIndexByName() return 0 end
function GetActionInfo() return nil end
function GetActionTexture() return nil end
function GetDifficultyInfo() return "Normal" end
function GetLFGRoles() return false, false, true end
function GetNumGroupMembersByRole() return 0 end
function ResetInstances() end
function GetCurrentRegion() return 3 end
function GetCurrentRegionName() return "EU" end
function BNGetInfo() return nil end
function BNGetNumFriends() return 0, 0 end
function GetLatestThreeSenders() return nil end
function HasNewMail() return false end
function GetInboxNumItems() return 0, 0 end
function GetNumBankSlots() return 0, false end
function GetBankSlotCost() return 0 end
function IsAtStableMaster() return false end
function GetPetHappiness() return nil end
function GetNumPetStableSlots() return 0 end
function GetComboPoints() return 0 end
function GetShapeshiftFormInfo() return nil end
function GetFileIDFromPath() return nil end
function GetRaidDifficultyID() return 1 end
function GetDungeonDifficultyID() return 1 end
function CanEditOfficerNote() return false end
function GetGuildRosterMOTD() return "" end
function GetGuildFactionInfo() return nil end
function CalendarGetDate() return { weekday = 3, month = 12, monthDay = 17, year = 2026 } end

local function mapInfo(id) return { mapID = id, name = "Map" .. tostring(id), mapType = 3, parentMapID = 1414 } end
C_Map = { GetBestMapForUnit = function() return 1454 end, GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function(s) return s.x, s.y end } end,
  GetMapInfo = function(id) if id then return mapInfo(id) end end, GetMapChildrenInfo = function() return {} end, GetWorldPosFromMapPos = function() return 0, { x = 0, y = 0 } end,
  GetMapPosFromWorldPos = function() return 0, { x = 0.5, y = 0.5 } end, GetMapRectOnMap = function() return 0, 1, 0, 1 end, GetMapGroupID = function() return nil end,
  GetAreaInfo = function() return "Area" end, GetMapInfoAtPosition = function() return nil end, GetFallbackWorldMapID = function() return 947 end,
  GetMapLinksForMap = function() return {} end, CanSetUserWaypointOnMap = function() return true end, SetUserWaypoint = function() end, ClearUserWaypoint = function() end,
  HasUserWaypoint = function() return false end, GetUserWaypoint = function() return nil end, GetMapArtLayers = function() return {} end, GetMapArtID = function() return 0 end,
  GetMapBannersForMap = function() return {} end, GetMapGroupMembersInfo = function() return {} end, GetBestMapForUnit2 = nil, IsMapValidForNavBarDropDown = function() return true end,
  GetMapDisplayInfo = function() return false end, GetMapLevels = function() return 0, 0, 0 end, GetMapHighlightInfoAtPosition = function() return nil end,
  GetUserWaypointHyperlink = function() return "" end, GetUserWaypointFromHyperlink = function() return nil end, GetMapWorldSize = function() return 1000, 1000 end }
C_TaxiMap = { GetAllTaxiNodes = function() return {} end, GetTaxiNodesForMap = function() return {} end, ShouldMapShowTaxiNodes = function() return true end }
C_SuperTrack = { SetSuperTrackedUserWaypoint = function() end, IsSuperTrackingUserWaypoint = function() return false end, GetSuperTrackedQuestID = function() return 0 end,
  SetSuperTrackedQuestID = function() end, IsSuperTrackingAnything = function() return false end, ClearAllSuperTracked = function() end }
C_Navigation = { GetDistance = function() return 0 end, GetFrame = function() return nil end }
C_MapExplorationInfo = { GetExploredMapTextures = function() return {} end, GetExploredAreaIDsAtPosition = function() return {} end }
C_Minimap = { GetViewRadius = function() return 200 end, SetTracking = function() end, GetNumTrackingTypes = function() return 0 end }
C_QuestLog = { GetNumQuestLogEntries = function() return 0, 0 end, GetInfo = function() return nil end, GetLogIndexForQuestID = function() return nil end,
  IsQuestFlaggedCompleted = function(id) return STUB.done and STUB.done[id] or false end, GetQuestObjectives = function() return {} end, IsComplete = function() return false end,
  GetQuestIDForLogIndex = function() return nil end, GetTitleForQuestID = function() return nil end, IsOnQuest = function() return false end, GetQuestTagInfo = function() return nil end,
  IsQuestTask = function() return false end, IsWorldQuest = function() return false end, GetQuestsOnMap = function() return {} end, GetSelectedQuest = function() return 0 end,
  SetSelectedQuest = function() end, GetMaxNumQuestsCanAccept = function() return 25 end, GetMaxNumQuests = function() return 25 end, GetAllCompletedQuestIDs = function() return {} end,
  IsPushableQuest = function() return false end, IsUnitOnQuest = function() return false end, GetQuestWatchType = function() return nil end, AddQuestWatch = function() end,
  RemoveQuestWatch = function() end, GetNumQuestWatches = function() return 0 end, GetQuestDifficultyLevel = function() return 1 end, ReadyForTurnIn = function() return false end,
  GetRequiredMoney = function() return 0 end, IsRepeatableQuest = function() return false end, GetQuestAdditionalHighlights = function() return nil end, IsFailed = function() return false end }
C_QuestLog.IsQuestFlaggedCompletedOnAccount = C_QuestLog.IsQuestFlaggedCompleted
C_GossipInfo = { GetActiveQuests = function() return {} end, GetAvailableQuests = function() return {} end, GetOptions = function() return {} end, SelectOption = function() end,
  SelectActiveQuest = function() end, SelectAvailableQuest = function() end, GetNumActiveQuests = function() return 0 end, GetNumAvailableQuests = function() return 0 end,
  CloseGossip = function() end, GetText = function() return "" end, SelectOptionByIndex = function() end }
C_Item = { GetItemInfo = function() return nil end, GetItemInfoInstant = function() return nil end, GetItemCount = function() return 0 end, GetItemIconByID = function() return 134400 end,
  GetItemNameByID = function() return nil end, GetItemQualityByID = function() return nil end, RequestLoadItemDataByID = function() end, IsItemDataCachedByID = function() return true end,
  DoesItemExistByID = function() return true end, GetItemLink = function() return nil end, GetItemID = function() return nil end, GetItemSpell = function() return nil end,
  IsEquippableItem = function() return false end, GetItemStats = function() return {} end, GetItemQualityColor = function() return 1, 1, 1, "ffffffff" end,
  IsBound = function() return false end, GetCurrentItemLevel = function() return 1 end, GetItemLocation = function() return nil end, GetStackCount = function() return 1 end,
  GetDetailedItemLevelInfo = function() return 1 end, GetItemMaxStackSizeByID = function() return 20 end, GetItemSubClassInfo = function() return "" end, GetItemClassInfo = function() return "" end }
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemInfo = function() return nil end, GetContainerItemLink = function() return nil end,
  GetContainerItemID = function() return nil end, GetContainerNumFreeSlots = function() return 16, 0 end, PickupContainerItem = function() end, UseContainerItem = function() end,
  GetContainerItemCooldown = function() return 0, 0, 1 end, SortBags = function() end, GetBagName = function() return nil end, GetItemCooldown = function() return 0, 0, 1 end,
  GetContainerItemQuestInfo = function() return { isQuestItem = false } end, ContainerIDToInventoryID = function(b) return 19 + b end, SplitContainerItem = function() end }
C_Spell = { GetSpellInfo = function() return nil end, GetSpellTexture = function() return 136243 end, GetSpellName = function() return nil end, DoesSpellExist = function() return false end,
  GetSpellCooldown = function() return { startTime = 0, duration = 0, isEnabled = true } end, IsSpellUsable = function() return false end, GetSpellLink = function() return nil end,
  RequestLoadSpellData = function() end, IsSpellDataCached = function() return true end, GetSpellDescription = function() return "" end }
C_SpellBook = { IsSpellKnown = function() return false end, GetNumSpellBookSkillLines = function() return 0 end }
C_TradeSkillUI = { GetTradeSkillLine = function() return 0, "UNKNOWN", 0, 0 end, GetAllRecipeIDs = function() return {} end, GetRecipeInfo = function() return nil end,
  OpenTradeSkill = function() return false end, GetBaseProfessionInfo = function() return {} end }
C_CurrencyInfo = { GetCurrencyInfo = function() return nil end, GetCurrencyListSize = function() return 0 end, GetCurrencyListInfo = function() return nil end }
C_Reputation = { GetNumFactions = function() return 0 end, GetFactionDataByIndex = function() return nil end, GetFactionDataByID = function() return nil end, GetWatchedFactionData = function() return nil end,
  ExpandFactionHeader = function() end, CollapseFactionHeader = function() end, IsFactionParagon = function() return false end }
C_DateAndTime = { GetCurrentCalendarTime = function() return { weekday = 5, month = 12, monthDay = 17, year = 2026, hour = 20, minute = 0 } end,
  GetSecondsUntilWeeklyReset = function() return 200000 end, GetSecondsUntilDailyReset = function() return 30000 end, GetServerTimeLocal = function() return time() end,
  AdjustTimeByDays = function(t) return t end, CompareCalendarTime = function() return 0 end, GetCalendarTimeFromEpoch = function() return { weekday = 5, month = 12, monthDay = 17, year = 2026, hour = 20, minute = 0 } end }
C_Calendar = { OpenCalendar = function() end, GetNumDayEvents = function() return 0 end, GetDayEvent = function() return nil end, GetMonthInfo = function() return { firstWeekday = 1, numDays = 31, month = 12, year = 2026 } end,
  SetAbsMonth = function() end, GetHolidayInfo = function() return nil end, GetEventIndexInfo = function() return nil end, GetNumPendingInvites = function() return 0 end,
  SetMonth = function() end, GetDate = function() return { weekday = 5, month = 12, monthDay = 17, year = 2026 } end }
C_AuctionHouse = { SendSearchQuery = function() end, GetNumCommoditySearchResults = function() return 0 end, GetCommoditySearchResultInfo = function() return nil end,
  StartCommoditiesPurchase = function() end, ConfirmCommoditiesPurchase = function() end, CancelCommoditiesPurchase = function() end, MakeItemKey = function(id) return { itemID = id } end,
  RequestMoreCommoditySearchResults = function() return false end, HasFullCommoditySearchResults = function() return true end, GetItemKeyInfo = function() return nil end,
  ReplicateItems = function() end, GetNumReplicateItems = function() return 0 end, GetReplicateItemInfo = function() return nil end, GetReplicateItemLink = function() return nil end,
  SendBrowseQuery = function() end, GetBrowseResults = function() return {} end, GetNumItemSearchResults = function() return 0 end, GetItemSearchResultInfo = function() return nil end,
  SearchForItemKeys = function() end, GetItemCommodityStatus = function() return 2 end, IsThrottledMessageSystemReady = function() return true end, CloseAuctionHouse = function() end }
C_PvP = { GetHonorRewardInfo = function() return nil end, IsWarModeDesired = function() return false end, GetBattlefieldVehicles = function() return {} end, IsBattleground = function() return false end,
  GetActiveMatchState = function() return 0 end, GetBattlefieldFlagPosition = function() return nil end, IsPVPMap = function() return false end, GetScoreInfo = function() return nil end }
C_LFGList = { GetSearchResults = function() return 0, {} end, GetActiveEntryInfo = function() return nil end, HasActiveEntryInfo = function() return false end, GetAvailableActivities = function() return {} end }
C_PlayerInfo = { GetPlayerMythicPlusRatingSummary = function() return nil end, UnitIsSameServer = function() return true end, GetClass = function() return "Mage", "MAGE", 8 end,
  CanPlayerUseMountEquipment = function() return false end, IsPlayerNPERestricted = function() return false end }
C_UnitAuras = { GetAuraDataByIndex = function() return nil end, GetPlayerAuraBySpellID = function() return nil end, GetAuraDataBySpellName = function() return nil end, GetBuffDataByIndex = function() return nil end }
C_CVar = { GetCVar = function() return nil end, GetCVarBool = function() return false end, SetCVar = function() end, RegisterCVar = function() end, GetCVarDefault = function() return nil end }
C_Texture = { GetAtlasInfo = function() return nil end, GetFilenameFromFileDataID = function() return nil end }
C_Social = { IsSocialEnabled = function() return false end }
C_BattleNet = { GetFriendAccountInfo = function() return nil end, GetAccountInfoByGUID = function() return nil end }
C_ClassColor = { GetClassColor = function() return CreateColor(1, 1, 1, 1) end }
C_EncounterJournal = { GetEncountersOnMap = function() return {} end }
C_ToyBox = { GetNumToys = function() return 0 end }
C_MountJournal = { GetNumMounts = function() return 0 end, GetMountIDs = function() return {} end, GetMountInfoByID = function() return nil end, GetNumDisplayedMounts = function() return 0 end }
C_PetJournal = { GetNumPets = function() return 0, 0 end }
C_Seasons = { HasActiveSeason = function() return false end, GetActiveSeason = function() return nil end }
C_GameRules = { IsHardcoreActive = function() return false end }
C_AreaPoiInfo = { GetAreaPOIForMap = function() return {} end, GetAreaPOIInfo = function() return nil end }
C_VignetteInfo = { GetVignettes = function() return {} end, GetVignetteInfo = function() return nil end, GetVignettePosition = function() return nil end }
C_NamePlate = { GetNamePlates = function() return {} end, GetNamePlateForUnit = function() return nil end }
C_Timer.After = C_Timer.After
C_EquipmentSet = { GetEquipmentSetIDs = function() return {} end }
C_Engraving = { IsEngravingEnabled = function() return false end }
C_CreatureInfo = { GetClassInfo = function() return nil end, GetRaceInfo = function() return nil end }
C_ScriptedAnimations = {}
C_KeyBindings = { GetBindingIndex = function() return nil end }
C_XMLUtil = { GetTemplateInfo = function() return { width = 0, height = 0 } end }
C_StorePublic = { IsEnabled = function() return false end }
C_SummonInfo = { GetSummonConfirmTimeLeft = function() return 0 end }
C_LossOfControl = { GetActiveLossOfControlDataCount = function() return 0 end }
C_TooltipInfo = { GetItemByID = function() return nil end, GetHyperlink = function() return nil end, GetBagItem = function() return nil end, GetInventoryItem = function() return nil end, GetUnit = function() return nil end }
TooltipDataProcessor = { AddTooltipPostCall = function() end, AllTypes = "ALL" }
Enum.TooltipDataType = { Item = 0, Spell = 1, Unit = 2 }
EventRegistry = { RegisterCallback = function() end, UnregisterCallback = function() end, TriggerEvent = function() end, RegisterFrameEventAndCallback = function() end }
Settings = { RegisterCanvasLayoutCategory = function() return { ID = 1, GetID = function() return 1 end } end, RegisterAddOnCategory = function() end, OpenToCategory = function() end,
  RegisterVerticalLayoutCategory = function() return { ID = 1, GetID = function() return 1 end } end }
MenuUtil = { CreateContextMenu = function() end }
LibStub = nil
SOUNDKIT = setmetatable({}, { __index = function() return 0 end })
BINDING_HEADER_WLHELPER = nil
FACTION_HORDE, FACTION_ALLIANCE = "Horde", "Alliance"
LOCALIZED_CLASS_NAMES_MALE = setmetatable({}, { __index = function(_, k) return k end })
LOCALIZED_CLASS_NAMES_FEMALE = LOCALIZED_CLASS_NAMES_MALE
CLASS_SORT_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
MAX_PLAYER_LEVEL = 60
QUESTS_DISPLAYED = 6
INVSLOT_HEAD, INVSLOT_MAINHAND, INVSLOT_OFFHAND, INVSLOT_RANGED = 1, 16, 17, 18
WORLDMAP_SETTINGS = {}
PanelTemplates_SetNumTabs = noop
PanelTemplates_SetTab = noop
PanelTemplates_TabResize = noop
PanelTemplates_UpdateTabs = noop
UIFrameFadeIn, UIFrameFadeOut, UIFrameFlash = noop, noop, noop
GetText = function() return "" end
RegisterStateDriver, UnregisterStateDriver, RegisterAttributeDriver, UnregisterAttributeDriver = noop, noop, noop, noop
SecureHandlerWrapScript, SecureHandlerUnwrapScript, SecureHandlerSetFrameRef, SecureHandlerExecute = noop, noop, noop, noop
SetOverrideBinding, SetOverrideBindingClick, SetOverrideBindingSpell, SetOverrideBindingItem, SetOverrideBindingMacro, ClearOverrideBindings = noop, noop, noop, noop, noop, noop
print = function(...) local t = {}; for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end; STUB.chat = STUB.chat or {}; table.insert(STUB.chat, table.concat(t, " ")) end
