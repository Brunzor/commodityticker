-- CommodityTicker Trading Terminal window (/commodity terminal):
-- Dark slate/obsidian dashboard matching the Herb & Consumables Trading Terminal v2:
--   1. 11-herb price, trend, sparkline & supply depth table
--   2. Role Consumables (Tank / DPS / Healer, 6 items each)
--   3. Flask Craft Margins (11 Dec nerfed recipes, 5% AH cut)
-- Redraws only when opened, when the timeframe/baseline changes, or on feed refresh.
local _, ns = ...
local CT = ns.CT

local Terminal = {}
ns.Terminal = Terminal
CT.Terminal = Terminal

local floor, abs, max, min, format, time = math.floor, math.abs, math.max, math.min, string.format, time

Terminal.AH_CUT = 0.05
Terminal.FLAT_BAND = 0.5
-- 18 Dec 2026 12:18 PM AEDT (herbalism hotfix first spotted)
Terminal.HOTFIX_TIME = 1797556680
-- Preferred pre-hotfix baseline window: 18 Dec 2026 ~09:50-10:40 AEDT (matches 10:01 / 10:32 snapshots)
Terminal.PRE_WINDOW_LO = 1797547800
Terminal.PRE_WINDOW_HI = 1797550800
Terminal.PRE_DAY_START = 1797512400 -- 18 Dec 2026 00:00 AEDT

Terminal.TIMEFRAMES = {
  { key = "24h", label = "24h",        secs = 86400 },
  { key = "3d",  label = "3d",         secs = 3 * 86400 },
  { key = "7d",  label = "7d",         secs = 7 * 86400 },
  { key = "14d", label = "14d",        secs = 14 * 86400 },
  { key = "pre", label = "Pre-Hotfix", secs = nil },
}

Terminal.HERBS = {
  { id = 13468,  name = "Black Lotus",         group = "Lotus / Forever" },
  { id = 248821, name = "Demonsage",           group = "Lotus / Forever" },
  { id = 248823, name = "Marefoil",            group = "Lotus / Forever" },
  { id = 248822, name = "Death Lotus",         group = "Lotus / Forever" },
  { id = 249274, name = "Stranglevine",        group = "Lotus / Forever" },
  { id = 13463,  name = "Dreamfoil",           group = "Classic" },
  { id = 8846,   name = "Gromsblood",          group = "Classic" },
  { id = 13466,  name = "Plaguebloom",         group = "Classic" },
  { id = 13467,  name = "Icecap",              group = "Classic" },
  { id = 13464,  name = "Golden Sansam",       group = "Classic" },
  { id = 13465,  name = "Mountain Silversage", group = "Classic" },
}

Terminal.ROLES = {
  {
    key = "tank", name = "Tank", accentKey = "roleTank", hexKey = "tank",
    items = {
      { id = 13510,  name = "Flask of the Titans",        note = "Tank flask" },
      { id = 250329, name = "Elixir of the Phalanx",      note = "Forever tank elixir" },
      { id = 13455,  name = "Greater Stoneshield Potion", note = "Armor potion · +2000 armor" },
      { id = 13445,  name = "Elixir of Greater Defense",  note = "Armor elixir" },
      { id = 250335, name = "Elixir of Greater Fortitude",note = "Max health elixir" },
      { id = 13452,  name = "Elixir of the Mongoose",     note = "Agility / crit elixir" },
    },
  },
  {
    key = "dps", name = "DPS", accentKey = "roleDPS", hexKey = "dps",
    items = {
      { id = 13512,  name = "Flask of Supreme Power",     note = "Caster flask" },
      { id = 13452,  name = "Elixir of the Mongoose",     note = "Melee agility / crit elixir" },
      { id = 13454,  name = "Greater Arcane Elixir",      note = "Caster spell damage elixir" },
      { id = 250351, name = "Elixir of the Grizzly",      note = "Melee strength / crit elixir" },
      { id = 13442,  name = "Mighty Rage Potion",         note = "Rage + strength burst" },
      { id = 250937, name = "Major Spellblasting Potion", note = "Spell damage burst" },
    },
  },
  {
    key = "healer", name = "Healer", accentKey = "roleHealer", hexKey = "healer",
    items = {
      { id = 13511,  name = "Flask of Distilled Wisdom",  note = "Healer flask" },
      { id = 13444,  name = "Major Mana Potion",          note = "Mana potion" },
      { id = 250341, name = "Greater Mageblood Elixir",   note = "Mana regen elixir" },
      { id = 250333, name = "Greater Cleric's Elixir",    note = "Healing power elixir" },
      { id = 9179,   name = "Elixir of Greater Intellect",note = "Intellect elixir" },
      { id = 13443,  name = "Superior Mana Potion",       note = "Mana potion" },
    },
  },
}

-- Flask recipes, matching the herb & consumables infographic (herbdata.py FLASKS).
-- Classic flasks use the 11 Dec nerfed reagent costs, except Petrification (still 30/10).
-- Forever "Natural" flasks use Death Lotus + Imbued Vial.
Terminal.FLASKS = {
  {
    id = 13512, name = "Flask of Supreme Power",
    recipe = {
      { id = 13468, qty = 1,  name = "Black Lotus" },
      { id = 8925,  qty = 1,  name = "Crystal Vial" },
      { id = 13463, qty = 20, name = "Dreamfoil" },
      { id = 13465, qty = 6,  name = "Mountain Silversage" },
    },
  },
  {
    id = 13511, name = "Flask of Distilled Wisdom",
    recipe = {
      { id = 13468, qty = 1,  name = "Black Lotus" },
      { id = 8925,  qty = 1,  name = "Crystal Vial" },
      { id = 13463, qty = 20, name = "Dreamfoil" },
      { id = 13467, qty = 6,  name = "Icecap" },
    },
  },
  {
    id = 13510, name = "Flask of the Titans",
    recipe = {
      { id = 13468, qty = 1,  name = "Black Lotus" },
      { id = 8925,  qty = 1,  name = "Crystal Vial" },
      { id = 8846,  qty = 20, name = "Gromsblood" },
      { id = 13423, qty = 6,  name = "Stonescale Oil" },
    },
  },
  {
    id = 274273, name = "Flask of Natural Accuracy",
    recipe = {
      { id = 248822, qty = 1,  name = "Death Lotus" },
      { id = 248821, qty = 12, name = "Demonsage" },
      { id = 13464,  qty = 9,  name = "Golden Sansam" },
      { id = 18256,  qty = 1,  name = "Imbued Vial" },
    },
  },
  {
    id = 274274, name = "Flask of Natural Aggression",
    recipe = {
      { id = 248822, qty = 1,  name = "Death Lotus" },
      { id = 248821, qty = 18, name = "Demonsage" },
      { id = 13465,  qty = 6,  name = "Mountain Silversage" },
      { id = 18256,  qty = 1,  name = "Imbued Vial" },
    },
  },
  {
    id = 274275, name = "Flask of Natural Precision",
    recipe = {
      { id = 248822, qty = 1,  name = "Death Lotus" },
      { id = 248823, qty = 12, name = "Marefoil" },
      { id = 13463,  qty = 9,  name = "Dreamfoil" },
      { id = 18256,  qty = 1,  name = "Imbued Vial" },
    },
  },
  {
    id = 274276, name = "Flask of Natural Swiftness",
    recipe = {
      { id = 248822, qty = 1,  name = "Death Lotus" },
      { id = 248823, qty = 18, name = "Marefoil" },
      { id = 13467,  qty = 6,  name = "Icecap" },
      { id = 18256,  qty = 1,  name = "Imbued Vial" },
    },
  },
  {
    id = 13513, name = "Flask of Chromatic Resistance",
    recipe = {
      { id = 13468, qty = 1,  name = "Black Lotus" },
      { id = 8925,  qty = 1,  name = "Crystal Vial" },
      { id = 13467, qty = 20, name = "Icecap" },
      { id = 13465, qty = 6,  name = "Mountain Silversage" },
    },
  },
  {
    id = 13506, name = "Flask of Petrification",
    recipe = {
      { id = 13468, qty = 1,  name = "Black Lotus" },
      { id = 8925,  qty = 1,  name = "Crystal Vial" },
      { id = 13423, qty = 30, name = "Stonescale Oil" },
      { id = 13465, qty = 10, name = "Mountain Silversage" },
    },
  },
}

Terminal.EXTRAS = {
  { id = 8925,  name = "Crystal Vial" },
  { id = 13423, name = "Stonescale Oil" },
  { id = 18256, name = "Imbued Vial" },
}

------------------------------------------------------------------------
-- Pure data / calculation helpers (tested headlessly)
------------------------------------------------------------------------
function Terminal.Pct(newVal, oldVal)
  if newVal == nil or oldVal == nil or oldVal == 0 then return nil end
  return (newVal - oldVal) / oldVal * 100
end

function Terminal.Direction(pct)
  if pct == nil or abs(pct) < Terminal.FLAT_BAND then return "flat" end
  return pct > 0 and "up" or "down"
end

function Terminal.FormatPct(pct)
  if pct == nil then return "n/a" end
  if abs(pct) < 0.05 then return "0.0%" end
  return format("%s%.1f%%", pct > 0 and "+" or "-", abs(pct))
end

function Terminal.TimeframeSecs(key)
  for _, tf in ipairs(Terminal.TIMEFRAMES) do
    if tf.key == key then return tf.secs end
  end
  return 86400
end

function Terminal.FindPreHotfixPoint(pts)
  if not pts or #pts == 0 then return nil end
  local best, fallback
  local target = 1797550320 -- 18 Dec 10:32 AEDT
  for _, p in ipairs(pts) do
    if p.t >= Terminal.PRE_WINDOW_LO and p.t <= Terminal.PRE_WINDOW_HI then
      if not best or abs(p.t - target) < abs(best.t - target) then
        best = p
      end
    elseif p.t >= Terminal.PRE_DAY_START and p.t < Terminal.HOTFIX_TIME then
      if not fallback or p.t > fallback.t then
        fallback = p
      end
    end
  end
  return best or fallback
end

function Terminal.HasPreHotfix()
  local pts = CT:AnyFeedPoints(13468)
  return Terminal.FindPreHotfixPoint(pts) ~= nil
end

function Terminal.ComputeItemStats(id, mode, fallbackName)
  mode = mode or Terminal.mode or "24h"
  local entry, isCraft = CT:AnyFeedEntry(id)
  local pts = CT:AnyFeedPoints(id)
  local name = (entry and entry.n) or fallbackName or CT:ItemName(id, fallbackName)
  local n = #pts
  local latest = n > 0 and pts[n] or nil
  local prev = n > 1 and pts[n - 1] or nil

  -- Fallback to lazy Auctionator price if item is missing from feed
  local price = latest and latest.p or nil
  local units = latest and latest.q or nil
  local listings = (entry and entry.lc) or (latest and latest.lc) or nil
  local latestT = latest and latest.t or nil
  if not price and not isCraft then
    local q = CT:Quote(id)
    if q and q.price then
      price = q.price
      units = q.qty
      listings = q.lc
      latestT = q.t
    end
  end

  local basePt, windowPts
  if n > 0 then
    if mode == "pre" then
      basePt = Terminal.FindPreHotfixPoint(pts) or pts[1]
      local startT = basePt and (basePt.t - 3600) or pts[1].t
      windowPts = {}
      for _, p in ipairs(pts) do
        if p.t >= startT then windowPts[#windowPts + 1] = p end
      end
    else
      local secs = Terminal.TimeframeSecs(mode)
      local cutoff = (latestT or time()) - secs
      windowPts = {}
      local lastBefore
      for _, p in ipairs(pts) do
        if p.t >= cutoff then
          windowPts[#windowPts + 1] = p
        else
          lastBefore = p
        end
      end
      basePt = windowPts[1] or lastBefore
      if #windowPts < 2 and lastBefore then
        table.insert(windowPts, 1, lastBefore)
        basePt = lastBefore
      end
    end
  else
    windowPts = {}
  end

  local prevPrice = prev and prev.p or nil
  local basePrice = basePt and basePt.p or nil
  local baseUnits = basePt and basePt.q or nil
  local chgPrev = Terminal.Pct(price, prevPrice)
  local chgBase = Terminal.Pct(price, basePrice)
  local chgUnits = Terminal.Pct(units, baseUnits)

  return {
    id = id,
    name = name,
    isCraft = isCraft,
    price = price,
    market = entry and entry.market or nil,
    prevPrice = prevPrice,
    prevT = prev and prev.t or nil,
    basePrice = basePrice,
    baseT = basePt and basePt.t or nil,
    chgPrev = chgPrev,
    chgBase = chgBase,
    units = units,
    baseUnits = baseUnits,
    chgUnits = chgUnits,
    listings = listings,
    latestT = latestT,
    series = windowPts,
  }
end

function Terminal.ComputeFlaskMargin(flaskDef)
  local breakdown = {}
  local cost = 0
  local missing = false
  for _, r in ipairs(flaskDef.recipe) do
    local entry = CT:AnyFeedEntry(r.id)
    local unit = entry and entry.min or nil
    if not unit then
      local q = CT:Quote(r.id)
      unit = q and q.price or nil
    end
    local lineTotal = unit and (unit * r.qty) or nil
    if lineTotal then cost = cost + lineTotal else missing = true end
    breakdown[#breakdown + 1] = {
      id = r.id,
      qty = r.qty,
      name = (entry and entry.n) or r.name,
      unit = unit,
      total = lineTotal,
    }
  end
  local fEntry = CT:AnyFeedEntry(flaskDef.id)
  local sale = fEntry and fEntry.min or nil
  local netSale = sale and (sale * (1 - Terminal.AH_CUT)) or nil
  local profit = (netSale and not missing) and (netSale - cost) or nil
  local marginPct = (profit and cost > 0) and (profit / cost * 100) or nil
  return {
    id = flaskDef.id,
    name = (fEntry and fEntry.n) or flaskDef.name,
    cost = not missing and cost or nil,
    sale = sale,
    saleUnits = fEntry and fEntry.qty or nil,
    netSale = netSale,
    profit = profit,
    marginPct = marginPct,
    breakdown = breakdown,
  }
end

------------------------------------------------------------------------
-- UI helpers
------------------------------------------------------------------------
local W, H = 1000, 680
local HEADER_H = 78
local CW = 964
local CARD_W = 314
local CARD_GAP = 11

local function makePanel(parent, bg, border)
  local f = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  if f.SetBackdrop then
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
  end
  return f
end

local function makeBadge(parent, w, h)
  local T = CT.THEME
  local b = makePanel(parent, T.flatBg, T.flatBorder)
  b:SetSize(w, h)
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("CENTER", 0, 0)
  fs:SetJustifyH("CENTER")
  b.label = fs
  return b
end

local function paintBadge(b, pct)
  local T = CT.THEME
  local dir = Terminal.Direction(pct)
  local bg, bd, hex
  if dir == "up" then
    bg, bd, hex = T.upBg, T.upBorder, T.hex.up
  elseif dir == "down" then
    bg, bd, hex = T.downBg, T.downBorder, T.hex.down
  else
    bg, bd, hex = T.flatBg, T.flatBorder, T.hex.flat
  end
  if b.SetBackdropColor then
    b:SetBackdropColor(bg[1], bg[2], bg[3], 1)
    b:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
  end
  b.label:SetText("|cff" .. hex .. Terminal.FormatPct(pct) .. "|r")
end

local function paintChip(btn, active, enabled, isPre)
  local T = CT.THEME
  if not btn.SetBackdropColor then return end
  if not enabled then
    btn:SetBackdropColor(T.btnDisBg[1], T.btnDisBg[2], T.btnDisBg[3], 1)
    btn:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], 1)
    btn.label:SetText("|cff" .. T.hex.dim .. btn.text .. "|r")
    return
  end
  if active then
    local bg = isPre and T.chipBg or T.chipActiveBg
    local bd = isPre and T.preBorder or T.chipActiveBd
    local hex = isPre and T.hex.pre or T.hex.now
    btn:SetBackdropColor(bg[1], bg[2], bg[3], 1)
    btn:SetBackdropBorderColor(bd[1], bd[2], bd[3], 1)
    btn.label:SetText("|cff" .. hex .. btn.text .. "|r")
  else
    btn:SetBackdropColor(T.chipBg[1], T.chipBg[2], T.chipBg[3], 1)
    btn:SetBackdropBorderColor(T.chipBorder[1], T.chipBorder[2], T.chipBorder[3], 1)
    btn.label:SetText("|cff" .. T.hex.muted .. btn.text .. "|r")
  end
end

local function makeActionBtn(parent, label, w, h, onClick)
  local T = CT.THEME
  local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  b:SetSize(w, h)
  if b.SetBackdrop then
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    b:SetBackdropColor(T.btnBg[1], T.btnBg[2], T.btnBg[3], 1)
    b:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], 1)
  end
  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("CENTER")
  fs:SetText("|cff" .. T.hex.text .. label .. "|r")
  b.label = fs
  b:SetScript("OnEnter", function(self)
    if self.SetBackdropColor then self:SetBackdropColor(T.btnHoverBg[1], T.btnHoverBg[2], T.btnHoverBg[3], 1) end
  end)
  b:SetScript("OnLeave", function(self)
    if self.SetBackdropColor then self:SetBackdropColor(T.btnBg[1], T.btnBg[2], T.btnBg[3], 1) end
  end)
  b:SetScript("OnClick", onClick)
  return b
end

local function showItemTooltip(owner, s, note)
  if not s then return end
  local T = CT.THEME
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:ClearLines()
  GameTooltip:AddLine(s.name, T.title[1], T.title[2], T.title[3])
  if note then GameTooltip:AddLine(note .. " · #" .. s.id, T.muted[1], T.muted[2], T.muted[3])
  else GameTooltip:AddLine("Item #" .. s.id, T.muted[1], T.muted[2], T.muted[3]) end
  GameTooltip:AddDoubleLine("Lowest price", CT.TerminalMoney(s.price), T.muted[1], T.muted[2], T.muted[3], 1, 1, 1)
  if s.market then
    GameTooltip:AddDoubleLine("Market price", CT.TerminalMoney(s.market), T.muted[1], T.muted[2], T.muted[3], 1, 1, 1)
  end
  if s.prevPrice then
    GameTooltip:AddDoubleLine("Previous snapshot", CT.TerminalMoney(s.prevPrice) .. " (" .. Terminal.FormatPct(s.chgPrev) .. ")", T.muted[1], T.muted[2], T.muted[3], 1, 1, 1)
  end
  if s.basePrice then
    local bLabel = s.baseT and ("Baseline (" .. CT.NoRepeatZone(CT.MelStamp(s.baseT)) .. ")") or "Baseline"
    GameTooltip:AddDoubleLine(bLabel, CT.TerminalMoney(s.basePrice) .. " (" .. Terminal.FormatPct(s.chgBase) .. ")", T.muted[1], T.muted[2], T.muted[3], 1, 1, 1)
  end
  if s.units then
    local sup = CT.FormatCount(s.units) .. " units"
    if s.listings then sup = sup .. " across " .. CT.FormatCount(s.listings) .. " listings" end
    GameTooltip:AddDoubleLine("Supply", sup, T.muted[1], T.muted[2], T.muted[3], 1, 1, 1)
  end
  GameTooltip:AddLine("Click to open full price graph in Lookup.", T.accent[1], T.accent[2], T.accent[3])
  GameTooltip:Show()
end

------------------------------------------------------------------------
-- Window creation
------------------------------------------------------------------------
function Terminal:Create()
  if self.frame then return self.frame end
  local T = CT.THEME
  self.mode = self.mode or "24h"

  local f = CreateFrame("Frame", "CommodityTickerTerminalFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  self.frame = f
  f:SetSize(W, H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  CT.StyleOpaqueWindow(f, { bg = T.pageBg, border = T.border })
  if UISpecialFrames then tinsert(UISpecialFrames, "CommodityTickerTerminalFrame") end

  -- Header
  local logo = makePanel(f, T.btnActiveBg, T.btnActiveBd)
  logo:SetSize(32, 32)
  logo:SetPoint("TOPLEFT", 14, -12)
  local logoTxt = logo:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  logoTxt:SetPoint("CENTER")
  logoTxt:SetText("|cff" .. T.hex.accent .. "CT|r")

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, 1)
  title:SetText("|cff" .. T.hex.title .. "Herb & Consumables Terminal|r  |cff" .. T.hex.accent .. "/ hourly trend board|r")

  local sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
  sub:SetText("|cff" .. T.hex.muted .. "WoW: Forever · lowest unit price · supply = total units listed|r")
  self.subText = sub

  local closeBtn = CT.MakeCloseButton(f, function()
    f:Hide()
    self:ClearSelection()
    if ns.Lookup and ns.Lookup.HideIfDocked then ns.Lookup:HideIfDocked(f) end
  end)
  closeBtn:SetPoint("TOPRIGHT", -12, -13)
  local refreshBtn = CT.MakeButton(f, "Refresh", 66, 22, { onClick = function() self:Update() end })
  refreshBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
  f:HookScript("OnHide", function()
    self:ClearSelection()
    if ns.Lookup and ns.Lookup.HideIfDocked then ns.Lookup:HideIfDocked(f) end
  end)
  if CT.TrackDockWindow then CT.TrackDockWindow(f) end -- close Farm docked to Terminal
  self.closeBtn, self.refreshBtn = closeBtn, refreshBtn

  local snapLabel = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  snapLabel:SetPoint("RIGHT", refreshBtn, "LEFT", -14, 6)
  snapLabel:SetJustifyH("RIGHT")
  snapLabel:SetText("|cff" .. T.hex.up .. "LATEST SNAPSHOT|r")
  local snapTime = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  snapTime:SetPoint("TOPRIGHT", snapLabel, "BOTTOMRIGHT", 0, -1)
  snapTime:SetJustifyH("RIGHT")
  self.snapTime = snapTime

  -- Timeframe / Baseline selector chips
  local chipLabel = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  chipLabel:SetPoint("TOPLEFT", 14, -54)
  chipLabel:SetText("|cff" .. T.hex.muted .. "Baseline:|r")
  self.chips = {}
  local cx = 70
  for _, tf in ipairs(Terminal.TIMEFRAMES) do
    local cw = tf.key == "pre" and 78 or 42
    local b = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(cw, 20)
    b:SetPoint("TOPLEFT", cx, -50)
    if b.SetBackdrop then
      b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    end
    local lbl = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("CENTER")
    b.label = lbl
    b.key = tf.key
    b.text = tf.label
    b:SetScript("OnClick", function()
      if tf.key == "pre" and not Terminal.HasPreHotfix() then return end
      self:SetMode(tf.key)
    end)
    self.chips[#self.chips + 1] = b
    cx = cx + cw + 6
  end

  local baseInfo = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  baseInfo:SetPoint("LEFT", self.chips[#self.chips], "RIGHT", 12, 0)
  baseInfo:SetPoint("RIGHT", f, "RIGHT", -14, 0)
  baseInfo:SetJustifyH("LEFT")
  self.baseInfo = baseInfo

  local hdiv = f:CreateTexture(nil, "ARTWORK")
  hdiv:SetColorTexture(T.border[1], T.border[2], T.border[3], 1)
  hdiv:SetPoint("TOPLEFT", 10, -HEADER_H + 2)
  hdiv:SetPoint("TOPRIGHT", -10, -HEADER_H + 2)
  hdiv:SetHeight(1)

  -- Vertical ScrollFrame for the 3 sections
  local scroll = CreateFrame("ScrollFrame", "CommodityTickerTerminalScroll", f)
  scroll:SetPoint("TOPLEFT", 10, -HEADER_H)
  scroll:SetPoint("BOTTOMRIGHT", -22, 10)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(CW, 1020)
  if scroll.SetScrollChild then scroll:SetScrollChild(content) end
  self.scroll, self.content = scroll, content
  self.scrollOffset = 0

  -- Slim custom scrollbar
  local sb = CreateFrame("Frame", nil, f)
  sb:SetPoint("TOPRIGHT", -10, -HEADER_H)
  sb:SetPoint("BOTTOMRIGHT", -10, 10)
  sb:SetWidth(8)
  local sbTrack = sb:CreateTexture(nil, "BACKGROUND")
  sbTrack:SetAllPoints(sb)
  sbTrack:SetColorTexture(T.trackBg[1], T.trackBg[2], T.trackBg[3], 1)
  local sbThumb = sb:CreateTexture(nil, "ARTWORK")
  sbThumb:SetColorTexture(T.barFill[1], T.barFill[2], T.barFill[3], 0.85)
  sbThumb:SetWidth(8)
  self.sb, self.sbThumb = sb, sbThumb

  local function applyScroll(off)
    local maxOff = max(0, (content:GetHeight() or 1020) - (scroll:GetHeight() or (H - HEADER_H - 10)))
    off = max(0, min(maxOff, off))
    self.scrollOffset = off
    if scroll.SetVerticalScroll then scroll:SetVerticalScroll(off) end
    local sh = sb:GetHeight() or (H - HEADER_H - 10)
    if maxOff <= 0 then
      sbThumb:Hide()
    else
      sbThumb:Show()
      local th = max(28, floor(sh * (sh / (sh + maxOff))))
      local ty = floor((sh - th) * (off / maxOff))
      sbThumb:ClearAllPoints()
      sbThumb:SetPoint("TOP", sb, "TOP", 0, -ty)
      sbThumb:SetHeight(th)
    end
  end
  self.applyScroll = applyScroll

  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, delta)
    applyScroll((self.scrollOffset or 0) - delta * 44)
  end)

  ----------------------------------------------------------------------
  -- Section 1: 11-Herb Table
  ----------------------------------------------------------------------
  local y = -6
  local tableH = 26 + #Terminal.HERBS * 36 + 2
  local tbl = makePanel(content, T.panelBg, T.border)
  tbl:SetSize(CW, tableH)
  tbl:SetPoint("TOPLEFT", 0, y)

  local hdr = tbl:CreateTexture(nil, "BACKGROUND")
  hdr:SetColorTexture(T.headerBg[1], T.headerBg[2], T.headerBg[3], 1)
  hdr:SetPoint("TOPLEFT", 1, -1)
  hdr:SetPoint("TOPRIGHT", -1, -1)
  hdr:SetHeight(25)

  local function addHdr(txt, x, w, align)
    local fs = tbl:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetPoint("TOPLEFT", x, -7)
    fs:SetWidth(w)
    fs:SetJustifyH(align or "LEFT")
    fs:SetText("|cff" .. T.hex.header .. txt .. "|r")
    return fs
  end
  addHdr("HERB", 12, 208, "LEFT")
  addHdr("LOWEST PRICE", 224, 116, "RIGHT")
  self.hdrPrev = addHdr("Δ PREV", 348, 78, "CENTER")
  self.hdrBase = addHdr("Δ BASE", 434, 78, "CENTER")
  addHdr("TREND", 520, 134, "CENTER")
  addHdr("SUPPLY · DEPTH", 664, 186, "RIGHT")
  addHdr("SUPPLY Δ", 858, 78, "CENTER")

  self.herbRows = {}
  for i, hdef in ipairs(Terminal.HERBS) do
    local ry = -26 - (i - 1) * 36
    local row = CreateFrame("Button", nil, tbl)
    row:SetSize(CW - 2, 36)
    row:SetPoint("TOPLEFT", 1, ry)

    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    local rc = (i % 2 == 1) and T.oddRowBg or T.panelBg
    bg:SetColorTexture(rc[1], rc[2], rc[3], 1)
    row.bg = bg
    row.baseBg = rc

    local div = row:CreateTexture(nil, "BORDER")
    div:SetColorTexture(T.divider[1], T.divider[2], T.divider[3], 1)
    div:SetPoint("BOTTOMLEFT", 0, 0)
    div:SetPoint("BOTTOMRIGHT", 0, 0)
    div:SetHeight(1)

    local icoFrame = makePanel(row, T.pageBg, T.iconBorder)
    icoFrame:SetSize(26, 26)
    icoFrame:SetPoint("LEFT", 10, 0)
    local ico = icoFrame:CreateTexture(nil, "ARTWORK")
    ico:SetPoint("TOPLEFT", 1, -1)
    ico:SetPoint("BOTTOMRIGHT", -1, 1)
    row.icon = ico

    local nm = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    nm:SetPoint("TOPLEFT", icoFrame, "TOPRIGHT", 8, -1)
    nm:SetWidth(168)
    nm:SetJustifyH("LEFT")
    nm:SetWordWrap(false)
    row.nameFS = nm

    local grp = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    grp:SetPoint("BOTTOMLEFT", icoFrame, "BOTTOMRIGHT", 8, 1)
    grp:SetWidth(168)
    grp:SetJustifyH("LEFT")
    grp:SetText("|cff" .. T.hex.dim .. hdef.group .. " · #" .. hdef.id .. "|r")

    local pr = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pr:SetPoint("LEFT", 223, 0)
    pr:SetWidth(116)
    pr:SetJustifyH("RIGHT")
    row.priceFS = pr

    row.prevBadge = makeBadge(row, 74, 20)
    row.prevBadge:SetPoint("LEFT", 349, 0)

    row.baseBadge = makeBadge(row, 74, 20)
    row.baseBadge:SetPoint("LEFT", 435, 0)

    row.spark = ns.Graph.Create(row, 130, 26, false, true)
    row.spark:SetPoint("LEFT", 521, 0)

    local listFS = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    listFS:SetPoint("TOPLEFT", 663, -5)
    listFS:SetWidth(96)
    listFS:SetJustifyH("LEFT")
    row.listFS = listFS

    local unitFS = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    unitFS:SetPoint("TOPRIGHT", row, "TOPLEFT", 849, -5)
    unitFS:SetWidth(88)
    unitFS:SetJustifyH("RIGHT")
    row.unitFS = unitFS

    local track = row:CreateTexture(nil, "ARTWORK")
    track:SetColorTexture(T.trackBg[1], T.trackBg[2], T.trackBg[3], 1)
    track:SetPoint("BOTTOMLEFT", 663, 7)
    track:SetSize(186, 5)
    local bar = row:CreateTexture(nil, "OVERLAY")
    bar:SetColorTexture(T.barFill[1], T.barFill[2], T.barFill[3], 1)
    bar:SetPoint("LEFT", track, "LEFT", 0, 0)
    bar:SetSize(1, 5)
    row.depthBar = bar
    row.depthMaxW = 186

    row.supBadge = makeBadge(row, 74, 20)
    row.supBadge:SetPoint("LEFT", 859, 0)

    row.def = hdef
    row:SetScript("OnEnter", function(b) showItemTooltip(b, b.stats, hdef.group) end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function()
      self:SelectItem(hdef.id, false)
    end)
    self.herbRows[i] = row
  end

  y = y - tableH - 16

  ----------------------------------------------------------------------
  -- Section 2: Role Consumables (3 side-by-side cards)
  ----------------------------------------------------------------------
  local roleHdr = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  roleHdr:SetPoint("TOPLEFT", 2, y)
  roleHdr:SetText("|cff" .. T.hex.accent .. "ROLE CONSUMABLES|r  |cff" .. T.hex.dim .. "Tank · DPS · Healer · lowest AH price · trend across timeframe|r")
  y = y - 20

  local roleCardH = 3 + 28 + 18 + 6 * 34 + 6
  self.roleCards = {}
  for ri, rdef in ipairs(Terminal.ROLES) do
    local cxCard = (ri - 1) * (CARD_W + CARD_GAP)
    local card = makePanel(content, T.panelBg, T.border)
    card:SetSize(CARD_W, roleCardH)
    card:SetPoint("TOPLEFT", cxCard, y)

    local acc = T[rdef.accentKey]
    local topBar = card:CreateTexture(nil, "ARTWORK")
    topBar:SetColorTexture(acc[1], acc[2], acc[3], 1)
    topBar:SetPoint("TOPLEFT", 1, -1)
    topBar:SetPoint("TOPRIGHT", -1, -1)
    topBar:SetHeight(3)

    local rTitle = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    rTitle:SetPoint("TOPLEFT", 10, -10)
    rTitle:SetText("|cff" .. T.hex[rdef.hexKey] .. rdef.name .. "|r")

    local rCnt = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    rCnt:SetPoint("TOPRIGHT", -10, -11)
    rCnt:SetText("|cff" .. T.hex.dim .. #rdef.items .. " consumables|r")

    local hline = card:CreateTexture(nil, "BORDER")
    hline:SetColorTexture(T.border[1], T.border[2], T.border[3], 1)
    hline:SetPoint("TOPLEFT", 1, -30)
    hline:SetPoint("TOPRIGHT", -1, -30)
    hline:SetHeight(1)

    local function chdr(txt, x, w, align)
      local fs = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      fs:SetPoint("TOPLEFT", x, -35)
      fs:SetWidth(w)
      fs:SetJustifyH(align or "LEFT")
      fs:SetText("|cff" .. T.hex.header .. txt .. "|r")
    end
    chdr("CONSUMABLE", 6, 150, "LEFT")
    chdr("PRICE", 157, 62, "RIGHT")
    chdr("Δ BASE", 220, 44, "CENTER")
    chdr("TREND", 265, 20, "CENTER")
    chdr("QTY", 285, 26, "RIGHT")

    card.rows = {}
    for ii, idef in ipairs(rdef.items) do
      local ry = -50 - (ii - 1) * 34
      local row = CreateFrame("Button", nil, card)
      row:SetSize(CARD_W - 2, 34)
      row:SetPoint("TOPLEFT", 1, ry)

      local rbg = row:CreateTexture(nil, "BACKGROUND")
      rbg:SetAllPoints(row)
      rbg:SetColorTexture(T.panelBg[1], T.panelBg[2], T.panelBg[3], 1)
      row.bg = rbg
      row.baseBg = T.panelBg

      if ii < #rdef.items then
        local rdiv = row:CreateTexture(nil, "BORDER")
        rdiv:SetColorTexture(T.divider[1], T.divider[2], T.divider[3], 1)
        rdiv:SetPoint("BOTTOMLEFT", 6, 0)
        rdiv:SetPoint("BOTTOMRIGHT", -6, 0)
        rdiv:SetHeight(1)
      end

      local nm = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      nm:SetPoint("LEFT", 6, 0)
      nm:SetWidth(150)
      if nm.GetFont and nm.SetFont then
        local fp, _, ff = nm:GetFont()
        if type(fp) ~= "string" or fp == "" then fp = "Fonts\\FRIZQT__.TTF" end
        nm:SetFont(fp, 10, type(ff) == "string" and ff or "")
      end
      nm:SetJustifyH("LEFT")
      nm:SetWordWrap(true) -- a rare over-long name wraps to a second line instead of "..."
      if nm.SetMaxLines then nm:SetMaxLines(2) end
      row.nameFS = nm

      local pr = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      pr:SetPoint("LEFT", 157, 0)
      pr:SetWidth(62)
      pr:SetJustifyH("RIGHT")
      row.priceFS = pr

      row.baseBadge = makeBadge(row, 44, 18)
      row.baseBadge:SetPoint("LEFT", 220, 0)

      row.spark = ns.Graph.Create(row, 20, 22, false, true)
      row.spark:SetPoint("LEFT", 265, 0)

      local qt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      qt:SetPoint("LEFT", 285, 0)
      qt:SetWidth(26)
      if qt.GetFont and qt.SetFont then
        local fp, _, ff = qt:GetFont()
        if type(fp) ~= "string" or fp == "" then fp = "Fonts\\FRIZQT__.TTF" end
        qt:SetFont(fp, 9, type(ff) == "string" and ff or "")
      end
      qt:SetJustifyH("RIGHT")
      row.qtyFS = qt

      row.def = idef
      row:SetScript("OnEnter", function(b) showItemTooltip(b, b.stats, idef.note) end)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end)
      row:SetScript("OnClick", function()
        self:SelectItem(idef.id, true)
      end)
      card.rows[ii] = row
    end
    self.roleCards[ri] = card
  end

  y = y - roleCardH - 16

  ----------------------------------------------------------------------
  -- Section 3: Flask Craft Margins (3x3 grid: all 9 Forever flasks)
  ----------------------------------------------------------------------
  local flaskHdr = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  flaskHdr:SetPoint("TOPLEFT", 2, y)
  flaskHdr:SetText("|cff" .. T.hex.accent .. "FLASK CRAFT MARGINS|r  |cff" .. T.hex.dim .. "all 9 Forever flasks · current recipes · reagents at lowest AH price · profit = sale - 5% AH cut - reagents|r")
  y = y - 20

  local flaskCardH = 204
  self.flaskCards = {}
  local flaskRows = math.ceil(#Terminal.FLASKS / 3)
  for fi, fdef in ipairs(Terminal.FLASKS) do
    local col = (fi - 1) % 3
    local rowi = math.floor((fi - 1) / 3)
    local cxCard = col * (CARD_W + CARD_GAP)
    local card = makePanel(content, T.panelBg, T.border)
    card:SetSize(CARD_W, flaskCardH)
    card:SetPoint("TOPLEFT", cxCard, y - rowi * (flaskCardH + CARD_GAP))

    local fn = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fn:SetPoint("TOPLEFT", 12, -10)
    fn:SetText("|cff" .. T.hex.title .. fdef.name .. "|r")
    fn:SetWidth(CARD_W - 24)
    fn:SetJustifyH("LEFT")
    fn:SetWordWrap(false)
    card.titleFS = fn

    -- Clicking the flask name opens its detail chart in the docked Lookup panel.
    local hit = CreateFrame("Button", nil, card)
    hit:SetPoint("TOPLEFT", 4, -4)
    hit:SetPoint("TOPRIGHT", -4, -4)
    hit:SetHeight(24)
    hit:RegisterForClicks("LeftButtonUp")
    local hhl = hit:CreateTexture(nil, "HIGHLIGHT")
    hhl:SetAllPoints(hit)
    hhl:SetColorTexture(1, 1, 1, 0.05)
    hit:SetScript("OnClick", function() self:SelectItem(fdef.id, true) end)
    card.headerBtn = hit

    card.brkRows = {}
    for bi = 1, #fdef.recipe do
      local by = -30 - (bi - 1) * 16
      local left = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      left:SetPoint("TOPLEFT", 12, by)
      left:SetWidth(134)
      left:SetJustifyH("LEFT")
      left:SetWordWrap(false)

      local mid = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      mid:SetPoint("TOPLEFT", 148, by)
      mid:SetWidth(76)
      mid:SetJustifyH("RIGHT")

      local right = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      right:SetPoint("TOPRIGHT", -12, by)
      right:SetWidth(72)
      right:SetJustifyH("RIGHT")

      card.brkRows[bi] = { left = left, mid = mid, right = right }
    end

    local fdiv = card:CreateTexture(nil, "BORDER")
    fdiv:SetColorTexture(T.chipBorder[1], T.chipBorder[2], T.chipBorder[3], 1)
    fdiv:SetPoint("TOPLEFT", 12, -98)
    fdiv:SetPoint("TOPRIGHT", -12, -98)
    fdiv:SetHeight(1)

    local function summaryLine(label, ly)
      local l = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      l:SetPoint("TOPLEFT", 12, ly)
      l:SetText("|cff" .. T.hex.muted .. label .. "|r")
      local v = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      v:SetPoint("TOPRIGHT", -12, ly)
      v:SetJustifyH("RIGHT")
      return v
    end
    card.costFS = summaryLine("Reagent cost", -106)
    card.saleFS = summaryLine("AH lowest sale", -124)
    card.netFS  = summaryLine("After 5% AH cut", -142)

    local pBox = makePanel(card, T.flatBg, T.flatBorder)
    pBox:SetPoint("BOTTOMLEFT", 10, 10)
    pBox:SetPoint("BOTTOMRIGHT", -10, 10)
    pBox:SetHeight(28)
    local pLbl = pBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pLbl:SetPoint("LEFT", 10, 0)
    pLbl:SetText("Profit / flask")
    local pVal = pBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    pVal:SetPoint("RIGHT", -10, 0)
    pVal:SetJustifyH("RIGHT")
    card.profitBox, card.profitLbl, card.profitVal = pBox, pLbl, pVal
    card.def = fdef
    self.flaskCards[fi] = card
  end

  y = y - flaskRows * flaskCardH - (flaskRows - 1) * CARD_GAP - 10

  local extrasFS = content:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  extrasFS:SetPoint("TOPLEFT", 2, y)
  extrasFS:SetWidth(CW - 4)
  extrasFS:SetJustifyH("LEFT")
  self.extrasFS = extrasFS

  content:SetHeight(abs(y) + 28)
  applyScroll(0)
  f:Hide()
  return f
end

------------------------------------------------------------------------
-- Rendering / data binding
------------------------------------------------------------------------
function Terminal:SetMode(mode)
  self.mode = mode or "24h"
  if self.frame and self.frame:IsShown() then
    self:Update()
  end
end

function Terminal:Update()
  if not (self.frame and self.frame:IsShown()) then return end
  local T = CT.THEME
  local feed = CT:Feed()
  local mode = self.mode or "24h"
  local hasPre = Terminal.HasPreHotfix()
  if mode == "pre" and not hasPre then
    mode = "24h"
    self.mode = mode
  end

  -- Header snapshot timestamp
  if feed and feed.updated then
    self.snapTime:SetText("|cff" .. T.hex.title .. CT.NoRepeatZone(CT.MelStamp(feed.updated)) .. "|r")
  else
    self.snapTime:SetText("|cff" .. T.hex.dim .. "No feed loaded|r")
  end

  for _, b in ipairs(self.chips or {}) do
    local enabled = (b.key ~= "pre") or hasPre
    paintChip(b, b.key == mode, enabled, b.key == "pre")
  end

  -- 1. Herb table
  local herbStats = {}
  local maxUnits = 1
  local sampleBaseT, samplePrevT
  for i, hdef in ipairs(Terminal.HERBS) do
    local s = Terminal.ComputeItemStats(hdef.id, mode, hdef.name)
    herbStats[i] = s
    if s.units and s.units > maxUnits then maxUnits = s.units end
    sampleBaseT = sampleBaseT or s.baseT
    samplePrevT = samplePrevT or s.prevT
  end

  if sampleBaseT then
    self.baseInfo:SetText("|cff" .. T.hex.dim .. "Comparing against " .. CT.NoRepeatZone(CT.MelStamp(sampleBaseT)) .. "|r")
  else
    self.baseInfo:SetText("|cff" .. T.hex.dim .. "Waiting for feed history|r")
  end

  for i, row in ipairs(self.herbRows or {}) do
    local s = herbStats[i]
    row.stats = s
    local icon = CT:ItemIcon(s.id)
    row.icon:SetTexture(icon or CT.ICON_PLACEHOLDER)
    row.nameFS:SetText("|cff" .. T.hex.text .. s.name .. "|r")
    row.priceFS:SetText(CT.TerminalMoney(s.price))
    paintBadge(row.prevBadge, s.chgPrev)
    paintBadge(row.baseBadge, s.chgBase)
    paintBadge(row.supBadge, s.chgUnits)

    local dir = Terminal.Direction(s.chgBase)
    local scol = dir == "up" and T.up or (dir == "down" and T.down or T.flat)
    row.spark:SetSeries(s.series, {
      color = scol,
      yMinFloorPct = 0.1,
      hotfixT = Terminal.HOTFIX_TIME,
      endDot = true,
    })

    if s.listings ~= nil then
      row.listFS:SetText("|cff" .. T.hex.dim .. CT.FormatCount(s.listings) .. " listings|r")
    else
      row.listFS:SetText("|cff" .. T.hex.dim .. "-|r")
    end
    row.unitFS:SetText("|cff" .. T.hex.text .. CT.FormatCount(s.units) .. "|r")
    local frac = (s.units and maxUnits > 0) and max(0.02, min(1, s.units / maxUnits)) or 0
    if frac > 0 then
      row.depthBar:Show()
      row.depthBar:SetWidth(max(2, floor(row.depthMaxW * frac + 0.5)))
    else
      row.depthBar:Hide()
    end
  end

  -- 2. Role consumables
  for ri, card in ipairs(self.roleCards or {}) do
    for ii, row in ipairs(card.rows or {}) do
      local s = Terminal.ComputeItemStats(row.def.id, mode, row.def.name)
      row.stats = s
      row.nameFS:SetText("|cff" .. T.hex.text .. s.name .. "|r")
      row.priceFS:SetText(CT.TerminalMoney(s.price))
      paintBadge(row.baseBadge, s.chgBase)
      local dir = Terminal.Direction(s.chgBase)
      local scol = dir == "up" and T.up or (dir == "down" and T.down or T.flat)
      row.spark:SetSeries(s.series, {
        color = scol,
        yMinFloorPct = 0.1,
        hotfixT = Terminal.HOTFIX_TIME,
        endDot = true,
      })
      row.qtyFS:SetText("|cff" .. T.hex.text .. CT.FormatCount(s.units) .. "|r")
    end
  end

  -- 3. Flask craft margins
  for _, card in ipairs(self.flaskCards or {}) do
    local m = Terminal.ComputeFlaskMargin(card.def)
    card.margin = m
    for bi, brow in ipairs(card.brkRows) do
      local b = m.breakdown[bi]
      if b then
        brow.left:SetText("|cff" .. T.hex.muted .. b.qty .. "x " .. b.name .. "|r")
        brow.mid:SetText(b.unit and ("|cff" .. T.hex.dim .. CT.PlainMoney(b.unit) .. " ea|r") or "|cff6f7a8a–|r")
        brow.right:SetText(b.total and ("|cff" .. T.hex.muted .. CT.PlainMoney(b.total) .. "|r") or "|cff6f7a8a–|r")
      end
    end
    card.costFS:SetText(CT.TerminalMoney(m.cost))
    card.saleFS:SetText(CT.TerminalMoney(m.sale))
    card.netFS:SetText(CT.TerminalMoney(m.netSale))
    local up = m.profit and m.profit > 0
    local pbg = m.profit == nil and T.flatBg or (up and T.upBg or T.downBg)
    local pbd = m.profit == nil and T.flatBorder or (up and T.upBorder or T.downBorder)
    local phex = m.profit == nil and T.hex.flat or (up and T.hex.up or T.hex.down)
    if card.profitBox.SetBackdropColor then
      card.profitBox:SetBackdropColor(pbg[1], pbg[2], pbg[3], 1)
      card.profitBox:SetBackdropBorderColor(pbd[1], pbd[2], pbd[3], 1)
    end
    card.profitLbl:SetText("|cff" .. phex .. "Profit / flask|r")
    if m.profit ~= nil then
      local sign = m.profit > 0 and "+" or (m.profit < 0 and "-" or "")
      local mStr = m.marginPct and (" (" .. Terminal.FormatPct(m.marginPct) .. ")") or ""
      card.profitVal:SetText("|cff" .. phex .. sign .. CT.PlainMoney(abs(m.profit)) .. mStr .. "|r")
    else
      card.profitVal:SetText("|cff" .. T.hex.dim .. "No AH data yet|r")
    end
  end

  -- Footer reagent extras
  local bits = {}
  for _, ex in ipairs(Terminal.EXTRAS) do
    local entry = CT:AnyFeedEntry(ex.id)
    local pStr = entry and CT.PlainMoney(entry.min) or "–"
    local uStr = entry and (CT.FormatCount(entry.qty) .. " units") or "–"
    bits[#bits + 1] = ex.name .. " |cff" .. T.hex.text .. pStr .. "|r · " .. uStr
  end
  self.extrasFS:SetText("|cff" .. T.hex.muted .. "Reagent extras:  " .. table.concat(bits, "    |    ") .. "|r")

  if self.applyScroll then self.applyScroll(self.scrollOffset or 0) end
end

function Terminal:Open()
  self:Create()
  self.frame:Show()
  if self.frame.Raise then self.frame:Raise() end
  self:Update()
end

function Terminal:PaintSelection()
  local T = CT.THEME
  local sel = self.selectedID
  for _, row in ipairs(self.herbRows or {}) do
    if row.bg then
      local c = (sel and row.def.id == sel) and T.rowSelectedBg or row.baseBg
      row.bg:SetColorTexture(c[1], c[2], c[3], 1)
    end
  end
  for _, card in ipairs(self.roleCards or {}) do
    for _, row in ipairs(card.rows or {}) do
      if row.bg then
        local c = (sel and row.def.id == sel) and T.rowSelectedBg or row.baseBg
        row.bg:SetColorTexture(c[1], c[2], c[3], 1)
      end
    end
  end
  for _, card in ipairs(self.flaskCards or {}) do
    if card.SetBackdropBorderColor then
      local c = (sel and card.def.id == sel) and T.accent or T.border
      card:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
  end
end

function Terminal:ClearSelection()
  self.selectedID = nil
  self:PaintSelection()
end

function Terminal:SelectItem(id, isCraft)
  self.selectedID = id
  self:PaintSelection()
  if not (ns.Lookup and ns.Lookup.ShowDocked) then return end
  -- Keep both Terminal and the docked detail panel inside the screen horizontally.
  if self.frame and self.frame.GetRight and self.frame.GetLeft and UIParent and UIParent.GetWidth then
    local uiW = UIParent:GetWidth()
    local right = self.frame:GetRight()
    local left = self.frame:GetLeft()
    local top = self.frame.GetTop and self.frame:GetTop()
    local lookupW = 560
    if uiW and right and left and top and (right + 6 + lookupW) > (uiW - 8) then
      local shift = (right + 6 + lookupW) - (uiW - 8)
      local newLeft = max(8, left - shift)
      self.frame:ClearAllPoints()
      self.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", newLeft, top)
    end
  end
  ns.Lookup:ShowDocked(id, self.frame, isCraft)
end

function Terminal:Toggle()
  if self.frame and self.frame:IsShown() then
    self.frame:Hide()
    self:ClearSelection()
    if ns.Lookup and ns.Lookup.HideIfDocked then ns.Lookup:HideIfDocked(self.frame) end
  else
    self:Open()
  end
end

function Terminal:OnDataChanged()
  if self.frame and self.frame:IsShown() then
    self:Update()
  end
end
