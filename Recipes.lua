-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Rezepte für alle Charaktere
-- * jeder Charakter merkt sich (accountweit) seine Berufe und, sobald das Berufsfenster offen war, seine Rezepte
-- * Rezept in der Tasche: kann es ein Charakter von dir noch lernen? -> behalten ("Für Name (Schneiderei)")
-- * braucht es keiner und lohnt das Auktionshaus nicht -> beim Händler verkaufen
-- /rezepte = was das Addon über deine Charaktere weiß
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

local function Chars()
  DungeonGuideDB = DungeonGuideDB or {}
  DungeonGuideDB.chars = DungeonGuideDB.chars or {}
  return DungeonGuideDB.chars
end
local function Me()
  local key = (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
  local c = Chars()
  c[key] = c[key] or { prof = {}, known = {} }
  c[key].name = UnitName("player")
  c[key].fac = UnitFactionGroup and UnitFactionGroup("player")
  c[key].realm = GetRealmName and GetRealmName()
  return c[key]
end

---------------------------------------------------------------------------
-- Berufe und bekannte Rezepte merken
---------------------------------------------------------------------------
local function ScanSkills()
  if not (GetNumSkillLines and GetSkillLineInfo) then return end
  local me = Me()
  local prof = {}
  for i = 1, GetNumSkillLines() do
    local name, isHeader, _, rank = GetSkillLineInfo(i)
    if name and not isHeader and (rank or 0) > 0 then prof[name] = rank end
  end
  if next(prof) then me.prof = prof end
end

-- Rezeptname ohne "Pläne: ", "Rezept: ", "Formel: " ...
local function BaseName(n) return (n or ""):gsub("^[^:]+:%s*", "") end

local function ScanTrade()
  local me = Me()
  local function add(n) if n and n ~= "" then me.known[n] = true end end
  if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
    for _, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
      local info = C_TradeSkillUI.GetRecipeInfo(id)
      if info and info.learned then add(info.name) end
    end
  end
  if GetNumTradeSkills and GetTradeSkillInfo then
    for i = 1, GetNumTradeSkills() do
      local name, kind = GetTradeSkillInfo(i)
      if kind ~= "header" then add(name) end
    end
  end
  if GetNumCrafts and GetCraftInfo then  -- Verzauberkunst (alter Stil)
    for i = 1, GetNumCrafts() do
      local name, _, kind = GetCraftInfo(i)
      if kind ~= "header" then add(name) end
    end
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE",
                     "TRADE_SKILL_LIST_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE", "NEW_RECIPE_LEARNED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" or event == "SKILL_LINES_CHANGED" then C_Timer.After(2, function() pcall(ScanSkills) end)
  else C_Timer.After(0.5, function() pcall(ScanTrade) end) end
end)

---------------------------------------------------------------------------
-- Wer kann ein Rezept noch brauchen?
---------------------------------------------------------------------------
-- lines = Tooltip-Texte des Rezepts; Rückgabe: Liste "Name (Beruf)" oder leer, Beruf, bekannt?
function DG.RecipeUsers(itemName, lines)
  local prof
  for _, t in ipairs(lines or {}) do
    local p = t:match("^Benötigt ([^%(]+) %(%d+%)")
    if p then prof = p:gsub("%s+$", "") break end
  end
  if not prof then return nil end  -- kein Berufsrezept erkennbar
  local base = BaseName(itemName)
  local myRealm = GetRealmName and GetRealmName()
  local users = {}
  for _, c in pairs(Chars()) do
    if (not c.realm or c.realm == myRealm) and c.prof and c.prof[prof] and not (c.known and c.known[base]) then
      users[#users + 1] = (c.name or "?") .. " (" .. prof .. ")"
    end
  end
  table.sort(users)
  return users, prof
end

-- im Tooltip: "Für: Name (Schneiderei)" bzw. "Braucht keiner deiner Charaktere"
local function TipLine(tt, data)
  if not (data and data.id and data.lines) then return end
  local _, _, _, _, _, _, _, _, _, _, _, classID = (C_Item and C_Item.GetItemInfo or GetItemInfo)(data.id)
  if classID ~= 9 then return end
  local lines = {}
  for _, l in ipairs(data.lines) do lines[#lines + 1] = l.leftText or "" end
  local users = DG.RecipeUsers(lines[1], lines)
  if not users then return end
  if #users > 0 then tt:AddLine(C("40ff40", "Für: " .. table.concat(users, ", ")))
  else tt:AddLine(C("9d9d9d", "Braucht keiner deiner Charaktere")) end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
    if tt == GameTooltip then pcall(TipLine, tt, data) end
  end)
end

local PROFS = { Alchemie = 1, Schmiedekunst = 1, Verzauberkunst = 1, Ingenieurskunst = 1, ["Kräuterkunde"] = 1,
                Lederverarbeitung = 1, Bergbau = 1, ["Kürschnerei"] = 1, Schneiderei = 1, Kochkunst = 1,
                ["Erste Hilfe"] = 1, Angeln = 1, Juwelierskunst = 1, Inschriftenkunde = 1 }

SLASH_DGREZEPTE1 = "/rezepte"
SlashCmdList.DGREZEPTE = function()
  pcall(ScanSkills)
  local myRealm = GetRealmName and GetRealmName()
  print(PREFIX .. "Berufe deiner Charaktere (für den Rezept-Schutz):")
  local any = false
  for _, c in pairs(Chars()) do
    if not c.realm or c.realm == myRealm then
      local p = {}
      for name, rank in pairs(c.prof or {}) do
        if PROFS[name] then p[#p + 1] = name .. " " .. rank end
      end
      local n = 0
      for _ in pairs(c.known or {}) do n = n + 1 end
      table.sort(p)
      print("  " .. (c.name or "?") .. ": " .. (#p > 0 and table.concat(p, ", ") or "-") .. C("9d9d9d", "  (" .. n .. " Rezepte bekannt)"))
      any = true
    end
  end
  if not any then print("  noch keine - einmal mit jedem Charakter einloggen") end
  print(C("9d9d9d", "  Öffne bei jedem Charakter einmal das Berufsfenster, damit seine Rezepte bekannt sind."))
end
