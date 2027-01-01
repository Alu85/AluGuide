-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Levelguide / Questlog-Berater
-- Liest dein Questlog aus (deutsche Originalnamen aus dem Client) und sagt dir,
-- was du jetzt in welcher Reihenfolge erledigen solltest. Dazu die Levelroute.
local ADDON, DG = ...

local PREFIX = "|cff33ff99Levelguide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

local COLORS = {
  red    = { hex = "ff4040", text = "zu schwer" },
  orange = { hex = "ff9933", text = "schwer" },
  yellow = { hex = "ffff40", text = "passend" },
  green  = { hex = "40ff40", text = "leicht" },
  grey   = { hex = "9d9d9d", text = "grau (kaum EP)" },
}

-- Ab welchem Questlevel es (fast) keine EP mehr gibt
local function GreyLevel(lvl)
  if lvl <= 5 then return 0 end
  if lvl <= 39 then return lvl - math.floor(lvl / 10) - 5 end
  return lvl - math.floor(lvl / 5) - 1
end

local function QuestColor(qlvl, plvl)
  local d = qlvl - plvl
  if d >= 5 then return "red" end
  if d >= 3 then return "orange" end
  if d >= -2 then return "yellow" end
  if qlvl > GreyLevel(plvl) then return "green" end
  return "grey"
end

---------------------------------------------------------------------------
-- Questlog lesen (funktioniert mit alter und neuer GetQuestLogTitle-Variante)
---------------------------------------------------------------------------
-- Neue API (C_QuestLog), wie im modernen Client
local function ReadQuestLogModern()
  local quests, collapsed = {}, false
  local zone = "?"
  local n = C_QuestLog.GetNumQuestLogEntries() or 0
  for i = 1, n do
    local info = C_QuestLog.GetInfo(i)
    if info and info.title and not info.isHidden then
      if info.isHeader then
        zone = info.title
        if info.isCollapsed then collapsed = true end
      elseif not info.isTask and not info.isBounty then
        local id = info.questID
        local open, total, done = {}, 0, 0
        local objs = (id and C_QuestLog.GetQuestObjectives) and C_QuestLog.GetQuestObjectives(id) or {}
        for _, o in ipairs(objs) do
          total = total + 1
          if o.finished then done = done + 1 elseif o.text then open[#open + 1] = o.text end
        end
        local complete = (id and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)) or (total > 0 and done == total)
        local failed = id and C_QuestLog.IsFailed and C_QuestLog.IsFailed(id)
        local tag
        if id and C_QuestLog.GetQuestTagInfo then
          local ti = C_QuestLog.GetQuestTagInfo(id)
          if type(ti) == "table" then tag = ti.tagName end
        end
        quests[#quests + 1] = {
          title = info.title, level = info.level or 0, zone = zone,
          group = tonumber(info.suggestedGroup) or 0, tag = tag,
          complete = complete and true or false, failed = failed and true or false, open = open,
        }
      end
    end
  end
  return quests, collapsed
end

-- Zugeklappte Gebiete im Questlog: kurz alles aufklappen, auslesen und danach
-- genau die vorher zugeklappten Gebiete wieder zuklappen (WoW zeigt Addons sonst
-- nur die sichtbaren Quests).
local function LogNum()
  if not GetQuestLogTitle and C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
    return C_QuestLog.GetNumQuestLogEntries() or 0
  end
  return (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
end

local function LogHeader(i)
  if not GetQuestLogTitle and C_QuestLog and C_QuestLog.GetInfo then
    local info = C_QuestLog.GetInfo(i)
    if info then return info.title, info.isHeader, info.isCollapsed end
    return nil
  end
  local r = { GetQuestLogTitle(i) }
  if type(r[4]) == "number" then return r[1], r[5], r[6] end
  return r[1], r[4], r[5]
end

function DG.WithAllExpanded(fn)
  if not ExpandQuestHeader or not CollapseQuestHeader then return fn() end
  local closed = {}
  local any = false
  -- alle zugeklappten Gebiete merken und aufklappen
  for _ = 1, 50 do
    local found
    for i = 1, LogNum() do
      local title, isHeader, isCollapsed = LogHeader(i)
      if isHeader and isCollapsed then found = i; closed[title or i] = true; break end
    end
    if not found then break end
    any = true
    ExpandQuestHeader(found)
  end
  if not any then return fn() end
  DG.suppressUntil = (GetTime and GetTime() or 0) + 1
  local res = { pcall(fn) }
  -- wieder zuklappen (von hinten, damit die Nummern stimmen)
  for i = LogNum(), 1, -1 do
    local title, isHeader, isCollapsed = LogHeader(i)
    if isHeader and not isCollapsed and closed[title or i] then CollapseQuestHeader(i) end
  end
  DG.suppressUntil = (GetTime and GetTime() or 0) + 1
  if not res[1] then error(res[2], 0) end
  return select(2, unpack(res))
end

-- eigene Auf-/Zuklapp-Aktionen lösen Questlog-Events aus: kurz ignorieren
function DG.Suppressed()
  return DG.suppressUntil and GetTime and GetTime() < DG.suppressUntil
end

local function ReadQuestLogRaw()
  if not GetQuestLogTitle and C_QuestLog and C_QuestLog.GetInfo then
    return ReadQuestLogModern()
  end
  local quests, collapsed = {}, false
  local zone = "?"
  local n = GetNumQuestLogEntries() or 0
  for i = 1, n do
    local r = { GetQuestLogTitle(i) }
    local title, level = r[1], r[2] or 0
    local group, isHeader, isCollapsed, isComplete, tag
    if type(r[4]) == "number" then
      -- alte Variante: title, level, tag, group, isHeader, isCollapsed, isComplete
      tag, group, isHeader, isCollapsed, isComplete = r[3], r[4], r[5], r[6], r[7]
    else
      -- neue Variante: title, level, group, isHeader, isCollapsed, isComplete, freq, questID
      group, isHeader, isCollapsed, isComplete = r[3], r[4], r[5], r[6]
      local questID = r[8]
      if questID and GetQuestTagInfo then
        local _, tagName = GetQuestTagInfo(questID)
        tag = tagName
      end
    end
    if title then
      if isHeader then
        zone = title
        if isCollapsed then collapsed = true end
      else
        local open, total, done = {}, (GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i)) or 0, 0
        for j = 1, total do
          local text, _, finished = GetQuestLogLeaderBoard(j, i)
          if finished then done = done + 1 elseif text then open[#open + 1] = text end
        end
        local complete = (isComplete == 1 or isComplete == true) or (total > 0 and done == total)
        quests[#quests + 1] = {
          title = title, level = level, zone = zone,
          group = tonumber(group) or 0, tag = tag,
          complete = complete, failed = (isComplete == -1), open = open,
        }
      end
    end
  end
  return quests, collapsed
end

local function ReadQuestLog()
  return DG.WithAllExpanded(ReadQuestLogRaw)
end

local function IsGroupQuest(q)
  if q.group and q.group > 1 then return true end
  if q.tag and q.tag ~= "" then return true end -- Elite, Dungeon, Schlachtzug ...
  return false
end

---------------------------------------------------------------------------
-- Ratschlag zusammenbauen
---------------------------------------------------------------------------
-- Levelroute passend zu deiner Fraktion
local function Route()
  if UnitFactionGroup and UnitFactionGroup("player") == "Horde" and DG.RouteHorde then return DG.RouteHorde end
  return DG.Route or {}
end
DG.ActiveRoute = Route
local function FactionLabel()
  return (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "Horde" or "Allianz"
end

-- Gebiete, die du selbst als erledigt markiert hast (Knopf "Gebiet erledigt")
local function IsDone(s)
  if DungeonGuideDB.doneZones and DungeonGuideDB.doneZones[s.zone] then return true end
  -- automatisch erledigt, wenn alle Hauptquests des Gebiets abgegeben sind
  if s.quests and DG.IsQuestTurnedIn then
    for _, id in ipairs(s.quests) do
      if not DG.IsQuestTurnedIn(id) then return false end
    end
    return true
  end
  return false
end

local function CurrentRouteSteps(lvl)
  local cur, nextStep = {}, nil
  for _, s in ipairs(Route()) do
    if not IsDone(s) then
      if lvl >= s.von and lvl <= s.bis then cur[#cur + 1] = s end
      if not nextStep and s.von > lvl then nextStep = s end
    end
  end
  -- Alles für dein Level erledigt: das nächste Gebiet ist jetzt dran
  if #cur == 0 and nextStep then
    cur[1] = nextStep
    nextStep = nil
    for _, s in ipairs(Route()) do
      if not IsDone(s) and s ~= cur[1] and s.von >= cur[1].von then nextStep = s; break end
    end
  end
  return cur, nextStep
end

function DG.MarkZoneDone()
  local cur = CurrentRouteSteps(UnitLevel("player"))
  local s = cur[1]
  if not s then return end
  DungeonGuideDB.doneZones = DungeonGuideDB.doneZones or {}
  DungeonGuideDB.doneZones[s.zone] = true
  print(PREFIX .. "Erledigt: " .. s.zone .. "  (rückgängig: /lg reset)")
  if DG.RefreshLevel then DG.RefreshLevel() end
end

local function Analyze()
  local lvl = UnitLevel("player")
  local quests, collapsed = ReadQuestLog()
  local a = { turnin = {}, now = {}, group = {}, later = {}, drop = {}, failed = {}, zones = {},
              count = #quests, collapsed = collapsed, lvl = lvl }
  for _, q in ipairs(quests) do
    q.color = QuestColor(q.level, lvl)
    if q.failed then
      a.failed[#a.failed + 1] = q
    elseif q.complete then
      a.turnin[#a.turnin + 1] = q
    elseif IsGroupQuest(q) then
      a.group[#a.group + 1] = q
    elseif q.color == "red" or q.color == "orange" then
      a.later[#a.later + 1] = q
    elseif q.color == "grey" then
      a.drop[#a.drop + 1] = q
    else
      a.now[#a.now + 1] = q
      a.zones[q.zone] = (a.zones[q.zone] or 0) + 1
    end
  end
  -- Gebiete: das mit den meisten offenen Quests zuerst, dein aktuelles Gebiet bevorzugt
  local here = GetRealZoneText and GetRealZoneText() or ""
  local order = {}
  for z in pairs(a.zones) do order[#order + 1] = z end
  table.sort(order, function(x, y)
    -- wo du gerade bist, kommt immer zuerst (kein unnötiges Reisen)
    local cx, cy = a.zones[x] + (x == here and 1000 or 0), a.zones[y] + (y == here and 1000 or 0)
    if cx ~= cy then return cx > cy end
    return x < y
  end)
  a.zoneOrder, a.here = order, here
  table.sort(a.now, function(x, y) return x.level < y.level end)
  table.sort(a.later, function(x, y) return x.level < y.level end)
  table.sort(a.turnin, function(x, y) return x.zone < y.zone end)
  return a
end

local function QLine(q, withZone)
  local c = COLORS[q.color]
  local s = C(c.hex, "[" .. q.level .. "] " .. q.title)
  if withZone then s = s .. C("9d9d9d", "  - " .. q.zone) end
  return s
end

local function BuildText()
  local a = Analyze()
  local lvl = a.lvl
  local t = {}
  local function add(s) t[#t + 1] = s end

  -- Kopf
  local xp, xpMax = UnitXP("player"), UnitXPMax("player")
  local pct = (xpMax and xpMax > 0) and math.floor(xp / xpMax * 100) or 0
  local rested = GetXPExhaustion and GetXPExhaustion()
  add("|cffffd100Level " .. lvl .. "|r  -  " .. pct .. "% EP" ..
      (rested and C("66ccff", "  (Erholt: " .. rested .. " EP)") or ""))
  add(" ")

  -- Route
  local cur, nextStep = CurrentRouteSteps(lvl)
  add("|cffffd100Levelroute - hier solltest du jetzt questen:|r")
  if #cur == 0 then add(C("9d9d9d", "  (kein Eintrag für dein Level)")) end
  for _, s in ipairs(cur) do
    add(C("40ff40", "  " .. s.zone) .. C("9d9d9d", "  (" .. s.von .. "-" .. s.bis .. ")"))
    add("    Basis: " .. s.hub)
    add("    Tipp: " .. s.tipp)
    local fac = UnitFactionGroup and UnitFactionGroup("player")
    for _, g in ipairs(DG.Guides or {}) do
      if (not g.faction or g.faction == fac) and s.zone:find(g.title, 1, true) then
        add(C("66ccff", "    Schritt-Guide vorhanden: " .. g.title .. "  (Knopf 'Schritt-Guide' oder /sg)"))
        break
      end
    end
  end
  if nextStep then
    add(C("9d9d9d", "  Danach ab " .. nextStep.von .. ": ") .. nextStep.zone)
  end

  -- Dungeons
  if DG.Dungeons and DG.GetStatus then
    local names = {}
    local faction = UnitFactionGroup("player")
    for _, d in ipairs(DG.Dungeons) do
      if not d.raid and (not d.faction or d.faction == faction) and DG.GetStatus(d, lvl) == "optimal" then
        names[#names + 1] = d.name
      end
    end
    if #names > 0 then
      add(" ")
      add("|cffffd100Dungeons jetzt optimal:|r " .. C("40ff40", table.concat(names, ", ")) .. C("9d9d9d", "  (/dq)"))
    end
  end

  add(" ")
  local maxQ = (C_QuestLog and C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept())
               or MAX_QUESTS or 20
  if maxQ < a.count then maxQ = a.count end
  a.maxQ = maxQ
  add("|cffffd100Dein Questlog (" .. a.count .. "/" .. maxQ .. "):|r")
  if a.collapsed then
    add(C("ff9933", "  Hinweis: Einige Gebiete im Questlog sind zugeklappt - bitte aufklappen, sonst fehlen Quests."))
  end
  if a.count == 0 then add(C("9d9d9d", "  Keine Quests im Log. Schau in der Levelroute oben, wo du hin solltest.")) end

  -- 1. Abgeben
  if #a.turnin > 0 then
    add(" ")
    add(C("40ff40", "1. Zuerst abgeben (fertig):"))
    for _, q in ipairs(a.turnin) do add("   " .. QLine(q, true)) end
  end

  -- 2. Jetzt machen, nach Gebiet
  if #a.now > 0 then
    add(" ")
    add(C("ffd100", "2. Jetzt erledigen - in dieser Reihenfolge:"))
    for i, z in ipairs(a.zoneOrder) do
      add("   |cffffffff" .. i .. ") " .. z .. "|r" ..
          (z == a.here and C("40ff40", "  (du bist hier)") or "") ..
          C("9d9d9d", "  - " .. a.zones[z] .. " Quest(s)"))
      for _, q in ipairs(a.now) do
        if q.zone == z then
          add("      " .. QLine(q))
          for k, o in ipairs(q.open) do
            if k <= 3 then add(C("bbbbbb", "         - " .. o)) end
          end
        end
      end
    end
  end

  -- 3. Gruppe
  if #a.group > 0 then
    add(" ")
    add(C("ff9933", "3. Gruppen-/Elitequests (Gruppe suchen oder später):"))
    for _, q in ipairs(a.group) do
      add("   " .. QLine(q, true) .. (q.tag and C("9d9d9d", " (" .. q.tag .. ")") or ""))
    end
  end

  -- 4. Später
  if #a.later > 0 then
    add(" ")
    add(C("ff4040", "4. Noch zu schwer - später machen:"))
    for _, q in ipairs(a.later) do
      add("   " .. QLine(q, true) .. C("9d9d9d", "  -> ab Level " .. (q.level - 2)))
    end
  end

  -- 5. Abbrechen
  if #a.drop > 0 then
    add(" ")
    add(C("9d9d9d", "5. Abbrechen empfohlen (grau, kaum EP - außer die Belohnung lohnt sich):"))
    for _, q in ipairs(a.drop) do add("   " .. QLine(q, true)) end
  end

  if #a.failed > 0 then
    add(" ")
    add(C("ff4040", "Fehlgeschlagen (abbrechen und neu annehmen):"))
    for _, q in ipairs(a.failed) do add("   " .. QLine(q, true)) end
  end

  if a.count >= (a.maxQ or 20) - 2 then
    add(" ")
    add(C("ff9933", "Dein Questlog ist fast voll - graue Quests abbrechen, um Platz zu machen."))
  end
  return table.concat(t, "\n"), a
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local frame, child, text
local mini, miniText
local pending = false

local function BuildMiniText(a)
  local t = {}
  local cur = CurrentRouteSteps(a.lvl)
  if cur[1] then t[#t + 1] = C("40ff40", cur[1].zone) end
  local shown = 0
  for _, q in ipairs(a.turnin) do
    if shown < 3 then t[#t + 1] = C("40ff40", "Abgeben: ") .. q.title; shown = shown + 1 end
  end
  local z = a.zoneOrder[1]
  if z then
    t[#t + 1] = C("ffd100", "Als Nächstes: ") .. z
    local k = 0
    for _, q in ipairs(a.now) do
      if q.zone == z and k < 4 then t[#t + 1] = "  " .. QLine(q); k = k + 1 end
    end
  end
  if #t == 0 then t[1] = C("9d9d9d", "Nichts zu tun - neue Quests holen!") end
  return table.concat(t, "\n")
end

local function Refresh()
  pending = false
  local showMain = frame and frame:IsShown()
  local showMini = mini and mini:IsShown()
  if not showMain and not showMini then return end
  local ok, s, a = pcall(BuildText)
  local miniOk, m = false, nil
  if ok then miniOk, m = pcall(BuildMiniText, a) end
  if not ok then
    -- Fehler sichtbar machen statt leerem Fenster
    s = C("ff4040", "Fehler im Levelguide - bitte Screenshot an Claude schicken:") .. "\n\n" .. tostring(s)
    m = C("ff4040", "Fehler - siehe /lg")
  elseif not miniOk then
    m = C("ff4040", "Fehler: ") .. tostring(m)
  end
  if showMain then
    frame.TitleText:SetText("Levelguide - " .. FactionLabel() .. " - Level " .. UnitLevel("player"))
    text:SetText(s)
    child:SetHeight(text:GetStringHeight() + 20)
  end
  if showMini then
    miniText:SetText(m)
    mini:SetHeight(miniText:GetStringHeight() + 30)
  end
end

local function RequestRefresh()
  if pending then return end
  pending = true
  C_Timer.After(0.3, Refresh)
end

local function CreateMain()
  frame = CreateFrame("Frame", "DungeonGuideLevelFrame", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(560, 560)
  frame:SetPoint("CENTER", 40, -20)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetClampedToScreen(true)
  frame:SetFrameStrata("HIGH")
  tinsert(UISpecialFrames, "DungeonGuideLevelFrame")
  frame:Hide()

  local sf = CreateFrame("ScrollFrame", "DungeonGuideLevelScroll", frame, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 12, -32)
  sf:SetPoint("BOTTOMRIGHT", -32, 44)
  child = CreateFrame("Frame", nil, sf)
  child:SetSize(510, 1)
  sf:SetScrollChild(child)
  text = child:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", 4, -4)
  text:SetWidth(500)
  text:SetJustifyH("LEFT")
  text:SetJustifyV("TOP")
  text:SetSpacing(2)

  local function Btn(label, onClick, anchor)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(102, 22)
    if anchor then b:SetPoint("LEFT", anchor, "RIGHT", 4, 0) else b:SetPoint("BOTTOMLEFT", 12, 12) end
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
  end
  local b0 = Btn("Gebiet erledigt", function() DG.MarkZoneDone() end)
  local b1 = Btn("Schritt-Guide", function() if DG.ToggleGuide then DG.ToggleGuide() end end, b0)
  local b2 = Btn("Mini-Anzeige", function() DG.ToggleMini() end, b1)
  local b3 = Btn("Dungeon-Quests", function() DG.Toggle() end, b2)
  Btn("Ganze Route", function() DG.PrintRoute() end, b3)

  frame:SetScript("OnShow", Refresh)
end

local function CreateMini()
  mini = CreateFrame("Frame", "DungeonGuideMiniFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  mini:SetSize(260, 80)
  local p = DungeonGuideDB.miniPos
  if p then mini:SetPoint(p[1], UIParent, p[1], p[2], p[3]) else mini:SetPoint("RIGHT", -60, 100) end
  if mini.SetBackdrop then
    mini:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                       edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                       insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    mini:SetBackdropColor(0, 0, 0, 0.6)
  end
  mini:SetMovable(true)
  mini:EnableMouse(true)
  mini:RegisterForDrag("LeftButton")
  mini:SetScript("OnDragStart", mini.StartMoving)
  mini:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, _, x, y = self:GetPoint()
    DungeonGuideDB.miniPos = { point, x, y }
  end)
  mini:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then DG.ToggleLevel() end end)
  local title = mini:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  title:SetPoint("TOPLEFT", 8, -7)
  title:SetText("Levelguide  " .. C("9d9d9d", "(Rechtsklick: Details)"))
  miniText = mini:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  miniText:SetPoint("TOPLEFT", 8, -22)
  miniText:SetWidth(244)
  miniText:SetJustifyH("LEFT")
  miniText:SetJustifyV("TOP")
  mini:SetScript("OnShow", Refresh)
  mini:Hide()
end

function DG.ToggleLevel()
  if not frame then CreateMain() end
  if frame:IsShown() then frame:Hide() else frame:Show() end
end

function DG.ToggleMini()
  if not mini then CreateMini() end
  if mini:IsShown() then mini:Hide(); DungeonGuideDB.showMini = false
  else mini:Show(); DungeonGuideDB.showMini = true end
end

function DG.PrintRoute()
  print(PREFIX .. FactionLabel() .. "-Route:")
  local lvl = UnitLevel("player")
  for _, s in ipairs(Route()) do
    if IsDone(s) then
      print("|cff9d9d9d   " .. s.von .. "-" .. s.bis .. ": " .. s.zone .. " (erledigt)|r")
    else
      local mark = (lvl >= s.von and lvl <= s.bis) and "|cff40ff40>> " or "|cffffffff   "
      print(mark .. s.von .. "-" .. s.bis .. ": " .. s.zone .. "|r")
    end
  end
end

DG.RefreshLevel = function() Refresh() end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("QUEST_LOG_UPDATE")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:RegisterEvent("PLAYER_XP_UPDATE")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:SetScript("OnEvent", function(_, event, arg1)
  if event == "QUEST_LOG_UPDATE" and DG.Suppressed() then return end
  if event == "PLAYER_LOGIN" then
    DungeonGuideDB = DungeonGuideDB or {}
    -- Der Schritt-Guide (/sg) ist jetzt das Hauptfenster: Mini-Anzeige nicht mehr von selbst zeigen
    -- (bei Bedarf weiter mit /lg mini)
    if not DungeonGuideDB.lgRetired then
      DungeonGuideDB.lgRetired = true
      DungeonGuideDB.showMini = false
    end
    if DungeonGuideDB.showMini then
      CreateMini()
      mini:Show()
    end
  elseif event == "PLAYER_LEVEL_UP" then
    -- (keine Chat-Meldung mehr: das Gebiet wählt der Schritt-Guide nach den EP)
    RequestRefresh()
  else
    RequestRefresh()
  end
end)

SLASH_DGLEVELGUIDE1 = "/lg"
SLASH_DGLEVELGUIDE2 = "/levelguide"
SlashCmdList.DGLEVELGUIDE = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "mini" then
    DG.ToggleMini()
  elseif msg == "route" then
    DG.PrintRoute()
  elseif msg == "fertig" or msg == "erledigt" then
    DG.MarkZoneDone()
  elseif msg == "reset" then
    DungeonGuideDB.doneZones = nil
    print(PREFIX .. "Alle Gebiete wieder als offen markiert.")
    Refresh()
  elseif msg == "hilfe" or msg == "help" then
    print(PREFIX .. "/lg - Fenster  |  /lg mini - kleine Anzeige  |  /lg route - ganze Route  |  /lg fertig - aktuelles Gebiet erledigt  |  /lg reset - Markierungen löschen")
  else
    DG.ToggleLevel()
  end
end
