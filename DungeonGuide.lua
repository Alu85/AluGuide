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
-- Fenster (DG.BuildDetails für Tests)
---------------------------------------------------------------------------
DG.BuildDetails = BuildDetails
DG.GetStatus = GetStatus
local frame, listChild, detailChild, detailText, buttons, selected
local ROW_H = 20

local function Visible()
  local lvl = UnitLevel("player")
  local out = {}
  for _, d in ipairs(DG.Dungeons) do
    local show = true
    if d.raid and not DungeonGuideDB.showRaids then show = false end
    if DungeonGuideDB.hideOtherFaction and d.faction and d.faction ~= playerFaction then show = false end
    if DungeonGuideDB.onlySuitable then
      local s = GetStatus(d, lvl)
      if s == "low" or s == "high" then show = false end
    end
    if show then out[#out + 1] = d end
  end
  return out
end

local function ShowDetails(d)
  selected = d
  detailText:SetText(BuildDetails(d))
  detailChild:SetHeight(detailText:GetStringHeight() + 20)
  for _, b in ipairs(buttons) do
    if b.data == d then b.sel:Show() else b.sel:Hide() end
  end
end

local function RefreshList()
  if not frame then return end
  local lvl = UnitLevel("player")
  local list = Visible()
  for i, d in ipairs(list) do
    local b = buttons[i]
    if not b then
      b = CreateFrame("Button", nil, listChild)
      b:SetSize(230, ROW_H)
      b:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
      b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
      b.sel = b:CreateTexture(nil, "BACKGROUND")
      b.sel:SetAllPoints()
      b.sel:SetColorTexture(1, 0.82, 0, 0.25)
      b.sel:Hide()
      b.lvl = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      b.lvl:SetPoint("RIGHT", -4, 0)
      b.lvl:SetJustifyH("RIGHT")
      b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      b.label:SetPoint("LEFT", 4, 0)
      b.label:SetPoint("RIGHT", b.lvl, "LEFT", -4, 0)
      b.label:SetJustifyH("LEFT")
      b.label:SetWordWrap(false)
      b:SetScript("OnClick", function(self) ShowDetails(self.data) end)
      b:SetScript("OnEnter", function(self)
        local dd = self.data
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(dd.name)
        GameTooltip:AddLine("Bereich " .. RangeText(dd) .. "  |  optimal " .. OptText(dd), 1, 1, 1)
        local s = STATUS[GetStatus(dd, UnitLevel("player"))]
        GameTooltip:AddLine("|cff" .. s.color .. s.text .. "|r")
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      buttons[i] = b
    end
    b.data = d
    local st = STATUS[GetStatus(d, lvl)]
    b.label:SetText(Colorize(st.color, d.name) .. (d.new and Colorize("66ccff", " *") or ""))
    b.lvl:SetText(Colorize(st.color, RangeText(d)))
    b:Show()
  end
  for i = #list + 1, #buttons do buttons[i]:Hide() end
  listChild:SetHeight(math.max(1, #list * ROW_H))

  -- Auswahl halten oder ersten optimalen Dungeon wählen
  local keep
  for _, d in ipairs(list) do if d == selected then keep = d end end
  if not keep then
    for _, d in ipairs(list) do
      if GetStatus(d, lvl) == "optimal" then keep = d; break end
    end
  end
  keep = keep or list[1]
  if keep then ShowDetails(keep) else detailText:SetText("Keine Dungeons für diesen Filter.") end
  frame.TitleText:SetText("Alu Guide - Level " .. lvl .. " (" .. (playerFaction == "Horde" and "Horde" or "Allianz") .. ")")
end

local function MakeCheck(parent, label, key, x)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("BOTTOMLEFT", x, 10)
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  fs:SetText(label)
  cb:SetChecked(DungeonGuideDB[key])
  cb:SetScript("OnClick", function(self)
    DungeonGuideDB[key] = self:GetChecked() and true or false
    RefreshList()
  end)
  return cb
end

local function CreateMainFrame()
  frame = CreateFrame("Frame", "DungeonGuideFrame", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(800, 480)
  frame:SetPoint("CENTER")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetClampedToScreen(true)
  frame:SetFrameStrata("HIGH")
  tinsert(UISpecialFrames, "DungeonGuideFrame") -- ESC schließt
  frame:Hide()

  -- Liste links
  local ls = CreateFrame("ScrollFrame", "DungeonGuideListScroll", frame, "UIPanelScrollFrameTemplate")
  ls:SetPoint("TOPLEFT", 12, -32)
  ls:SetPoint("BOTTOMLEFT", 12, 44)
  ls:SetWidth(232)
  listChild = CreateFrame("Frame", nil, ls)
  listChild:SetSize(232, 1)
  ls:SetScrollChild(listChild)
  buttons = {}

  -- Details rechts
  local ds = CreateFrame("ScrollFrame", "DungeonGuideDetailScroll", frame, "UIPanelScrollFrameTemplate")
  ds:SetPoint("TOPLEFT", ls, "TOPRIGHT", 30, 0)
  ds:SetPoint("BOTTOMRIGHT", -32, 44)
  detailChild = CreateFrame("Frame", nil, ds)
  detailChild:SetSize(500, 1)
  ds:SetScrollChild(detailChild)
  detailText = detailChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  detailText:SetPoint("TOPLEFT", 4, -4)
  detailText:SetWidth(490)
  detailText:SetJustifyH("LEFT")
  detailText:SetJustifyV("TOP")
  detailText:SetSpacing(2)

  -- Filter unten
  MakeCheck(frame, "Nur passende", "onlySuitable", 14)
  MakeCheck(frame, "Schlachtzüge", "showRaids", 124)
  MakeCheck(frame, "Andere Fraktion aus", "hideOtherFaction", 234)
  MakeCheck(frame, "Englische Namen", "showEnglish", 384)

  -- Legende
  local leg = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  leg:SetPoint("BOTTOMRIGHT", -14, 16)
  leg:SetText(Colorize("ff4040", "zu niedrig") .. "  " .. Colorize("ff9933", "schwer") .. "  " ..
    Colorize("40ff40", "optimal") .. "  " .. Colorize("ffff40", "ok") .. "  " .. Colorize("9d9d9d", "grau"))

  frame:SetScript("OnShow", RefreshList)
end

function DG.Toggle()
  if not frame then CreateMainFrame() end
  if frame:IsShown() then frame:Hide() else frame:Show() end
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
    if button == "RightButton" and DG.ToggleGuide then DG.ToggleGuide() else DG.Toggle() end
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
    GameTooltip:AddLine("Linksklick: Dungeonguide", 1, 1, 1)
    GameTooltip:AddLine("Rechtsklick: Schritt-Guide", 1, 1, 1)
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
      print(PREFIX .. "Jetzt optimal: " .. table.concat(names, ", ") .. "  (/dg für Quests)")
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
    if frame and frame:IsShown() then C_Timer.After(0.5, RefreshList) end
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
    print(PREFIX .. "/dg - Dungeons  |  /sg - Schritt-Guide  |  /lg - Levelroute und Questlog-Übersicht  |  /dg jetzt - optimale Dungeons im Chat  |  /dg minimap - Knopf an/aus  |  /dg knopf - Knopf zurück an die Minikarte")
  else
    DG.Toggle()
  end
end
