-- CommodityTicker lookup / graph window: search a commodity by name, ID or
-- shift-click, see its best known price (live at the AH when allowed) and a
-- price-over-time graph of real observations. Commodities only.
-- 2.4.3: same compact info-bar look as the ticker — icon, a clear price + trend
-- row, wrapped meta, and quiet green buttons instead of the default red ones.
local _, ns = ...
local CT = ns.CT

local Lookup = {}
ns.Lookup = Lookup

local format, max = string.format, math.max
local W, H = 560, 430
local PAD = 14

local function paintBtn(b, on)
  if b and b.SetVariant then
    b:SetVariant(on and "active" or "default")
  end
end

local function button(parent, text, w)
  return CT.MakeButton(parent, text, w, 22)
end

local function setMarkFont(fs, size)
  if not fs or not fs.GetFont or not fs.SetFont then return end
  local path, _, flags = fs:GetFont()
  if type(path) ~= "string" or path == "" then path = "Fonts\\FRIZQT__.TTF" end
  fs:SetFont(path, size or 16, type(flags) == "string" and flags or "")
end

function Lookup:Create()
  if self.frame then return self.frame end
  local f = CreateFrame("Frame", "CommodityTickerLookupFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  self.frame = f
  f:SetSize(W, H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local T = CT.THEME
  CT.StyleOpaqueWindow(f, { bg = T.pageBg, border = T.border })
  tinsert(UISpecialFrames, "CommodityTickerLookupFrame") -- Escape closes it

  local logo = CT.MakePanel(f, T.btnActiveBg, T.btnActiveBd)
  logo:SetSize(20, 20)
  logo:SetPoint("TOPLEFT", PAD, -10)
  local ltxt = logo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  ltxt:SetPoint("CENTER")
  ltxt:SetText("|cff" .. T.hex.accent .. "CT|r")

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("LEFT", logo, "RIGHT", 7, 0)
  title:SetText("|cff" .. T.hex.title .. "CT Lookup|r  |cff" .. T.hex.accent .. "/ item detail|r")

  local close = CT.MakeCloseButton(f, function()
    f:Hide()
    if ns.Terminal and ns.Terminal.ClearSelection then ns.Terminal:ClearSelection() end
  end)
  close:SetPoint("TOPRIGHT", -10, -10)

  local termBtn = CT.MakeButton(f, "Terminal", 72, 20, {
    onClick = function() if ns.Terminal then ns.Terminal:Open() end end,
  })
  termBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
  self.termBtn = termBtn
  f.termBtn = termBtn

  local go = button(f, "Look up", 78)
  go:SetPoint("TOPRIGHT", -PAD, -36)
  go:SetScript("OnClick", function() CT:Lookup(self.box:GetText(), true); self.box:ClearFocus() end)

  local box = CT.MakeInputBox(f, "CommodityTickerLookupBox", nil, 22)
  box:SetPoint("TOPLEFT", PAD, -36)
  box:SetPoint("RIGHT", go, "LEFT", -8, 0)
  box:SetScript("OnEnterPressed", function(eb) CT:Lookup(eb:GetText(), true); eb:ClearFocus() end)
  box:SetScript("OnEscapePressed", function(eb) eb:ClearFocus() end)
  self.box = box

  local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", PAD, -60)
  hint:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  hint:SetJustifyH("LEFT")
  hint:SetWordWrap(true)
  hint:SetText("")
  hint:Hide() -- 3.0.2: helper line removed; the search box carries a placeholder instead
  self.hint = hint

  -- Placeholder inside the empty search box.
  local ph = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  ph:SetPoint("LEFT", box, "LEFT", 7, 0)
  ph:SetText("|cff" .. T.hex.dim .. "Item name, ID, or Shift-click...|r")
  self.placeholder = ph
  local function syncPlaceholder() if (box:GetText() or "") == "" then ph:Show() else ph:Hide() end end
  box:HookScript("OnTextChanged", syncPlaceholder)
  box:HookScript("OnShow", syncPlaceholder)
  syncPlaceholder()

  self.icon = f:CreateTexture(nil, "ARTWORK")
  self.icon:SetSize(28, 28)
  self.icon:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -12)

  self.name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  self.name:SetPoint("TOPLEFT", self.icon, "TOPRIGHT", 8, 2)
  self.name:SetPoint("RIGHT", f, "RIGHT", -80, 0)
  self.name:SetJustifyH("LEFT")
  self.name:SetWordWrap(false)

  self.idText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  self.idText:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, 0)
  self.idText:SetPoint("TOP", self.name, "TOP", 0, -4)
  self.idText:SetJustifyH("RIGHT")

  self.price = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  self.price:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -4)
  self.price:SetJustifyH("LEFT")

  self.trendMark = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  self.trendMark:SetPoint("LEFT", self.price, "RIGHT", 10, 0)
  setMarkFont(self.trendMark, CT.TREND_MARK_SIZE or 16)

  self.trendPct = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  self.trendPct:SetPoint("LEFT", self.price, "RIGHT", 10, 0)

  self.spread = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  self.spread:SetPoint("TOPLEFT", self.price, "BOTTOMLEFT", 0, -2)
  self.spread:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.spread:SetJustifyH("LEFT")
  self.spread:SetWordWrap(false)

  self.dayAvg = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  self.dayAvg:SetPoint("TOPLEFT", self.spread, "BOTTOMLEFT", 0, -2)
  self.dayAvg:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.dayAvg:SetJustifyH("LEFT")
  self.dayAvg:SetWordWrap(false)

  self.meta = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  self.meta:SetPoint("TOPLEFT", self.dayAvg, "BOTTOMLEFT", 0, -4)
  self.meta:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.meta:SetJustifyH("LEFT")
  self.meta:SetWordWrap(true)

  self.status = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  self.status:SetPoint("TOPLEFT", self.meta, "BOTTOMLEFT", 0, -8)
  self.status:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.status:SetJustifyH("LEFT")
  self.status:SetWordWrap(true)

  self.rangeBtns = {}
  local ranges = CT.GRAPH_RANGES
  local rangeGap, rangeH = 6, 20
  local rangeW = math.floor((W - PAD * 2 - rangeGap * (#ranges - 1)) / #ranges)
  local rangeRow = CreateFrame("Frame", nil, f)
  rangeRow:SetHeight(rangeH)
  -- Pin to the frame, not to the indented item-title column (that used to push 30d off the right edge).
  rangeRow:SetPoint("TOP", self.status, "BOTTOM", 0, -8)
  rangeRow:SetPoint("LEFT", f, "LEFT", PAD, 0)
  rangeRow:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.rangeRow = rangeRow
  f.rangeRow = rangeRow
  for i, days in ipairs(ranges) do
    local b = button(f, days .. "d", rangeW)
    b:SetHeight(rangeH)
    b.days = days
    if i == 1 then
      b:SetPoint("TOPLEFT", rangeRow, "TOPLEFT", 0, 0)
    else
      b:SetPoint("LEFT", self.rangeBtns[i - 1], "RIGHT", rangeGap, 0)
    end
    b:SetScript("OnClick", function()
      CT:SetGraphRange(days)
      self:PaintRange()
      self:Update()
    end)
    b:HookScript("OnLeave", function() self:PaintRange() end)
    self.rangeBtns[i] = b
  end
  f.rangeBtns = self.rangeBtns

  local btnW = math.floor((W - PAD * 2 - 16) / 3)
  self.trackBtn = button(f, "Track", btnW)
  self.trackBtn:SetPoint("BOTTOMLEFT", PAD, 12)
  self.trackBtn:SetScript("OnClick", function()
    local id = self.id
    if not id then return end
    if CT:IsTracked(id) then CT:Untrack(tostring(id)) else CT:Track(tostring(id)) end
    self:Update()
  end)
  self.tickerBtn = button(f, "Add to ticker", btnW)
  self.tickerBtn:SetPoint("LEFT", self.trackBtn, "RIGHT", 8, 0)
  self.tickerBtn:HookScript("OnEnter", function(b)
    GameTooltip:SetOwner(b, "ANCHOR_TOP")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("Ticker: " .. CT:BarName(CT:TargetBar()), 1, 1, 1)
    GameTooltip:AddLine("Pick another with /commodity bar <n> or in /commodity settings.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  self.tickerBtn:HookScript("OnLeave", function()
    GameTooltip:Hide()
  end)
  self.tickerBtn:SetScript("OnClick", function()
    local id = self.id
    if not id then return end
    if CT:OnTicker(id) then CT:RemoveFromTicker(tostring(id)) else CT:AddToTicker(tostring(id)) end
    self:Update()
  end)
  self.ahBtn = button(f, "Refresh price", btnW)
  self.ahBtn:SetPoint("LEFT", self.tickerBtn, "RIGHT", 8, 0)
  self.ahBtn:SetScript("OnClick", function() if self.id then CT:Lookup(tostring(self.id), true) end end)
  f.trackBtn, f.tickerBtn, f.ahBtn = self.trackBtn, self.tickerBtn, self.ahBtn

  -- Summary sits above the footer buttons so a wrapping line cannot cover them.
  self.summary = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  self.summary:SetPoint("BOTTOMLEFT", self.trackBtn, "TOPLEFT", 0, 8)
  self.summary:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.summary:SetJustifyH("LEFT")
  self.summary:SetWordWrap(true)
  f.summary = self.summary

  self.graph = ns.Graph.Create(f, W - PAD * 2, 132, false)
  self.graph:SetPoint("TOPLEFT", rangeRow, "BOTTOMLEFT", 0, -6)
  self.graph:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
  self.graph:SetPoint("BOTTOM", self.summary, "TOP", 0, 8)
  f.graph = self.graph

  -- Shift-clicking an item while the search box has focus puts it in the box.
  local function onInsert(link)
    if box:HasFocus() and type(link) == "string" then box:SetText(link) end
  end
  if ChatFrameUtil and ChatFrameUtil.InsertLink then
    hooksecurefunc(ChatFrameUtil, "InsertLink", onInsert)
  elseif ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", onInsert)
  end

  f.icon, f.idText, f.price = self.icon, self.idText, self.price
  f.trendMark, f.trendPct, f.meta = self.trendMark, self.trendPct, self.meta
  f.spread, f.dayAvg = self.spread, self.dayAvg
  f.hint, f.status, f.summary = self.hint, self.status, self.summary
  f:Hide()
  return f
end

function Lookup:PaintRange()
  local cur = CT:GraphRange()
  for _, b in ipairs(self.rangeBtns or {}) do
    paintBtn(b, b.days == cur)
  end
end


function Lookup:Undock()
  if not self.dockedTo then return end
  self.dockedTo = nil
  if self.frame then CT.UndockWindow(self.frame, { "CENTER", "CENTER", 0, 80 }) end
  if self.termBtn then self.termBtn:Show() end
end

-- 3.0.3: dock beside `host` (Terminal, Settings or Best Farm). The Terminal button is
-- hidden only while docked to the Terminal.
function Lookup:AnchorDocked(anchorFrame)
  if not (self.frame and anchorFrame) then return end
  self.dockedTo = anchorFrame
  CT.DockBeside(self.frame, anchorFrame)
  self:SyncTermBtn()
end

function Lookup:SyncTermBtn()
  if not self.termBtn then return end
  local host = self.frame and self.frame.ctDockHost
  if host and host == _G.CommodityTickerTerminalFrame then self.termBtn:Hide() else self.termBtn:Show() end
end

-- Auto-dock beside an open CommodityTicker window (Terminal / Settings / Best Farm),
-- or go back to the standalone centred position when none is open.
function Lookup:AutoDock()
  self:Create()
  local host = CT.AutoDock(self.frame, "lookup", { "CENTER", "CENTER", 0, 80 })
  self.dockedTo = host
  if not self.dockHooked then
    self.dockHooked = true
    self.frame:HookScript("OnShow", function() self:ReanchorDocked() end)
  end
  self:SyncTermBtn()
  return host
end

function Lookup:ReanchorDocked()
  local f = self.frame
  if f and f.ctDockHost and f.ctDockHost.IsShown and f.ctDockHost:IsShown() then
    self:AnchorDocked(f.ctDockHost)
  end
end

function Lookup:ShowDocked(id, anchorFrame, isCraft)
  self:Create()
  self.id = id
  self.isCraft = isCraft and true or false
  self.statusText = nil
  CT.TrackDockWindow(self.frame)
  if anchorFrame then self:AnchorDocked(anchorFrame) else self:AutoDock() end
  if not self.dockHooked then
    self.dockHooked = true
    self.frame:HookScript("OnShow", function() self:ReanchorDocked() end)
  end
  self.frame:Show()
  if anchorFrame then self:AnchorDocked(anchorFrame) else self:AutoDock() end
  if self.frame.Raise then self.frame:Raise() end
  self:Update()
  self:SyncTermBtn()
end

function Lookup:HideIfDocked(anchorFrame)
  local host = self.frame and self.frame.ctDockHost
  if (self.dockedTo or host) and (not anchorFrame or self.dockedTo == anchorFrame or host == anchorFrame) then
    self.dockedTo = nil
    if self.frame then
      CT.UndockWindow(self.frame)
      self.frame.ctDockedBefore = true
      if self.frame:IsShown() then self.frame:Hide() end
    end
    if self.termBtn then self.termBtn:Show() end
  end
end

function Lookup:Open()
  self:Create()
  self:AutoDock()
  self.frame:Show()
  self:AutoDock()
  if self.frame.Raise then self.frame:Raise() end
  if not self.id then self:ShowEmpty() end
  self.box:SetFocus()
  CT:ScheduleAuctionatorImport("lookup")
end

function Lookup:ShowHead(hasItem)
  if hasItem then
    self.icon:Show()
    self.idText:Show()
    self.name:ClearAllPoints()
    self.name:SetPoint("TOPLEFT", self.icon, "TOPRIGHT", 8, 2)
    self.name:SetPoint("RIGHT", self.frame, "RIGHT", -80, 0)
  else
    self.icon:Hide()
    self.idText:Hide()
    self.name:ClearAllPoints()
    self.name:SetPoint("TOPLEFT", self.box, "BOTTOMLEFT", 0, -12)
    self.name:SetPoint("RIGHT", self.frame, "RIGHT", -PAD, 0)
    self.trendMark:SetText("")
    self.trendPct:SetText("")
    self.meta:SetText("")
  end
end

function Lookup:PlaceExtras(id, q)
  if not self.spread then return end
  local sp = id and CT:Spread(id, q) or nil
  if sp then
    local bits = { "|cff9d9d9dMarket|r " .. CT.TerminalMoney(sp.market) }
    if sp.abs > 0 then
      bits[#bits + 1] = "|cff9d9d9dSpread|r " .. CT.TerminalMoney(sp.abs) .. " (" .. sp.pctLabel .. ")"
    end
    self.spread:SetText(table.concat(bits, "    "))
    self.spread:Show()
  else
    self.spread:SetText("")
    self.spread:Hide()
  end
  local avg = id and CT:DayAverage(id) or nil
  if avg then
    self.dayAvg:SetText(format("|cff9d9d9dDay avg|r %s    |cff9d9d9d%d price%s in the last day|r",
      CT.TerminalMoney(avg.price), avg.points, avg.points == 1 and "" or "s"))
    self.dayAvg:Show()
  else
    self.dayAvg:SetText("")
    self.dayAvg:Hide()
  end
  local above = self.price
  if self.spread:IsShown() then above = self.spread end
  -- dayAvg stays anchored under spread; if spread is hidden, hang it under the price
  self.dayAvg:ClearAllPoints()
  if self.spread:IsShown() then
    self.dayAvg:SetPoint("TOPLEFT", self.spread, "BOTTOMLEFT", 0, -2)
  else
    self.dayAvg:SetPoint("TOPLEFT", self.price, "BOTTOMLEFT", 0, -2)
  end
  self.dayAvg:SetPoint("RIGHT", self.frame, "RIGHT", -PAD, 0)
  local metaAbove = (self.dayAvg:IsShown() and self.dayAvg) or (self.spread:IsShown() and self.spread) or self.price
  self.meta:ClearAllPoints()
  self.meta:SetPoint("TOPLEFT", metaAbove, "BOTTOMLEFT", 0, -4)
  self.meta:SetPoint("RIGHT", self.frame, "RIGHT", -PAD, 0)
end

function Lookup:ShowEmpty()
  self:ShowHead(false)
  self.name:SetText("Look up a commodity")
  self.price:SetText("")
  self:PlaceExtras(nil)
  self.status:SetText("")
  self.status:Hide()
  self:PaintRange()
  self.graph:SetSeries(nil)
  self.summary:SetText("")
  self.trackBtn:Disable(); self.tickerBtn:Disable(); self.ahBtn:Disable()
end

function Lookup:ShowError(msg)
  self:Create()
  self.frame:Show()
  self.id = nil
  self:ShowEmpty()
  self.name:SetText("|cffff6060Not shown|r")
  self.price:SetText(msg or "")
end

function Lookup:ShowItem(id, statusText, isCraft)
  self:Create()
  self:AutoDock()
  self.id = id
  self.isCraft = isCraft and true or false
  self.statusText = statusText
  self.frame:Show()
  self:AutoDock() -- after Show, so an OnShow handler cannot leave it over the host
  if self.frame.Raise then self.frame:Raise() end
  self:Update()
end

function Lookup:Update()
  if not (self.frame and self.frame:IsShown() and self.id) then return end
  local id = self.id
  local name = CT:ItemName(id)
  self:ShowHead(true)
  local icon = CT:ItemIcon(id)
  self.icon:SetTexture(icon or CT.ICON_PLACEHOLDER)
  if self.icon.SetDesaturated then self.icon:SetDesaturated(not icon) end
  self.name:SetText((CT:IsTracked(id) and "|cff66ccffTracked  |r" or "") .. name)
  self.idText:SetText(format("|cff9d9d9d%d|r", id))
  local isCraft = self.isCraft
  local q = isCraft and CT:CraftQuote(id) or CT:Quote(id)
  if not q and not isCraft then
    local cq = CT:CraftQuote(id)
    if cq then q = cq; isCraft = true end
  end
  local tr = (q and q.price and not q.none and not isCraft) and CT:Trend(id, q) or nil
  if q and q.price and not q.none then
    self.price:SetText(CT.TerminalMoney(q.price))
    self.trendMark:SetText("")
    self.trendPct:SetText(CT.TrendPct(tr))
    local bits = {}
    if tr then bits[#bits + 1] = "was " .. CT.TerminalMoney(tr.prev) end
    if q.qty then bits[#bits + 1] = format("%d listed", q.qty) end
    bits[#bits + 1] = CT.SourceLabel(q.src)
    bits[#bits + 1] = CT.Ago(q.t)
    if q.t then bits[#bits + 1] = CT.MelStamp(q.t) end
    self.meta:SetText("|cff9d9d9d" .. table.concat(bits, "   ·   ") .. "|r")
    self:PlaceExtras(id, q)
  elseif q and q.none then
    self.price:SetText("|cffff8000None listed|r")
    self.trendMark:SetText("")
    self.trendPct:SetText("")
    self.meta:SetText("|cff9d9d9d" .. CT.SourceLabel(q.src) .. "  ·  " .. CT.Ago(q.t) ..
      (q.price and ("  ·  last " .. CT.TerminalMoney(q.price)) or "") .. "|r")
    self:PlaceExtras(id, q)
  else
    self.price:SetText("|cff9d9d9dNo price yet|r")
    self.trendMark:SetText("")
    self.trendPct:SetText("")
    self.meta:SetText("|cff9d9d9dNo price yet. Use the auction house with Auctionator, or run the feed updater and /reload.|r")
    self:PlaceExtras(nil)
  end
  local status = self.statusText or ""
  self.statusText = nil
  self.status:SetText(status)
  if status == "" then self.status:Hide() else self.status:Show() end
  self:PaintRange()
  local days = CT:GraphRange()
  local all = isCraft and CT:CraftFeedPoints(id) or CT:Series(id)
  local series
  if isCraft then
    local cutoff = time() - days * 86400
    series = {}
    for _, p in ipairs(all) do
      if p.t >= cutoff then series[#series + 1] = p end
    end
  else
    series = CT:SeriesInRange(id, days)
  end
  local now = time()
  local win = { tMin = now - days * 86400, tMax = now }
  if #series == 0 and #all > 0 then
    win.empty = "No prices in this range yet."
  end
  self.graph:SetSeries(series, win)
  self.summary:SetText(ns.Graph.Summary(series) .. format("  ·  %dd view  ·  keeps %d days", days, CT.HISTORY_DAYS))
  if isCraft then
    self.trackBtn:Disable()
    self.trackBtn:SetText("Craft output")
    if self.trackBtn.label then self.trackBtn.label:SetText("Craft output") end
    self.tickerBtn:Disable()
    self.tickerBtn:SetText("Terminal only")
    if self.tickerBtn.label then self.tickerBtn.label:SetText("Terminal only") end
    self.ahBtn:Disable()
  else
    self.trackBtn:Enable()
    self.trackBtn:SetText(CT:IsTracked(id) and "Stop tracking" or "Track")
    if self.trackBtn.label then self.trackBtn.label:SetText(self.trackBtn:GetText() or "") end
    self.tickerBtn:Enable()
    self.tickerBtn:SetText(CT:OnTicker(id) and "Remove from ticker" or "Add to ticker")
    if self.tickerBtn.label then self.tickerBtn.label:SetText(self.tickerBtn:GetText() or "") end
    self.ahBtn:Enable()
  end
end
