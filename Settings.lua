-- CommodityTicker settings window (/commodity settings, or right-click a ticker).
-- 3.0.1: reworked in the dark slate/obsidian Trading Terminal theme with clean cards
-- and concise labels (no Blizzard red chrome, no clipped or verbose text).
local _, ns = ...
local CT = ns.CT

local S = { rows = {}, tabs = {}, scroll = 0, filter = "" }
ns.Settings = S
CT.Settings = S

local format, max, min, floor = string.format, math.max, math.min, math.floor
local ROWS = 13
local W, H = 620, 560

local function text(parent, font, str)
  local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  t:SetJustifyH("LEFT")
  if str then t:SetText(str) end
  return t
end

local function cfg() return CT:BarCfg(S.bar or 1) end
local NEXT_MODE = { scroll = "rotate", rotate = "list", list = "scroll" }

local SOURCE_CLEAN = {
  highLevel  = "High-level farmable items",
  gatherable = "Gatherable by your professions",
}

local function shortTag(row)
  if row.tag then return row.tag end
  local n = tostring(row.note or "")
  if n == "added by you" then return "Custom" end
  if n == "high-level farmable" then return "High-lvl" end
  local prof, skill = n:match("^(%a+)%s+%a+%s+(%d+)")
  if prof and skill then
    local p = prof == "Herbalism" and "Herb" or (prof == "Enchanting" and "Ench" or (prof == "Leatherworking" and "LW" or (prof == "Blacksmithing" and "BS" or (prof == "Engineering" and "Eng" or prof))))
    return p .. " " .. skill
  end
  local uprof = n:match("^(%a+):")
  if uprof then
    return uprof == "Herbalism" and "Herb" or uprof
  end
  return n
end

------------------------------------------------------------------------
function S:Create()
  if self.frame then return self.frame end
  local T = CT.THEME
  local f = CreateFrame("Frame", "CommodityTickerSettingsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  self.frame = f
  f:SetSize(W, H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(s) s:StartMoving() end)
  f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing() end)
  CT.StyleOpaqueWindow(f, { bg = T.pageBg, border = T.border })
  if UISpecialFrames then tinsert(UISpecialFrames, "CommodityTickerSettingsFrame") end

  -- Header strip matching Terminal
  local logo = CT.MakePanel(f, T.btnActiveBg, T.btnActiveBd)
  logo:SetSize(24, 24)
  logo:SetPoint("TOPLEFT", 14, -12)
  local logoTxt = logo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  logoTxt:SetPoint("CENTER")
  logoTxt:SetText("|cff" .. T.hex.accent .. "CT|r")

  local title = text(f, "GameFontNormalLarge", "|cff" .. T.hex.title .. "CommodityTicker|r  |cff" .. T.hex.accent .. "/ settings|r")
  title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
  local ver = text(f, "GameFontDisableSmall", "|cff" .. T.hex.dim .. "v" .. CT.VERSION .. "|r")
  ver:SetPoint("LEFT", title, "RIGHT", 8, -1)

  local close = CT.MakeCloseButton(f, function() f:Hide() end)
  close:SetPoint("TOPRIGHT", -12, -13)

  self.farmBtn = CT.MakeButton(f, "Best farm", 78, 22, {
    onClick = function() if ns.Farm then ns.Farm:Open() end end,
  })
  self.farmBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
  self.farmBtn:HookScript("OnEnter", function(b)
    GameTooltip:SetOwner(b, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Best farm right now")
    GameTooltip:AddLine("Ranks gatherable commodities by price x sell speed.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
  end)
  self.farmBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

  self.termBtn = CT.MakeButton(f, "Terminal", 74, 22, {
    onClick = function() if ns.Terminal then ns.Terminal:Open() end end,
  })
  self.termBtn:SetPoint("RIGHT", self.farmBtn, "LEFT", -6, 0)

  local hdiv = f:CreateTexture(nil, "ARTWORK")
  hdiv:SetColorTexture(T.border[1], T.border[2], T.border[3], 1)
  hdiv:SetPoint("TOPLEFT", 12, -44)
  hdiv:SetPoint("TOPRIGHT", -12, -44)
  hdiv:SetHeight(1)

  ----------------------------------------------------------------------
  -- Top card: Ticker switcher & name
  ----------------------------------------------------------------------
  local barCard = CT.MakePanel(f, T.panelBg, T.border)
  barCard:SetPoint("TOPLEFT", 12, -52)
  barCard:SetPoint("TOPRIGHT", -12, -52)
  barCard:SetHeight(64)

  for i = 1, CT.MAX_BARS do
    local t = CT.MakeButton(barCard, "", 104, 22, {
      onClick = function() S:Select(i) end,
    })
    t:SetPoint("TOPLEFT", 10 + (i - 1) * 108, -8)
    self.tabs[i] = t
  end
  self.newBtn = CT.MakeButton(barCard, "+ New ticker", 96, 22, {
    onClick = function()
      local i, err = CT:CreateBar(nil, { highLevel = false, gatherable = true })
      if i then S:Select(i) else CT.Print("can't create a ticker: " .. err) end
    end,
  })
  self.newBtn:SetPoint("TOPRIGHT", -10, -8)

  local nl = text(barCard, "GameFontDisableSmall", "|cff" .. T.hex.muted .. "Name|r")
  nl:SetPoint("BOTTOMLEFT", 12, 11)
  local nb = CT.MakeInputBox(barCard, "CommodityTickerSettingsName", 160, 20)
  nb:SetPoint("LEFT", nl, "RIGHT", 8, 0)
  nb:SetMaxLetters(24)
  nb:SetScript("OnEnterPressed", function(b) CT:RenameBar(S.bar, b:GetText()); b:ClearFocus(); S:Update() end)
  nb:SetScript("OnEscapePressed", function(b) b:ClearFocus(); S:Update() end)
  self.nameBox = nb

  self.renameBtn = CT.MakeButton(barCard, "Rename", 66, 20, {
    onClick = function() CT:RenameBar(S.bar, nb:GetText()); nb:ClearFocus(); S:Update() end,
  })
  self.renameBtn:SetPoint("LEFT", nb, "RIGHT", 6, 0)

  self.deleteBtn = CT.MakeButton(barCard, "Delete ticker", 92, 20, {
    variant = "danger",
    onClick = function()
      local ok, err = CT:DeleteBar(S.bar)
      if not ok then CT.Print(err) end
      S:Select(max(1, S.bar - 1))
    end,
  })
  self.deleteBtn:SetPoint("LEFT", self.renameBtn, "RIGHT", 6, 0)

  ----------------------------------------------------------------------
  -- Left column: Look card + General card
  ----------------------------------------------------------------------
  local lookCard = CT.MakePanel(f, T.panelBg, T.border)
  lookCard:SetPoint("TOPLEFT", 12, -126)
  lookCard:SetSize(234, 344)

  local lookHdr = text(lookCard, "GameFontNormalSmall", "|cff" .. T.hex.accent .. "LOOK|r")
  lookHdr:SetPoint("TOPLEFT", 12, -10)

  self.shownCB = CT.MakeCheckBox(lookCard, "Show this ticker", function(v) cfg().shown = v; CT:Refresh() end)
  self.shownCB:SetPoint("TOPLEFT", 12, -30)

  self.dragCB = CT.MakeCheckBox(lookCard, "Unlocked dragging", function(v) cfg().locked = not v; CT:Refresh() end)
  self.dragCB:SetPoint("TOPLEFT", 12, -52)

  self.modeBtn = CT.MakeButton(lookCard, "Mode: scroll", 112, 22, {
    onClick = function()
      local c = cfg(); c.mode = NEXT_MODE[c.mode] or "scroll"; CT:Refresh(); S:Update()
    end,
  })
  self.modeBtn:SetPoint("TOPLEFT", 12, -78)

  self.width = CT.MakeSlider(lookCard, "Width", 150, 2000, 10, "%d px", function(v)
    if S.updating then return end
    local c = cfg(); c[CT.WidthKey(c)] = v; CT:Refresh()
  end, 208)
  self.width:SetPoint("TOPLEFT", 12, -124)

  self.scale = CT.MakeSlider(lookCard, "Scale", 0.5, 2, 0.05, "%.2f", function(v)
    if S.updating then return end
    cfg().scale = v; CT:Refresh()
  end, 208)
  self.scale:SetPoint("TOPLEFT", 12, -162)

  self.speed = CT.MakeSlider(lookCard, "Scroll speed", 5, 200, 5, "%d px/s", function(v)
    if S.updating then return end
    cfg().speed = v; CT:Refresh()
  end, 208)
  self.speed:SetPoint("TOPLEFT", 12, -200)

  self.rowsSl = CT.MakeSlider(lookCard, "List rows", 3, 30, 1, "%d", function(v)
    if S.updating then return end
    cfg().listRows = v; CT:Refresh()
  end, 208)
  self.rowsSl:SetPoint("TOPLEFT", 12, -238)

  self.tickerGraphCB = CT.MakeCheckBox(lookCard, "Show mini graph", function(v)
    if S.updating then return end
    cfg().tickerGraph = v and true or false
    CT:Refresh()
  end)
  self.tickerGraphCB:SetPoint("TOPLEFT", 12, -234)

  self.colTitle = text(lookCard, "GameFontDisableSmall", "|cff" .. T.hex.muted .. "Columns|r")
  self.colTitle:SetPoint("TOPLEFT", 12, -258)
  self.colCB = {}
  local colRows = { { "icon", "spark", "price", "trend" }, { "bag", "bank", "value" } }
  local colY = { -274, -296 }
  local colW = 54
  for ri, keys in ipairs(colRows) do
    for ci, key in ipairs(keys) do
      local cb = CT.MakeCheckBox(lookCard, CT.LIST_COL_LABELS[key], function(v)
        if S.updating then return end
        CT.EnsureListCols(cfg())
        cfg().listCols[key] = v and true or false
        CT:Refresh()
      end, 14)
      cb:SetPoint("TOPLEFT", 12 + (ci - 1) * colW, colY[ri])
      self.colCB[key] = cb
    end
  end

  self.resetBtn = CT.MakeButton(lookCard, "Reset position", 112, 22, {
    onClick = function() local c = cfg(); c.point = CT.DefaultBarPoint(S.bar); c.shown = true; CT:Refresh(); S:Update() end,
  })
  self.resetBtn:SetPoint("BOTTOMLEFT", 12, 10)

  -- General card (bottom-left)
  local genCard = CT.MakePanel(f, T.panelBg, T.border)
  genCard:SetPoint("TOPLEFT", lookCard, "BOTTOMLEFT", 0, -8)
  genCard:SetSize(234, 62)

  self.autoCB = CT.MakeCheckBox(genCard, "Use Auctionator prices", function(v)
    if S.updating then return end
    CT:SetUseAuctionator(v and true or false)
  end)
  self.autoCB:SetPoint("TOPLEFT", 12, -10)

  self.shareCB = CT.MakeCheckBox(genCard, "Share prices with guild", function(v)
    if S.updating then return end
    CT.db.settings.sharePrices = v and true or false
    if not v then CT.shareQueue = {} end
  end)
  self.shareCB:SetPoint("TOPLEFT", 12, -34)

  ----------------------------------------------------------------------
  -- Right column: Items card
  ----------------------------------------------------------------------
  local itemsCard = CT.MakePanel(f, T.panelBg, T.border)
  itemsCard:SetPoint("TOPLEFT", lookCard, "TOPRIGHT", 10, 0)
  itemsCard:SetPoint("BOTTOMRIGHT", -12, 26)

  local itemsHdr = text(itemsCard, "GameFontNormalSmall", "|cff" .. T.hex.accent .. "ITEMS|r")
  itemsHdr:SetPoint("TOPLEFT", 12, -10)

  local sb = CT.MakeInputBox(itemsCard, "CommodityTickerSettingsSearch", 174, 20)
  sb:SetPoint("TOPRIGHT", -36, -8)
  sb:SetMaxLetters(40)
  self.searchBox = sb
  self.searchHint = text(itemsCard, "GameFontDisableSmall", "|cff" .. T.hex.dim .. "Search items...|r")
  self.searchHint:SetPoint("LEFT", sb, "LEFT", 7, 0)
  self.clearBtn = CT.MakeButton(itemsCard, "x", 20, 20, {
    onClick = function() S:ClearSearch() end,
  })
  self.clearBtn:SetPoint("LEFT", sb, "RIGHT", 4, 0)
  sb:SetScript("OnTextChanged", function(b) S:SetFilter(b:GetText()) end)
  sb:SetScript("OnEscapePressed", function(b)
    if (b:GetText() or "") ~= "" then b:SetText("") end
    b:ClearFocus()
    S:SetFilter("")
  end)
  sb:SetScript("OnEnterPressed", function(b) b:ClearFocus() end)
  sb:HookScript("OnEditFocusGained", function() S:UpdateSearchHint() end)
  sb:HookScript("OnEditFocusLost", function() S:UpdateSearchHint() end)
  f:SetScript("OnHide", function() S:ResetSearch() end)
  if CT.TrackDockWindow then CT.TrackDockWindow(f) end -- close Lookup/Farm docked to Settings
  self:UpdateSearchHint()

  self.srcCB = {}
  local sy = -34
  for _, key in ipairs({ "highLevel", "gatherable" }) do
    local cb = CT.MakeCheckBox(itemsCard, SOURCE_CLEAN[key], function(v) CT:SetSource(S.bar, key, v); S:Update() end)
    cb:SetPoint("TOPLEFT", 12, sy)
    cb:HookScript("OnEnter", function(b)
      GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
      GameTooltip:AddLine(SOURCE_CLEAN[key])
      if key == "highLevel" then
        GameTooltip:AddLine("Endgame herbs, Thorium and Dark Iron ore, Arcane Crystal, elementals, essences, Righteous Orb, power crystals, Rugged and Devilsaur Leather, Runecloth, Felcloth.", 0.85, 0.85, 0.85, true)
      else
        GameTooltip:AddLine("Everything you can gather right now with your Herbalism, Mining or Skinning skill.", 0.85, 0.85, 0.85, true)
      end
      GameTooltip:Show()
    end)
    cb:HookScript("OnLeave", function() GameTooltip:Hide() end)
    self.srcCB[key] = cb
    sy = sy - 20
  end

  self.profText = text(itemsCard, "GameFontDisableSmall")
  self.profText:SetPoint("TOPLEFT", 12, sy - 2)
  self.profText:SetPoint("RIGHT", itemsCard, "RIGHT", -12, 0)
  self.profText:SetWordWrap(false)

  local list = CT.MakePanel(itemsCard, T.pageBg, T.border)
  list:SetPoint("TOPLEFT", 10, sy - 20)
  list:SetPoint("RIGHT", itemsCard, "RIGHT", -10, 0)
  list:SetHeight(ROWS * 18 + 8)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta) S:Scroll(-delta * 3) end)
  self.list = list

  for r = 1, ROWS do
    local cb = CT.MakeCheckBox(list, "", function(v) S:Toggle(r, v) end, 14)
    cb:SetPoint("TOPLEFT", 6, -5 - (r - 1) * 18)
    cb.label:SetWidth(302)
    cb.label:SetWordWrap(false)
    self.rows[r] = cb
  end

  self.up = CT.MakeButton(itemsCard, "Up", 44, 20, { onClick = function() S:Scroll(-ROWS) end })
  self.up:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -6)
  self.down = CT.MakeButton(itemsCard, "Down", 50, 20, { onClick = function() S:Scroll(ROWS) end })
  self.down:SetPoint("LEFT", self.up, "RIGHT", 4, 0)
  self.pageText = text(itemsCard, "GameFontDisableSmall")
  self.pageText:SetPoint("LEFT", self.down, "RIGHT", 8, 0)

  local ab = CT.MakeInputBox(itemsCard, "CommodityTickerSettingsAdd", 216, 20)
  ab:SetPoint("TOPLEFT", self.up, "BOTTOMLEFT", 0, -6)
  ab:SetScript("OnEnterPressed", function(b) S:AddTyped(); b:ClearFocus() end)
  ab:SetScript("OnEscapePressed", function(b) b:ClearFocus() end)
  self.addBox = ab

  self.addBtn = CT.MakeButton(itemsCard, "Add commodity", 106, 20, { onClick = function() S:AddTyped() end })
  self.addBtn:SetPoint("LEFT", ab, "RIGHT", 6, 0)

  self.status = text(f, "GameFontHighlightSmall")
  self.status:SetPoint("BOTTOMLEFT", 14, 8)
  self.status:SetWidth(W - 28)

  local function onInsert(link)
    if ab:IsShown() and ab.HasFocus and ab:HasFocus() and type(link) == "string" then ab:SetText(link) end
  end
  if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", onInsert)
  elseif ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", onInsert) end

  f:Hide()
  return f
end

function S:Open(i)
  self:Create()
  CT:UpdateProfessions(true)
  self.frame:Show()
  if self.frame.Raise then self.frame:Raise() end
  self:Select(i or CT:TargetBar())
  CT:ScheduleAuctionatorImport("settings")
end

function S:Select(i)
  self.bar = max(1, min(CT:NumBars(), i or 1))
  CT:SetTargetBar(self.bar)
  self.scroll = 0
  self.status:SetText("")
  self:Update()
end

function S:AddTyped()
  local txt = self.addBox:GetText()
  if not txt or txt:match("^%s*$") then return end
  local ok, err = CT:AddToTicker(txt, self.bar)
  if ok then
    self.addBox:SetText("")
    self.status:SetText("|cff4be08eAdded to " .. CT:BarName(self.bar) .. ".|r")
  else
    self.status:SetText("|cffff6b7a" .. tostring(err) .. "|r")
  end
  self:Update()
end

function S:Toggle(r, on)
  local row = self.shown and self.shown[r]
  if not row then return end
  if row.unverified and on then
    self.status:SetText("|cfff0c36a" .. row.name .. " added.|r")
  else
    self.status:SetText("")
  end
  CT:SetOnBar(row.id, self.bar, on)
  self:Update()
end

function S:UpdateSearchHint()
  if not self.searchHint or not self.searchBox then return end
  local txt = self.searchBox:GetText() or ""
  local focused = self.searchBox.HasFocus and self.searchBox:HasFocus()
  if txt == "" and not focused then self.searchHint:Show() else self.searchHint:Hide() end
  if self.clearBtn then
    if txt ~= "" then self.clearBtn:Show() else self.clearBtn:Hide() end
  end
end

function S:SetFilter(txt)
  local f = tostring(txt or ""):match("^%s*(.-)%s*$"):lower()
  if f ~= (self.filter or "") then
    self.filter = f
    self.scroll = 0
  end
  self:UpdateSearchHint()
  if self.allItems then
    self.items = self:Filtered(self.allItems)
    self.scroll = max(0, min(self.scroll, max(0, #self.items - ROWS)))
    self:UpdateRows()
  end
end

function S:ClearSearch()
  self.filter = ""
  self.scroll = 0
  if self.searchBox then
    self.searchBox:SetText("")
    self.searchBox:ClearFocus()
  end
  self:SetFilter("")
end

function S:ResetSearch()
  self.filter = ""
  self.scroll = 0
  if self.searchBox then
    self.searchBox:SetText("")
    self.searchBox:ClearFocus()
  end
  self:UpdateSearchHint()
end

function S:Filtered(all)
  local f = self.filter or ""
  if f == "" then return all end
  local out = {}
  for _, row in ipairs(all) do
    if tostring(row.name or ""):lower():find(f, 1, true) then out[#out + 1] = row end
  end
  return out
end

function S:Scroll(delta)
  local n = #(self.items or {})
  self.scroll = max(0, min(max(0, n - ROWS), self.scroll + delta))
  self:UpdateRows()
end

function S:UpdateRows()
  local T = CT.THEME
  local items = self.items or {}
  self.shown = {}
  for r = 1, ROWS do
    local row = items[self.scroll + r]
    local cb = self.rows[r]
    if row then
      self.shown[r] = row
      cb:Show(); cb.label:Show()
      cb:SetChecked(row.on)
      local col = row.unverified and ("|cff" .. T.hex.pre) or (row.on and ("|cff" .. T.hex.text) or ("|cff" .. T.hex.muted))
      local tag = shortTag(row)
      local rem = (row.removed and not row.on) and " · hidden" or ""
      cb.label:SetText(format("%s%s|r  |cff%s%s%s|r", col, row.name, T.hex.dim, tag, rem))
    else
      cb:Hide(); cb.label:Hide()
    end
  end
  local n = #items
  local searching = (self.filter or "") ~= ""
  if n == 0 then
    self.pageText:SetText("|cff" .. T.hex.dim .. (searching and "no matches" or "none") .. "|r")
  else
    self.pageText:SetText("|cff" .. T.hex.muted .. format(searching and "%d-%d of %d matching" or "%d-%d of %d", min(n, self.scroll + 1), min(n, self.scroll + ROWS), n) .. "|r")
  end
end

function S:Update()
  if not self.frame or not self.frame:IsShown() then return end
  local T = CT.THEME
  local n = CT:NumBars()
  if (self.bar or 1) > n then self.bar = n end
  local c = cfg()
  self.updating = true
  for i, t in ipairs(self.tabs) do
    if i <= n then
      t:Show()
      t:SetText(i .. " " .. CT:BarName(i))
      t:SetVariant(i == self.bar and "active" or "default")
    else
      t:Hide()
    end
  end
  if n >= CT.MAX_BARS then self.newBtn:Disable() else self.newBtn:Enable() end
  if self.bar == 1 then self.deleteBtn:Disable() else self.deleteBtn:Enable() end
  if not (self.nameBox.HasFocus and self.nameBox:HasFocus()) then self.nameBox:SetText(CT:BarName(self.bar)) end
  self.shownCB:SetChecked(c.shown and true or false)
  self.dragCB:SetChecked(not c.locked)
  if self.shareCB then self.shareCB:SetChecked(CT.db.settings.sharePrices ~= false) end
  if self.autoCB then self.autoCB:SetChecked(CT:UseAuctionator()) end
  local mode = NEXT_MODE[c.mode] and c.mode or "scroll"
  self.modeBtn:SetText("Mode: " .. mode)
  self.rowsSl:SetValue(c.listRows or 8)
  local listMode = mode == "list"
  if listMode then
    self.rowsSl:Show(); self.rowsSl.title:Show(); self.rowsSl.valueText:Show()
  else
    self.rowsSl:Hide(); self.rowsSl.title:Hide(); self.rowsSl.valueText:Hide()
  end
  if self.tickerGraphCB then
    if listMode then
      self.tickerGraphCB:Hide(); self.tickerGraphCB.label:Hide()
    else
      self.tickerGraphCB:Show(); self.tickerGraphCB.label:Show()
      self.tickerGraphCB:SetChecked(c.tickerGraph ~= false)
    end
  end
  CT.EnsureListCols(c)
  if self.colCB then
    if listMode then
      self.colTitle:Show()
      for key, cb in pairs(self.colCB) do
        cb:Show(); cb.label:Show(); cb:SetChecked(c.listCols[key] and true or false)
      end
    else
      self.colTitle:Hide()
      for _, cb in pairs(self.colCB) do cb:Hide(); cb.label:Hide() end
    end
  end
  self.width:SetValue(CT:EffectiveWidth(self.bar))
  self.scale:SetValue(c.scale)
  self.speed:SetValue(c.speed)
  for key, cb in pairs(self.srcCB) do cb:SetChecked(c.sources and c.sources[key] and true or false) end
  self.profText:SetText("|cff" .. T.hex.muted .. CT:GatherSummary() .. "|r")
  self.updating = false
  self.allItems = CT:Candidates(self.bar)
  self.items = self:Filtered(self.allItems)
  self.scroll = max(0, min(self.scroll, max(0, #self.items - ROWS)))
  self:UpdateRows()
end

-- keep the window in step with slash commands / Edit Mode
local baseRefresh = CT.Refresh
function CT:Refresh(...)
  baseRefresh(self, ...)
  if S.frame and S.frame:IsShown() and not S.inUpdate then
    S.inUpdate = true
    S:Update()
    S.inUpdate = false
  end
end
