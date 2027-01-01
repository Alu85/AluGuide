-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Hauptdatei
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local playerFaction = "Alliance"

-- Farben je nach Status
local STATUS = {
  low     = { color = "ff4040", text = "zu niedrig" },
  hard    = { color = "ff9933", text = "machbar, aber schwer" },
  optimal = { color = "40ff40", text = "OPTIMAL" },
  ok      = { color = "ffff40", text = "noch gut" },
  high    = { color = "9d9d9d", text = "zu hoch (grau)" },
}

local function GetStatus(d, lvl)
  if lvl < d.min then return "low" end
  if lvl < d.opt[1] then return "hard" end
  if lvl <= d.opt[2] then return "optimal" end
  if lvl <= d.max then return "ok" end
  return "high"
end

local function Colorize(hex, s) return "|cff" .. hex .. s .. "|r" end

local function RangeText(d)
  if d.min == d.max then return tostring(d.min) end
  return d.min .. "-" .. d.max
end

local function OptText(d)
  if d.opt[1] == d.opt[2] then return tostring(d.opt[1]) end
  return d.opt[1] .. "-" .. d.opt[2]
end

-- englischer Originalname in Klammern, nur wenn eingeschaltet
local function EnName(en)
  if en and DungeonGuideDB.showEnglish then return Colorize("9d9d9d", " (" .. en .. ")") end
  return ""
end

local function FactionOK(f)
  if not f then return true end
  if f == "A" then f = "Alliance" elseif f == "H" then f = "Horde" end
  return f == playerFaction
end

---------------------------------------------------------------------------
-- Detailtext
---------------------------------------------------------------------------
local function BuildDetails(d)
  local lvl = UnitLevel("player")
  local st = STATUS[GetStatus(d, lvl)]
  local t = {}
  local function add(s) t[#t + 1] = s end

  add("|cffffd100" .. d.name .. "|r")
  local sub = {}
  if DungeonGuideDB.showEnglish then sub[#sub + 1] = Colorize("9d9d9d", "engl.: " .. d.en) end
  if d.raid then sub[#sub + 1] = Colorize("9d9d9d", "Schlachtzug") end
  if d.new then sub[#sub + 1] = Colorize("66ccff", "NEU in WoW Forever") end
  if #sub > 0 then add(table.concat(sub, "  -  ")) end
  add(" ")
  add("|cffffd100Gebiet:|r " .. d.zone)
  add("|cffffd100Eingang:|r " .. d.entrance)
  add("|cffffd100Level-Bereich:|r " .. RangeText(d))
  add("|cffffd100Optimal:|r " .. Colorize("40ff40", OptText(d)))
  add("|cffffd100Für dich (Level " .. lvl .. "):|r " .. Colorize(st.color, st.text))
  if d.faction and d.faction ~= playerFaction then
    add(Colorize("ff4040", "Achtung: Dungeon liegt im Gebiet der gegnerischen Fraktion."))
  end

  if d.attune then
    local shown = false
    for _, a in ipairs(d.attune) do
      if FactionOK(a.f) then
        if not shown then add(" "); add("|cffff8000Zugang / Schlüssel:|r"); shown = true end
        add("|cffffffff- " .. a.n .. "|r")
        add("   " .. a.t)
      end
    end
  end

  if d.quests then
    local count = 0
    for _, q in ipairs(d.quests) do
      if FactionOK(q.f) then
        if count == 0 then add(" "); add("|cffffd100Quests - vorher abholen:|r") end
        count = count + 1
        add("|cffffffff- " .. q.n .. "|r" .. EnName(q.ne))
        add("   bei " .. Colorize("66ccff", q.g) .. EnName(q.ge) .. " - " .. q.l)
      end
    end
    if count == 0 then add(" "); add(Colorize("9d9d9d", "Keine bekannten Quests für deine Fraktion.")) end
  elseif d.new then
    add(" ")
    add(Colorize("9d9d9d", "Quests und Zugang für diesen neuen Dungeon sind noch nicht eingetragen (Data.lua)."))
  end

  if d.notes then
    add(" ")
    add("|cffffd100Tipp:|r " .. d.notes)
  end
  return table.concat(t, "\n")
end

---------------------------------------------------------------------------
-- Dungeon-Infos (DG.BuildDetails für Tests)
---------------------------------------------------------------------------
DG.BuildDetails = BuildDetails
DG.GetStatus = GetStatus
-- Das alte Dungeon-Fenster (Liste aller Dungeons) ist entfernt: Dungeons laufen jetzt über das
-- Dungeon-Quest-Fenster (/dq) und den Schritt-Guide. DG.Toggle bleibt für alte Aufrufe und öffnet /dq.
function DG.Toggle()
  if DG.ToggleDungeonQuests then DG.ToggleDungeonQuests() end
end

---------------------------------------------------------------------------
-- Minimap-Knopf (ziehbar)
---------------------------------------------------------------------------
-- Knopf frei auf dem Bildschirm platzierbar (Position wird gespeichert).
-- Ohne gespeicherte Position sitzt er außen am Rand der Minikarte.
local function UpdateMinimapPos(btn)
  btn:ClearAllPoints()
  local p = DungeonGuideDB.btnPos
  if p then
    btn:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p[1], p[2])
  else
    local a = math.rad(200)
    local r = ((Minimap:GetWidth() or 140) / 2) + 18
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
  end
end

local function CreateMinimapButton()
  local btn = CreateFrame("Button", "DungeonGuideMinimapButton", UIParent)
  btn:SetSize(32, 32)
  btn:SetFrameStrata("MEDIUM")
  btn:SetFrameLevel(8)
  btn:SetMovable(true)
  btn:SetClampedToScreen(true)
  btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = btn:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Key_14")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", 0, 1)
  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(54, 54)
  border:SetPoint("TOPLEFT")
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  btn:RegisterForDrag("LeftButton")
  btn:SetScript("OnClick", function(_, button)
    -- Linksklick: Schritt-Guide (das eigentliche Addon), Rechtsklick: Dungeon-Quests
    if button == "RightButton" then DG.Toggle() elseif DG.ToggleGuide then DG.ToggleGuide() end
  end)
  btn:SetScript("OnDragStart", function(self) self:StartMoving() end)
  btn:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
    DungeonGuideDB.btnPos = { x * s, y * s }
    UpdateMinimapPos(self)
  end)
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Alu Guide")
    GameTooltip:AddLine("Linksklick: Schritt-Guide ein/aus", 1, 1, 1)
    GameTooltip:AddLine("Rechtsklick: Dungeon-Quests", 1, 1, 1)
    GameTooltip:AddLine("Ziehen: frei auf dem Bildschirm verschieben", 1, 1, 1)
    GameTooltip:AddLine("/dg knopf - zurück an die Minikarte", 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  UpdateMinimapPos(btn)
  if DungeonGuideDB.hideMinimap then btn:Hide() end
  DG.minimapButton = btn
end

---------------------------------------------------------------------------
-- Chat-Ausgaben
---------------------------------------------------------------------------
-- Farbe nach Lage im optimalen Bereich: grün = oberes Ende (leicht), gelb = Mitte, rot = unteres Ende (schwer)
local function LevelColor(d, lvl, name)
  local lo, hi = d.opt[1], d.opt[2]
  local hex = (lvl >= hi) and "40ff40" or ((lvl <= lo) and "ff4040" or "ffd100")
  return "|cff" .. hex .. name .. "|r"
end
DG.DungeonColor = LevelColor

local function PrintOptimal(lvl, onlyNew)
  local names = {}
  for _, d in ipairs(DG.Dungeons) do
    -- Dungeons, deren Quests du schon alle gemacht hast, nicht mehr nennen
    local done = DG.DungeonDone and DG.DungeonDone(d.key, lvl)
    if not d.raid and (not d.faction or d.faction == playerFaction) and not done then
      if onlyNew then
        if d.opt[1] == lvl then names[#names + 1] = LevelColor(d, lvl, d.name) end
      elseif GetStatus(d, lvl) == "optimal" then
        names[#names + 1] = LevelColor(d, lvl, d.name)
      end
    end
  end
  if #names > 0 then
    if onlyNew then
      print(PREFIX .. "Jetzt optimal: " .. table.concat(names, ", ") .. "  (/dq für Quests)")
    else
      print(PREFIX .. "Optimal für Level " .. lvl .. ": " .. table.concat(names, ", "))
    end
  elseif not onlyNew then
    print(PREFIX .. "Für Level " .. lvl .. " gibt es gerade keinen optimalen Dungeon.")
  end
end

---------------------------------------------------------------------------
-- Events & Slash
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:SetScript("OnEvent", function(_, event, arg1)
  if event == "PLAYER_LOGIN" then
    DungeonGuideDB = DungeonGuideDB or {}
    if DungeonGuideDB.showRaids == nil then DungeonGuideDB.showRaids = true end
    if DungeonGuideDB.hideOtherFaction == nil then DungeonGuideDB.hideOtherFaction = false end
    playerFaction = UnitFactionGroup("player") or "Alliance"
    -- nach Level sortieren, Raids ans Ende
    for i, d in ipairs(DG.Dungeons) do d._idx = i end
    table.sort(DG.Dungeons, function(a, b)
      if (a.raid or false) ~= (b.raid or false) then return not a.raid end
      if a.min ~= b.min then return a.min < b.min end
      return a._idx < b._idx
    end)
    CreateMinimapButton()
    PrintOptimal(UnitLevel("player"), false)
  elseif event == "PLAYER_LEVEL_UP" then
    -- arg1 = neues Level (UnitLevel ist hier evtl. noch alt)
    PrintOptimal(arg1, true)
  end
end)

SLASH_DUNGEONGUIDE1 = "/dg"
SLASH_DUNGEONGUIDE2 = "/dungeonguide"
SlashCmdList.DUNGEONGUIDE = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "jetzt" or msg == "now" then
    PrintOptimal(UnitLevel("player"), false)
  elseif msg == "minimap" then
    DungeonGuideDB.hideMinimap = not DungeonGuideDB.hideMinimap
    if DungeonGuideDB.hideMinimap then DG.minimapButton:Hide() else DG.minimapButton:Show() end
  elseif msg == "knopf" or msg == "reset" then
    DungeonGuideDB.btnPos = nil
    DG.minimapButton:Show()
    UpdateMinimapPos(DG.minimapButton)
  elseif msg == "hilfe" or msg == "help" then
    print(PREFIX .. "/sg - Schritt-Guide  |  /dq - Dungeon-Quests  |  /lg - Levelroute  |  /dg jetzt - optimale Dungeons im Chat  |  /dg minimap - Knopf an/aus  |  /dg knopf - Knopf zurück an die Minikarte  |  /alu - alle Befehle")
  else
    DG.Toggle()  -- früher das alte Dungeon-Fenster, jetzt Dungeon-Quests
  end
end
