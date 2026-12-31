-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Nachkauf: Einkaufsliste mit Sollmengen pro Charakter, kleines Fenster mit +/-
-- * öffnet sich neben dem Händler, wenn er etwas von der Liste verkauft
-- * kauft automatisch bis zur Sollmenge (Häkchen), oder per "Jetzt kaufen"
-- * Shift beim Öffnen des Händlers = diesmal nichts kaufen
-- /nachkauf = Fenster öffnen/schließen
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end
local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function Count(id) return (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id)) or (GetItemCount and GetItemCount(id)) or 0 end

-- Vorschlag je Klasse (Gegenstands-ID, Sollmenge) - nur ein Start, im Fenster anpassbar
local DEFAULTS = {
  ROGUE   = { { 6947, 20 }, { 3775, 10 }, { 5140, 10 } },  -- Sofortgift, Verkrüppelndes Gift, Blitzpulver
  SHAMAN  = { { 17030, 5 } },                               -- Ankh
  MAGE    = { { 17031, 5 } },                               -- Rune der Teleportation
  DRUID   = { { 17034, 5 } },                               -- Ahornsamenkorn (Wiedergeburt)
}

local function CharDB() DungeonGuideCharDB = DungeonGuideCharDB or {}; return DungeonGuideCharDB end
local function List()
  local db = CharDB()
  if not db.restock then
    db.restock = {}
    local _, cls = UnitClass("player")
    for _, d in ipairs(DEFAULTS[cls] or {}) do db.restock[#db.restock + 1] = { id = d[1], want = d[2] } end
  end
  return db.restock
end
local function AutoOn() return CharDB().restockAuto ~= false end

local function ItemName(id)
  local n = GetInfo(id)
  if not n and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
  return n or ("Gegenstand " .. id)
end
local function ItemIcon(id)
  local t = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or select(10, GetInfo(id))
  return t or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local function StackSize(id) return select(8, GetInfo(id)) or 20 end

local function Money(c)
  if GetCoinTextureString then return GetCoinTextureString(c) end
  return string.format("%dg %ds %dk", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end

---------------------------------------------------------------------------
-- Händler
---------------------------------------------------------------------------
local atMerchant = false

-- was verkauft der Händler? id -> { index, price, per (Stück pro Kauf), avail }
local function MerchantItems()
  local t = {}
  if not atMerchant then return t end
  for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
    local id = GetMerchantItemID and GetMerchantItemID(i)
    if not id and GetMerchantItemLink then
      local l = GetMerchantItemLink(i); id = l and tonumber(l:match("item:(%d+)"))
    end
    if id then
      local price, per, avail
      if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(i)
        if info then price, per, avail = info.price, info.stackCount, info.numAvailable end
      end
      if not price and GetMerchantItemInfo then
        local _, _, p, q, a = GetMerchantItemInfo(i)
        price, per, avail = p, q, a
      end
      t[id] = { index = i, price = price or 0, per = math.max(1, per or 1), avail = avail or -1 }
    end
  end
  return t
end

-- Einkaufsplan: was fehlt und hier zu haben ist
local function Plan()
  local shop, plan, total = MerchantItems(), {}, 0
  for _, e in ipairs(List()) do
    local m = shop[e.id]
    local missing = e.want - Count(e.id)
    if m and missing > 0 then
      local buys = math.ceil(missing / m.per)                    -- Käufe (bei Bündeln: ganze Bündel)
      if m.avail >= 0 then buys = math.min(buys, math.floor(m.avail)) end
      if buys > 0 then
        local cost = buys * m.price
        plan[#plan + 1] = { id = e.id, index = m.index, per = m.per, buys = buys, items = buys * m.per, cost = cost }
        total = total + cost
      end
    end
  end
  return plan, total
end

local function Buy(quiet)
  if InCombatLockdown and InCombatLockdown() then return end  -- im Kampf nichts kaufen
  local plan, total = Plan()
  if #plan == 0 then
    if not quiet then print(PREFIX .. "Nachkauf: nichts zu kaufen.") end
    return
  end
  if GetMoney and GetMoney() < total then
    print(PREFIX .. "Nachkauf: dafür fehlt Gold (" .. Money(total) .. ") - nichts gekauft.")
    return
  end
  local parts = {}
  for _, p in ipairs(plan) do
    if p.per > 1 then
      for _ = 1, p.buys do BuyMerchantItem(p.index) end               -- Bündel einzeln
    else
      local left, max = p.items, math.max(1, StackSize(p.id))
      while left > 0 do local n = math.min(left, max); BuyMerchantItem(p.index, n); left = left - n end
    end
    parts[#parts + 1] = p.items .. "x " .. ItemName(p.id)
  end
  print(PREFIX .. "Nachgekauft: " .. table.concat(parts, ", ") .. " für " .. Money(total) .. ".")
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local win, rows, autoShown = nil, {}, false
local ROW_H = 24

local Refresh

local function Add(id)
  if not id then return end
  for _, e in ipairs(List()) do if e.id == id then return end end
  local list = List()
  list[#list + 1] = { id = id, want = math.max(Count(id), StackSize(id)) }
  Refresh()
end

local function CursorItem()
  local kind, a, b = GetCursorInfo()
  if kind == "item" then return a end
  if kind == "merchant" and GetMerchantItemID then return GetMerchantItemID(a) end
  return nil
end

local function MakeRow(i)
  local r = CreateFrame("Frame", nil, win)
  r:SetSize(284, ROW_H)
  r.icon = CreateFrame("Button", nil, r)
  r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 0, 0)
  r.tex = r.icon:CreateTexture(nil, "ARTWORK"); r.tex:SetAllPoints()
  r.icon:SetScript("OnEnter", function(self)
    if r.id then GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetItemByID(r.id); GameTooltip:Show() end
  end)
  r.icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("LEFT", r.icon, "RIGHT", 4, 0); r.name:SetWidth(130); r.name:SetJustifyH("LEFT")
  r.count = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.count:SetPoint("LEFT", r.name, "RIGHT", 2, 0); r.count:SetWidth(52); r.count:SetJustifyH("RIGHT")
  local function Btn(text, x, fn)
    local b = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
    b:SetSize(20, 18); b:SetPoint("LEFT", r.count, "RIGHT", x, 0); b:SetText(text)
    b:SetScript("OnClick", fn)
    return b
  end
  local function Step(sign)
    local e = r.entry
    if not e then return end
    local step = (IsShiftKeyDown and IsShiftKeyDown()) and StackSize(e.id) or 1
    e.want = math.max(0, e.want + sign * step)
    Refresh()
  end
  r.minus = Btn("-", 4, function() Step(-1) end)
  r.plus = Btn("+", 24, function() Step(1) end)
  r.del = Btn("x", 46, function()
    local list = List()
    for k, e in ipairs(list) do if e == r.entry then table.remove(list, k) break end end
    Refresh()
  end)
  rows[i] = r
  return r
end

local function Build()
  win = CreateFrame("Frame", "DungeonGuideRestock", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  win:SetSize(300, 120)
  win:SetPoint("CENTER")
  win:SetFrameStrata("LOW")  -- unter Taschen und Händlerfenster
  win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", win.StartMoving)
  win:SetScript("OnDragStop", win.StopMovingOrSizing)
  if win.SetBackdrop then
    win:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                      tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    win:SetBackdropColor(0, 0, 0, 0.85)
  end
  win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  win.title:SetPoint("TOPLEFT", 10, -9)
  local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  close:SetScript("OnClick", function() win:Hide() end)

  -- Ablagefeld
  local drop = CreateFrame("Button", nil, win, BackdropTemplateMixin and "BackdropTemplate" or nil)
  drop:SetSize(280, 22)
  if drop.SetBackdrop then
    drop:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    drop:SetBackdropBorderColor(0.6, 0.6, 0.6)
  end
  drop.text = drop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  drop.text:SetPoint("CENTER"); drop.text:SetText("Gegenstand hierher ziehen = hinzufügen")
  local function Take() local id = CursorItem(); if id then ClearCursor(); Add(id) end end
  drop:SetScript("OnReceiveDrag", Take)
  drop:SetScript("OnClick", Take)
  win.drop = drop

  local cb = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
  cb:SetSize(22, 22)
  cb:SetScript("OnClick", function(self) CharDB().restockAuto = self:GetChecked() and true or false end)
  cb.text = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cb.text:SetPoint("LEFT", cb, "RIGHT", 0, 0); cb.text:SetText("automatisch kaufen")
  win.auto = cb

  win.cost = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  local buy = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  buy:SetSize(84, 20); buy:SetText("Jetzt kaufen")
  buy:SetScript("OnClick", function() Buy(false); C_Timer.After(0.5, Refresh) end)
  win.buy = buy

  win:RegisterEvent("BAG_UPDATE_DELAYED")
  win:SetScript("OnEvent", function() if win:IsShown() then Refresh() end end)
  tinsert(UISpecialFrames, "DungeonGuideRestock")
  win:Hide()
end

Refresh = function()
  if not win then return end
  local list = List()
  local shop = MerchantItems()
  win.title:SetText("Nachkauf - " .. (UnitName and UnitName("player") or ""))
  local y = -30
  for i, e in ipairs(list) do
    local r = rows[i] or MakeRow(i)
    r.entry, r.id = e, e.id
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 10, y)
    r.tex:SetTexture(ItemIcon(e.id))
    local have = Count(e.id)
    local col = (have >= e.want) and "40ff40" or (shop[e.id] and "ffd100" or "9d9d9d")
    r.name:SetText(C(col, ItemName(e.id)))
    r.count:SetText(C(col, have .. " / " .. e.want))
    r:Show()
    y = y - ROW_H
  end
  for i = #list + 1, #rows do rows[i]:Hide() end
  if #list == 0 then y = y - 4 end
  win.drop:ClearAllPoints(); win.drop:SetPoint("TOPLEFT", 10, y - 4)
  y = y - 32
  win.auto:ClearAllPoints(); win.auto:SetPoint("TOPLEFT", 8, y)
  win.auto:SetChecked(AutoOn())
  win.buy:ClearAllPoints(); win.buy:SetPoint("TOPRIGHT", -10, y)
  local _, total = Plan()
  win.cost:ClearAllPoints(); win.cost:SetPoint("RIGHT", win.buy, "LEFT", -6, 0)
  win.cost:SetText(atMerchant and (total > 0 and ("Hier: " .. Money(total)) or C("9d9d9d", "hier nichts nötig")) or "")
  if atMerchant and total > 0 then win.buy:Enable() else win.buy:Disable() end
  win:SetHeight(-y + 30)
end

local function Toggle()
  if not win then Build() end
  if win:IsShown() then win:Hide() else
    autoShown = false
    Refresh(); win:Show()
  end
end
DG.ToggleRestock = Toggle

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("MERCHANT_CLOSED")
ev:SetScript("OnEvent", function(_, event)
  if event == "MERCHANT_SHOW" then
    atMerchant = true
    local skip = IsShiftKeyDown and IsShiftKeyDown()
    C_Timer.After(0.4, function()  -- nach dem Plunderverkauf
      if not atMerchant then return end
      local shop, sells = MerchantItems(), false
      for _, e in ipairs(List()) do if shop[e.id] then sells = true break end end
      if not sells then return end
      if AutoOn() and not skip then pcall(Buy, true) end
      if not win then Build() end
      if not win:IsShown() then
        autoShown = true
        win:ClearAllPoints()
        if MerchantFrame then win:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 4, 0) else win:SetPoint("CENTER") end
        win:Show()
      end
      C_Timer.After(0.6, Refresh)
    end)
  else
    atMerchant = false
    if win and autoShown then win:Hide(); autoShown = false
    elseif win and win:IsShown() then Refresh() end
  end
end)

SLASH_DGRESTOCK1 = "/nachkauf"
SlashCmdList.DGRESTOCK = function() Toggle() end
