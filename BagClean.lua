-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Taschen aufräumen
-- Beim Händler zusätzlich verkaufen (über AutoJunk):
--   * alte Ausrüstung (seelengebunden, schlechter als das Angelegte, auch für die Zweitrolle nutzlos)
--   * Belohnungen, die nur wegen des Verkaufswerts gewählt wurden
--   * altes Essen/Trinken, wenn genug besseres dabei ist (nie Buff-Essen)
-- Questreste (Questgegenstände ohne aktive Quest): der Knopf "Aufräumen" legt sie an den Mauszeiger, du bestätigst das Löschen.
-- An/aus: /taschen alt|gold|essen an|aus   /taschen = Übersicht
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local function DB() DungeonGuideDB = DungeonGuideDB or {}; return DungeonGuideDB end
local function CharDB() DungeonGuideCharDB = DungeonGuideCharDB or {}; return DungeonGuideCharDB end
local function On(key) return DB()["bag_" .. key] ~= false end  -- Standard: an

local function NumSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
  return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end

local function Slot(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local i = C_Container.GetContainerItemInfo(bag, slot)
    if i then return { link = i.hyperlink, count = i.stackCount or 1, locked = i.isLocked, noValue = i.hasNoValue,
                       bound = i.isBound, id = i.itemID } end
    return nil
  end
  if GetContainerItemInfo then
    local _, count, locked, _, _, _, link, _, noValue, id = GetContainerItemInfo(bag, slot)
    if link then return { link = link, count = count or 1, locked = locked, noValue = noValue, id = id } end
  end
end

local function ItemID(link) return link and tonumber(link:match("item:(%d+)")) end

-- Tooltip-Texte eines Taschenplatzes
local scan
local function Lines(bag, slot)
  local out = {}
  if C_TooltipInfo and C_TooltipInfo.GetBagItem then
    local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
    for _, l in ipairs(ok and data and data.lines or {}) do
      if l.leftText then out[#out + 1] = l.leftText end
      if l.rightText then out[#out + 1] = l.rightText end
    end
    return out
  end
  if not scan then
    scan = CreateFrame("GameTooltip", "DungeonGuideBagTip", nil, "GameTooltipTemplate")
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
  end
  scan:ClearLines(); scan:SetBagItem(bag, slot)
  for i = 1, scan:NumLines() do
    local fs = _G["DungeonGuideBagTipTextLeft" .. i]
    local t = fs and fs:GetText()
    if t then out[#out + 1] = t end
  end
  return out
end

local function Bound(bag, slot, s)
  if s.bound ~= nil then return s.bound end
  for _, t in ipairs(Lines(bag, slot)) do
    if t == ITEM_SOULBOUND or t == "Seelengebunden" then return true end
  end
  return false
end

---------------------------------------------------------------------------
-- Von dir markiert: Alt+Klick auf einen Gegenstand in der Tasche = "beim Händler verkaufen"
---------------------------------------------------------------------------
local function Marks()
  local db = CharDB()
  db.sellMark = db.sellMark or {}
  return db.sellMark
end

function DG.ToggleSellMark(id)
  if not id then return end
  local m = Marks()
  -- ohne Chat-Meldung: ob markiert, steht im Tooltip
  if m[id] then m[id] = nil else m[id] = true end
end

function DG.SellMarkList()
  local n = 0
  for id in pairs(Marks()) do
    n = n + 1
    local _, link = GetInfo(id)
    print("  " .. (link or ("Gegenstand " .. id)))
  end
  if n == 0 then print(PREFIX .. "Nichts markiert. Alt+Klick auf einen Gegenstand in der Tasche markiert ihn zum Verkaufen.")
  else print(PREFIX .. n .. " Gegenstand/Gegenstände markiert (Alt+Klick in der Tasche hebt die Markierung auf).") end
end

-- Alt+Klick in der Tasche abfangen (ohne die normalen Klicks zu verändern)
local function FocusIsBagItem()
  local f = (GetMouseFoci and GetMouseFoci()[1]) or (GetMouseFocus and GetMouseFocus())
  if not f then return false end
  if f.GetBagID then return true end
  local n = f.GetName and f:GetName() or ""
  return n:find("ContainerFrame") ~= nil
end
if hooksecurefunc and HandleModifiedItemClick then
  hooksecurefunc("HandleModifiedItemClick", function(link)
    if IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown() and link and FocusIsBagItem() then
      DG.ToggleSellMark(ItemID(link))
    end
  end)
end

-- im Tooltip kennzeichnen
-- markiert: orange Zeile. In der Tasche außerdem ein Hinweis, wie man markiert (nur verkäufliche Gegenstände).
local function InBag(tt)
  local owner = tt.GetOwner and tt:GetOwner()
  return owner and owner.GetBagID and true or false
end
local function MarkLine(tt, id)
  if not id then return end
  if Marks()[id] then
    tt:AddLine("|cffff9933Alu Guide: wird beim Händler verkauft|r" ..
               (InBag(tt) and " |cff9d9d9d(Alt+Klick = aufheben)|r" or ""))
  elseif InBag(tt) then
    -- verkauft es der Plunderverkauf ohnehin (z. B. "für dich nicht benutzbar", "alte Ausrüstung")? Dann sagen
    local owner = tt:GetOwner()
    local why = DG.JunkReason and owner.GetBagID and owner.GetID and DG.JunkReason(owner:GetBagID(), owner:GetID())
    if why and why ~= "grau" then
      tt:AddLine("|cffff9933Alu Guide: wird beim nächsten Händler verkauft|r |cff9d9d9d(" .. why .. ")|r")
      return
    elseif why == "grau" then
      return  -- grauer Plunder: selbstverständlich, kein Extra-Hinweis
    end
    local price = select(11, (C_Item and C_Item.GetItemInfo or GetItemInfo)(id))
    if price and price > 0 then
      tt:AddLine("|cff9d9d9dAlt+Klick: beim nächsten Händler verkaufen|r")
    end
  end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
    if tt == GameTooltip and data and data.id then pcall(MarkLine, tt, data.id) end
  end)
elseif GameTooltip and GameTooltip.HookScript then
  GameTooltip:HookScript("OnTooltipSetItem", function(tt)
    local _, link = tt:GetItem()
    pcall(MarkLine, tt, ItemID(link))
  end)
end

---------------------------------------------------------------------------
-- 2) nur für Gold gewählte Belohnungen merken
---------------------------------------------------------------------------
function DG.SellLater(link)
  local id = ItemID(link)
  if not id then return end
  local t = CharDB().sellLater or {}
  CharDB().sellLater = t
  t[id] = (t[id] or 0) + 1
end

---------------------------------------------------------------------------
-- 4) Essen/Trinken: normal (nur Gesundheit/Mana) oder Buff-Essen?
---------------------------------------------------------------------------
local BUFF = { "satt", "Satt", "Wohlgenährt", "wohlgenährt", "Ausdauer", "Willenskraft", "erhöht", "Erhöht",
               "Stärke", "Beweglichkeit", "Intelligenz", "verbringt" }

-- kind = "food" | "drink" | "both", amount = wiederhergestellte Menge; nil = kein normales Essen
local function PlainFood(bag, slot)
  local lines = Lines(bag, slot)
  -- Roh (z. B. roher Fisch) oder Handwerksmaterial: lässt sich weiterverarbeiten - nie verkaufen
  local name = lines[1] or ""
  if name:find("^Roh") or name:find(" roh") then return nil end
  for _, t in ipairs(lines) do
    if t == (ITEM_CRAFTING_REAGENT or "#") or t == "Handwerksmaterial" or t == "Handwerkswaren" then return nil end
  end
  local use
  for _, t in ipairs(lines) do
    for _, b in ipairs(BUFF) do if t:find(b, 1, true) then return nil end end
    if t:find("^Benutzen:") then use = t end
  end
  if not use then return nil end
  local hp = tonumber((use:match("(%d+) Gesundheit") or ""):gsub("%.", ""), 10)
  local mp = tonumber((use:match("(%d+) Mana") or ""):gsub("%.", ""), 10)
  if not hp and not mp then return nil end
  return (hp and mp) and "both" or (hp and "food" or "drink"), math.max(hp or 0, mp or 0)
end

local noted = {}   -- "behalten fürs AH" nur einmal pro Sitzung melden
local MIN_BETTER = 10  -- so viel Besseres muss dabei sein, sonst bleibt das Alte als Reserve

---------------------------------------------------------------------------
-- Zusätzliche Verkäufe für AutoJunk
---------------------------------------------------------------------------
function DG.ExtraJunk(taken)
  local list, lvl = {}, UnitLevel("player")
  local later = CharDB().sellLater or {}
  local used = {}  -- wie viele davon in diesem Durchgang schon eingeplant
  local foods, best = {}, {}
  for bag = 0, (NUM_BAG_SLOTS or 4) do
    for slot = 1, NumSlots(bag) do
      local s = Slot(bag, slot)
      if s and s.link and not s.locked and not s.noValue and not taken[bag .. ":" .. slot] then
        local info = { GetInfo(s.link) }
        local price = info[11] or 0
        local id = s.id or ItemID(s.link)
        if price > 0 then
          if id and Marks()[id] then
            list[#list + 1] = { bag = bag, slot = slot, value = price * s.count, link = s.link, why = "von dir markiert" }
          elseif On("gold") and id and (later[id] or 0) > (used[id] or 0) then
            used[id] = (used[id] or 0) + 1
            list[#list + 1] = { bag = bag, slot = slot, value = price * s.count, link = s.link, why = "nur für Gold gewählt",
                                onSold = function()  -- erst beim echten Verkauf austragen (nicht bei /plunder test)
                                  later[id] = math.max(0, (later[id] or 1) - 1)
                                  if later[id] == 0 then later[id] = nil end
                                  CharDB().sellLater = later
                                end }
          elseif On("alt") and (info[12] == 2 or info[12] == 4) and Bound(bag, slot, s) and DG.GearWorthless
                 and DG.GearWorthless(s.link, bag, slot) then
            list[#list + 1] = { bag = bag, slot = slot, value = price * s.count, link = s.link, why = "alte Ausrüstung" }
          elseif On("ah") and info[3] == 2 and (info[12] == 2 or info[12] == 4) and not Bound(bag, slot, s) then
            -- grün, "Beim Anlegen gebunden", für dich nutzlos: nur behalten, wenn sich das Auktionshaus lohnt
            local unwanted = (DG.TipBlocked and DG.TipBlocked(bag, slot)) or (DG.GearWorthless and DG.GearWorthless(s.link, bag, slot))
            if unwanted and DG.AHWorth then
              local worth, ah = DG.AHWorth(id, price)
              if worth == false then
                list[#list + 1] = { bag = bag, slot = slot, value = price * s.count, link = s.link,
                                    why = "lohnt im AH nicht, dort ~" .. DG.MoneyShort(ah) }
              elseif worth and not noted[id] then
                noted[id] = true
                print(PREFIX .. s.link .. ": im AH ~" .. DG.MoneyShort(ah) .. " statt " .. DG.MoneyShort(price) ..
                      " beim Händler - behalten fürs Auktionshaus")
              end
            end
          elseif On("rezepte") and info[12] == 9 and DG.RecipeUsers then
            -- Rezept: kann es ein Charakter von dir noch lernen? Sonst nur behalten, wenn das AH lohnt
            local lines = Lines(bag, slot)
            local users = DG.RecipeUsers(lines[1] or info[1], lines)
            if users and #users == 0 then
              local worth, ah
              if DG.AHWorth then worth, ah = DG.AHWorth(id, price) end
              if worth == false then
                list[#list + 1] = { bag = bag, slot = slot, value = price * s.count, link = s.link,
                                    why = "Rezept braucht keiner, im AH nur ~" .. DG.MoneyShort(ah) }
              elseif worth and not noted[id] then
                noted[id] = true
                print(PREFIX .. s.link .. ": braucht keiner deiner Charaktere, im AH aber ~" .. DG.MoneyShort(ah) .. " - behalten fürs Auktionshaus")
              end
            end
          elseif On("essen") and info[12] == 0 then
            local kind, amount = PlainFood(bag, slot)
            if kind then
              local f = { bag = bag, slot = slot, value = price * s.count, link = s.link, kind = kind, amount = amount,
                          id = id, count = s.count, usable = (info[5] or 0) <= lvl }
              foods[#foods + 1] = f
              if f.usable then
                local b = best[kind]
                if not b or amount > b.amount then best[kind] = { amount = amount, id = id, count = 0 } end
              end
            end
          end
        end
      end
    end
  end
  -- Anzahl des besten Essens zählen
  for _, f in ipairs(foods) do
    local b = best[f.kind]
    if b and f.id == b.id then b.count = b.count + f.count end
  end
  for _, f in ipairs(foods) do
    local b = best[f.kind]
    if b and f.amount < b.amount and b.count >= MIN_BETTER then
      list[#list + 1] = { bag = f.bag, slot = f.slot, value = f.value, link = f.link, why = "altes Essen/Trinken" }
    end
  end
  return list
end

---------------------------------------------------------------------------
-- 3) Questreste: Questgegenstände ohne Wert, deren Quests alle schon abgegeben sind
---------------------------------------------------------------------------
local function ActiveQuestNames()
  local names = {}
  local n = C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or
            (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
  for i = 1, n do
    local id
    if C_QuestLog and C_QuestLog.GetInfo then
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader then id = info.questID end
    elseif GetQuestLogTitle then
      local r = { GetQuestLogTitle(i) }
      if not r[4] then id = r[8] end
    end
    if id then
      for _, o in ipairs((C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id)) or {}) do
        names[#names + 1] = o.text or ""
      end
      if GetQuestLogSpecialItemInfo then
        local link = GetQuestLogSpecialItemInfo(i)
        if link then names[#names + 1] = link end
      end
    end
  end
  return names
end

function DG.QuestLeftovers()
  local out = {}
  local needed = ActiveQuestNames()
  for bag = 0, (NUM_BAG_SLOTS or 4) do
    for slot = 1, NumSlots(bag) do
      local s = Slot(bag, slot)
      if s and s.link and not s.locked then
        local info = { GetInfo(s.link) }
        if info[1] and info[12] == 12 and (info[11] or 0) == 0 then
          local keep = false
          for _, t in ipairs(Lines(bag, slot)) do
            -- startet eine Quest / lässt sich benutzen: lieber behalten
            if t:find("startet eine Quest") or t:find("^Benutzen:") then keep = true break end
          end
          if not keep then
            for _, t in ipairs(needed) do
              if t:find(info[1], 1, true) then keep = true break end
            end
          end
          -- nur löschen, wenn die Questdatenbank den Gegenstand kennt und ALLE Quests,
          -- die ihn brauchen, schon abgegeben sind - alles Unbekannte bleibt
          if not keep then
            local id = s.id or ItemID(s.link)
            local qs = id and DG.QuestItemUse and DG.QuestItemUse[id]
            if not qs then keep = true
            else
              for _, q in ipairs(qs) do
                local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q)
                local inLog = C_QuestLog and C_QuestLog.GetLogIndexForQuestID and (C_QuestLog.GetLogIndexForQuestID(q) or 0) > 0
                if not done or inLog then keep = true break end
              end
            end
          end
          if not keep then out[#out + 1] = { bag = bag, slot = slot, link = s.link, name = info[1], count = s.count } end
        end
      end
    end
  end
  return out
end

-- Löschen darf ein Addon in Forever nicht selbst (DeleteCursorItem ist gesperrt, "Interface-Aktion ...
-- fehlgeschlagen"). Darum: den ersten Questrest an den Mauszeiger nehmen - du klickst daneben, und das Spiel
-- fragt wie gewohnt "Wirklich zerstören?". Beim nächsten Klick auf "Aufräumen" kommt der nächste.
function DG.DeleteQuestLeftovers()
  local list = DG.QuestLeftovers()
  local it = list[1]
  if not it then return 0 end
  if CursorHasItem and CursorHasItem() and ClearCursor then ClearCursor() end
  if C_Container and C_Container.PickupContainerItem then C_Container.PickupContainerItem(it.bag, it.slot)
  elseif PickupContainerItem then PickupContainerItem(it.bag, it.slot) end
  if CursorHasItem and CursorHasItem() then
    print(PREFIX .. "Questrest am Mauszeiger: " .. it.link .. " - zum Löschen neben die Fenster klicken und bestätigen." ..
          (#list > 1 and (" Danach noch " .. (#list - 1) .. " weitere (nochmal \"Aufräumen\")." ) or ""))
  end
  return 1
end

---------------------------------------------------------------------------
-- /taschen
---------------------------------------------------------------------------
SLASH_DGBAGS1 = "/taschen"
SlashCmdList.DGBAGS = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local key, val = msg:match("^(%a+)%s+(%a+)$")
  if key and (key == "alt" or key == "gold" or key == "essen" or key == "ah" or key == "rezepte") and (val == "an" or val == "aus") then
    DB()["bag_" .. key] = (val == "an")
  end
  local function S(k) return On(k) and "AN" or "aus" end
  print(PREFIX .. "Beim Händler mitverkaufen: alte Ausrüstung " .. S("alt") .. " · nur für Gold gewählte Belohnungen " ..
        S("gold") .. " · altes Essen/Trinken " .. S("essen") .. " · grüne BoE, wenn AH nicht lohnt " .. S("ah") ..
        " · Rezepte, die keiner braucht " .. S("rezepte") ..
        "  (/taschen alt|gold|essen|ah|rezepte an|aus, Vorschau: /plunder test)")
  local q = DG.QuestLeftovers()
  if #q > 0 then
    print(PREFIX .. #q .. " Questrest(e) ohne aktive Quest - löschen über den Knopf \"Aufräumen\":")
    for _, it in ipairs(q) do print("  " .. it.link) end
  end
end
