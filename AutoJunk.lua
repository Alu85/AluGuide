-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - beim Händler automatisch Plunder verkaufen und reparieren
-- Plunder = graue Gegenstände + grüne, seelengebundene, die dieser Charakter nicht benutzen kann
-- An/aus: /plunder an|aus   grüne mitverkaufen: /plunder grün an|aus   /reparieren an|aus
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "

local function DB()
  DungeonGuideDB = DungeonGuideDB or {}
  return DungeonGuideDB
end

local function Enabled() return DB().autoJunk ~= false end  -- Standard: an
local function GreenOn() return DB().sellUnusable ~= false end  -- Standard: an

local function NumSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
  if GetContainerNumSlots then return GetContainerNumSlots(bag) or 0 end
  return 0
end

-- Qualität, Anzahl, Link, gesperrt, kein Wert
local function SlotInfo(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local i = C_Container.GetContainerItemInfo(bag, slot)
    if i then return i.quality, i.stackCount, i.hyperlink, i.isLocked, i.hasNoValue, i.isBound end
    return nil
  end
  if GetContainerItemInfo then
    local _, count, locked, quality, _, _, link, _, noValue = GetContainerItemInfo(bag, slot)
    return quality, count, link, locked, noValue
  end
end

local function UseSlot(bag, slot)
  if C_Container and C_Container.UseContainerItem then C_Container.UseContainerItem(bag, slot)
  elseif UseContainerItem then UseContainerItem(bag, slot) end
end

-- Zeilen des Tooltips eines Taschenplatzes: { text, rot? }
local scan
local function TipLines(bag, slot)
  local out = {}
  local function red(c) return c and c.r and c.r > 0.9 and c.g < 0.25 and c.b < 0.25 end
  if C_TooltipInfo and C_TooltipInfo.GetBagItem then
    local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
    for _, l in ipairs(ok and data and data.lines or {}) do
      if l.leftText then out[#out + 1] = { l.leftText, red(l.leftColor) } end
      if l.rightText then out[#out + 1] = { l.rightText, red(l.rightColor) } end
    end
    return out
  end
  if not scan then
    scan = CreateFrame("GameTooltip", "DungeonGuideJunkTip", nil, "GameTooltipTemplate")
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
  end
  scan:ClearLines(); scan:SetBagItem(bag, slot)
  for i = 1, scan:NumLines() do
    for _, side in ipairs({ "Left", "Right" }) do
      local fs = _G["DungeonGuideJunkTip" .. side .. "Text" .. i] or _G["DungeonGuideJunkTipText" .. side .. i]
      local t = fs and fs:IsShown() and fs:GetText()
      if t then
        local r, g, b = fs:GetTextColor()
        out[#out + 1] = { t, r > 0.9 and g < 0.25 and b < 0.25 }
      end
    end
  end
  return out
end

-- grün, seelengebunden, Ausrüstung - und rot markiert (falsche Klasse/Rüstung/Waffe, nicht nur das Level)
-- nur echte Waffen (2) und Rüstung (4) - Rezepte, Taschen usw. melden auch eine "Art", sind aber keine Ausrüstung
local function IsGear(classID) return classID == 2 or classID == 4 end
DG.IsGear = IsGear

local function Unusable(bag, slot, q, classID, bound)
  if q ~= 2 or not IsGear(classID) then return false end
  local lines = TipLines(bag, slot)
  local isBound, blocked = bound, false
  for _, l in ipairs(lines) do
    if l[1] == ITEM_SOULBOUND or l[1] == "Seelengebunden" then isBound = true end
    -- nicht zählen: Level, Beruf, Ruf ("Benötigt ...") und kaputte Haltbarkeit - da wächst man rein / das lässt sich reparieren
    if l[2] and not l[1]:find("Benötigt") and not l[1]:find("Stufe") and not l[1]:find("Haltbarkeit") then blocked = true end
  end
  return isBound and blocked
end

-- für BagClean: rot markiert (falsche Klasse/Rüstung/Waffe), egal ob gebunden
function DG.TipBlocked(bag, slot)
  for _, l in ipairs(TipLines(bag, slot)) do
    if l[2] and not l[1]:find("Benötigt") and not l[1]:find("Stufe") and not l[1]:find("Haltbarkeit") then return true end
  end
  return false
end

-- alle grauen Gegenstände mit Verkaufswert (+ unbrauchbare grüne)
local function FindJunk()
  local list = {}
  for bag = 0, (NUM_BAG_SLOTS or 4) do
    for slot = 1, NumSlots(bag) do
      local quality, count, link, locked, noValue, bound = SlotInfo(bag, slot)
      if link and not locked and not noValue then
        -- neuere Clients: C_Item.GetItemInfo, ältere: GetItemInfo
        local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local _, _, q, _, _, _, _, _, equipLoc, _, price, classID = info(link)
        q = (quality and quality >= 0) and quality or q
        -- grau und hat einen Verkaufswert (Preis evtl. noch nicht geladen: trotzdem verkaufen)
        if q == 0 and (price == nil or price > 0) then
          list[#list + 1] = { bag = bag, slot = slot, value = (price or 0) * (count or 1) }
        elseif GreenOn() and price and price > 0 and Unusable(bag, slot, q, classID, bound) then
          list[#list + 1] = { bag = bag, slot = slot, value = price * (count or 1), link = link, why = "für dich nicht benutzbar" }
        end
      end
    end
  end
  -- weitere: alte Ausrüstung, nur für Gold gewählte Belohnungen, altes Essen/Trinken (BagClean.lua)
  if DG.ExtraJunk then
    local taken = {}
    for _, it in ipairs(list) do taken[it.bag .. ":" .. it.slot] = true end
    local ok, extra = pcall(DG.ExtraJunk, taken)
    if ok then for _, it in ipairs(extra or {}) do list[#list + 1] = it end end
  end
  return list
end

-- für den Tooltip: wird dieser Taschenplatz beim nächsten Händler verkauft, und warum? (kurz zwischengespeichert)
local planCache, planTime = nil, 0
function DG.JunkReason(bag, slot)
  if not Enabled() then return nil end
  if not planCache or GetTime() - planTime > 3 then
    local ok, list = pcall(FindJunk)
    planCache, planTime = ok and list or {}, GetTime()
  end
  for _, it in ipairs(planCache) do
    if it.bag == bag and it.slot == slot then return it.why or "grau" end
  end
  return nil
end

local function RepairOn() return DB().autoRepair ~= false end  -- Standard: an

local atMerchant = false

local function Money(c)
  if GetCoinTextureString then return GetCoinTextureString(c) end
  return string.format("%dg %ds %dk", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end

-- alles reparieren, wenn der Händler das kann und du genug Gold hast
local function Repair()
  if not (CanMerchantRepair and CanMerchantRepair() and GetRepairAllCost and RepairAllItems) then return end
  local cost, can = GetRepairAllCost()
  if not can or not cost or cost <= 0 then return end
  if GetMoney and GetMoney() < cost then
    print(PREFIX .. "Reparatur kostet " .. Money(cost) .. " - dafür reicht dein Gold nicht.")
    return
  end
  RepairAllItems()
  print(PREFIX .. "Ausrüstung repariert für " .. Money(cost) .. ".")
end

-- in kleinen Portionen verkaufen (der Server mag keine 30 Verkäufe auf einmal)
local function SellJunk()
  if InCombatLockdown and InCombatLockdown() then return end  -- im Kampf nichts verkaufen
  local list = FindJunk()
  if #list == 0 then return end
  local total, sold, i = 0, 0, 1
  local function Batch()
    if not atMerchant then return end
    local n = 0
    while i <= #list and n < 10 do
      local it = list[i]
      UseSlot(it.bag, it.slot)
      if it.link then print(PREFIX .. "Verkauft (" .. (it.why or "Plunder") .. "): " .. it.link) end
      if it.onSold then pcall(it.onSold) end
      total, sold, n, i = total + it.value, sold + 1, n + 1, i + 1
    end
    if i <= #list then
      C_Timer.After(0.3, Batch)
    else
      print(PREFIX .. "Plunder verkauft: " .. sold .. (sold == 1 and " Gegenstand" or " Gegenstände") .. " für " .. Money(total) .. ".")
    end
  end
  Batch()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("MERCHANT_CLOSED")
ev:SetScript("OnEvent", function(_, event)
  if event == "MERCHANT_SHOW" then
    atMerchant = true
    if RepairOn() then pcall(Repair) end
    if Enabled() then
      C_Timer.After(0.2, function()
        local ok, err = pcall(SellJunk)
        if not ok then print(PREFIX .. "Plunder verkaufen ging nicht - bitte Screenshot an Claude: " .. tostring(err)) end
      end)
    end
  else
    atMerchant = false
  end
end)

SLASH_DGJUNK1 = "/plunder"
SlashCmdList.DGJUNK = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "an" then DB().autoJunk = true
  elseif msg == "aus" then DB().autoJunk = false
  elseif msg == "grün an" or msg == "gruen an" then DB().sellUnusable = true
  elseif msg == "grün aus" or msg == "gruen aus" then DB().sellUnusable = false
  elseif msg == "liste" then
    if DG.SellMarkList then DG.SellMarkList() end
    return
  elseif msg == "test" then
    local ok, list = pcall(FindJunk)
    if ok then
      local more = 0
      for _, it in ipairs(list) do
        if it.link then more = more + 1; print("  " .. (it.why or "") .. ": " .. it.link) end
      end
      print(PREFIX .. (#list - more) .. " graue und " .. more .. " weitere Gegenstände zum Verkaufen gefunden.")
    else print(PREFIX .. "Fehler beim Suchen: " .. tostring(list)) end
    return
  end
  print(PREFIX .. "Plunder automatisch verkaufen: " .. (Enabled() and "AN" or "aus") ..
    " · grüne, nicht benutzbare mit: " .. (GreenOn() and "AN" or "aus") ..
    "  (/plunder an|aus, /plunder grün an|aus, /plunder test, /plunder liste - Alt+Klick in der Tasche markiert zum Verkaufen)")
end

SLASH_DGREPAIR1 = "/reparieren"
SlashCmdList.DGREPAIR = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "an" then DB().autoRepair = true
  elseif msg == "aus" then DB().autoRepair = false end
  print(PREFIX .. "Automatisch reparieren: " .. (RepairOn() and "AN" or "aus") .. "  (/reparieren an, /reparieren aus)")
end
