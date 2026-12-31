-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Knöpfe für benutzbare Quest-Gegenstände (rechts neben dem Schritt-Guide)
-- Taste belegen: Makro mit  /click DGQuestItem1  (bzw. 2, 3)
local ADDON, DG = ...

local MAX = 3
local buttons = {}
local pending = false

local function NumSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
  return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end

local function SlotItem(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local i = C_Container.GetContainerItemInfo(bag, slot)
    return i and i.itemID, i and i.iconFileID
  end
  if GetContainerItemInfo then
    local icon, _, _, _, _, _, _, _, _, id = GetContainerItemInfo(bag, slot)
    return id, icon
  end
end

local function ItemCount(id)
  if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) end
  return GetItemCount and GetItemCount(id) or 0
end

-- benutzbare Gegenstände der Kategorie "Quest" (classID 12) in den Taschen
local function FindQuestItems()
  local list, seen = {}, {}
  for bag = 0, (NUM_BAG_SLOTS or 4) do
    for slot = 1, NumSlots(bag) do
      local id, icon = SlotItem(bag, slot)
      if id and not seen[id] then
        seen[id] = true
        local classID = select(6, (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(id))
        local spell = (C_Item and C_Item.GetItemSpell or GetItemSpell)(id)
        if classID == 12 and spell then
          list[#list + 1] = { id = id, icon = icon }
        end
      end
    end
  end
  return list
end

local holder
local function Anchor()
  if not holder then
    holder = CreateFrame("Frame", "DGQuestItemHolder", UIParent)
    holder:SetSize(40, 40 * MAX)
  end
  holder:ClearAllPoints()
  local step = _G.DungeonGuideStepFrame
  -- nicht am Schritt-Guide verankern, sondern feste Bildschirmposition daneben:
  -- sonst würde der Schritt-Guide (Größe ändert sich auch im Kampf) die geschützten Knöpfe mitziehen,
  -- und das Spiel blockiert das ("DungeonGuide wurde geblockt")
  -- links neben dem Schritt-Guide (rechts davon liegen die Aktionsleisten)
  local l, t = step and step:IsShown() and step:GetLeft(), step and step:IsShown() and step:GetTop()
  if l and t then
    local k = (step:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
    holder:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", l * k - 4, t * k)
  else
    holder:SetPoint("RIGHT", UIParent, "RIGHT", -260, 80)
  end
end

-- vom Schritt-Guide aufgerufen (verschoben/neu gezeichnet) - nur außerhalb des Kampfs
function DG.QuestItemsAnchor()
  if holder and not (InCombatLockdown and InCombatLockdown()) then pcall(Anchor) end
end

local function MakeButton(i)
  local b = CreateFrame("Button", "DGQuestItem" .. i, UIParent, "SecureActionButtonTemplate")
  b:SetSize(36, 36)
  b:RegisterForClicks("AnyUp", "AnyDown")
  b:SetAttribute("type", "item")
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  b.count:SetPoint("BOTTOMRIGHT", -2, 2)
  b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  b.cd:SetAllPoints()
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b:SetScript("OnEnter", function(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetItemByID(self.itemID)
    GameTooltip:AddLine("Quest-Gegenstand - klicken zum Benutzen", 0.4, 0.8, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:Hide()
  buttons[i] = b
  return b
end

local function Update()
  pending = false
  if InCombatLockdown and InCombatLockdown() then pending = true; return end  -- im Kampf nicht umbauen
  Anchor()
  local list = (DungeonGuideDB and DungeonGuideDB.questItems == false) and {} or FindQuestItems()
  for i = 1, MAX do
    local b = buttons[i] or MakeButton(i)
    local it = list[i]
    if it then
      b.itemID = it.id
      b:SetAttribute("item", "item:" .. it.id)
      b.icon:SetTexture(it.icon or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(it.id)))
      local n = ItemCount(it.id)
      b.count:SetText(n > 1 and n or "")
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(i - 1) * 40)
      b:Show()
    else
      b.itemID = nil
      b:Hide()
    end
  end
end

local function UpdateCooldowns()
  for _, b in ipairs(buttons) do
    if b.itemID and b:IsShown() then
      local start, dur, enable = (C_Container and C_Container.GetItemCooldown or GetItemCooldown)(b.itemID)
      if start and dur and dur > 0 and enable ~= 0 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
    end
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "QUEST_LOG_UPDATE", "PLAYER_REGEN_ENABLED",
                     "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
  if event == "BAG_UPDATE_COOLDOWN" then pcall(UpdateCooldowns); return end
  if event == "PLAYER_REGEN_ENABLED" and not pending then return end
  C_Timer.After(0.2, function() pcall(Update); pcall(UpdateCooldowns) end)
end)

-- wenn der Schritt-Guide auf- oder zugeht, Knöpfe mitnehmen
hooksecurefunc(DG, "ToggleGuide", function() C_Timer.After(0.1, function() pcall(Update) end) end)

SLASH_DGQUESTITEMS1 = "/questitems"
SlashCmdList.DGQUESTITEMS = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  DungeonGuideDB = DungeonGuideDB or {}
  if msg == "an" then DungeonGuideDB.questItems = true
  elseif msg == "aus" then DungeonGuideDB.questItems = false end
  print("|cff33ff99Alu Guide|r: Knöpfe für Quest-Gegenstände: " .. (DungeonGuideDB.questItems ~= false and "AN" or "aus") ..
    "  (/questitems an, /questitems aus)")
  pcall(Update)
end
