-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Schritt-Guide (Anzeige wie bei Leveling-Guides)
-- Zeigt den nächsten Schritt (annehmen / erledigen / abgeben) und schaltet
-- automatisch weiter, sobald WoW meldet, dass der Schritt erledigt ist.
local ADDON, DG = ...

local PREFIX = "|cff33ff99Schritt-Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

local TYPES = {
  accept   = { hex = "ffd100", text = "Annehmen" },
  complete = { hex = "ff9933", text = "Erledigen" },
  turnin   = { hex = "40ff40", text = "Abgeben" },
  note     = { hex = "66ccff", text = "Hinweis" },
}

local function CharDB()
  DungeonGuideCharDB = DungeonGuideCharDB or {}
  DungeonGuideCharDB.guideDone = DungeonGuideCharDB.guideDone or {}
  DungeonGuideCharDB.guideSkip = DungeonGuideCharDB.guideSkip or {}
  return DungeonGuideCharDB
end

---------------------------------------------------------------------------
-- Quest-Status über die WoW-Schnittstelle (alte und neue Variante)
---------------------------------------------------------------------------
local function IsTurnedIn(id)
  if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then return C_QuestLog.IsQuestFlaggedCompleted(id) and true or false end
  if IsQuestFlaggedCompleted then return IsQuestFlaggedCompleted(id) and true or false end
  return false
end
DG.IsQuestTurnedIn = IsTurnedIn

local function ScanLog()
  local t = {}
  if not GetQuestLogTitle and C_QuestLog and C_QuestLog.GetInfo then
    for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader and info.questID then
        local id = info.questID
        local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id) or {}
        local open, done, total = {}, 0, 0
        for _, o in ipairs(objs) do
          total = total + 1
          if o.finished then done = done + 1 elseif o.text then open[#open + 1] = o.text end
        end
        local comp = (C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)) or (total > 0 and done == total)
        t[id] = { complete = comp and true or false, open = open, level = info.level, obj = total }
      end
    end
  else
    for i = 1, (GetNumQuestLogEntries() or 0) do
      local r = { GetQuestLogTitle(i) }
      local isHeader, isComplete, id
      if type(r[4]) == "number" then
        isHeader, isComplete = r[5], r[7]
      else
        isHeader, isComplete, id = r[4], r[6], r[8]
      end
      if not isHeader and id then
        local open, done, total = {}, 0, 0
        local n = (GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i)) or 0
        for j = 1, n do
          local text, _, fin = GetQuestLogLeaderBoard(j, i)
          total = total + 1
          if fin then done = done + 1 elseif text then open[#open + 1] = text end
        end
        t[id] = { complete = (isComplete == 1 or isComplete == true) or (total > 0 and done == total), open = open,
                  level = r[2], obj = total }
      end
    end
  end
  return t
end

-- Deutscher Questname direkt aus dem Spiel (Ersatz: englischer Name aus den Daten)
local function QTitle(guide, id)
  local t
  if C_QuestLog and C_QuestLog.GetTitleForQuestID then t = C_QuestLog.GetTitleForQuestID(id) end
  if (not t or t == "") and C_QuestLog and C_QuestLog.GetQuestInfo then t = C_QuestLog.GetQuestInfo(id) end
  if (not t or t == "") and QuestUtils_GetQuestName then t = QuestUtils_GetQuestName(id) end
  if (not t or t == "") and C_QuestLog and C_QuestLog.RequestLoadQuestByID then C_QuestLog.RequestLoadQuestByID(id) end
  if t and t ~= "" then return t end
  return (guide.names and guide.names[id]) or ("Quest " .. id)
end

local function QState(id, log)
  if IsTurnedIn(id) then return "turnedin" end
  local e = log[id]
  if e then return e.complete and "complete" or "active" end
  return "none"
end

local function QuestOK(stepType, state)
  if state == "turnedin" then return true end
  if stepType == "accept" then return state ~= "none" end
  if stepType == "complete" then return state == "complete" end
  return false
end

-- Ab welchem Questlevel es (fast) keine EP mehr gibt ("grau")
local function GreyLevel(lvl)
  if lvl <= 5 then return 0 end
  if lvl <= 39 then return lvl - math.floor(lvl / 10) - 5 end
  return lvl - math.floor(lvl / 5) - 1
end

DG.GreyLevel = GreyLevel

local function IsGrey(guide, id, lvl)
  local m = guide.meta and guide.meta[id]
  return m and m.l and m.l <= GreyLevel(lvl)
end

-- Bitmaske prüfen (Klasse/Volk)
local function HasBit(mask, n) return math.floor(mask / (2 ^ (n - 1))) % 2 == 1 end

-- Ist die Quest für deinen Charakter überhaupt gedacht (Klasse, Volk)?
local function Relevant(guide, id)
  local m = guide.meta and guide.meta[id]
  if not m then return true end
  if m.c and UnitClass then
    local _, _, classID = UnitClass("player")
    if classID and not HasBit(m.c, classID) then return false end
  end
  if m.ra and UnitRace then
    local _, _, raceID = UnitRace("player")
    if raceID and raceID <= 32 and not HasBit(m.ra, raceID) then return false end
  end
  return true
end

-- Hardcore-Modus (pro Charakter): höchstens 1 Level drüber, keine Elite/Gruppe/Dungeon
local function HC() return CharDB().hc and true or false end
local function MaxAbove() return HC() and 1 or 2 end

-- Elite-/Gruppen-/Dungeon-Kennzeichen: aus den Daten, sonst von WoW selbst
local DANGER = { [1] = "Elite", [41] = "PvP", [62] = "Schlachtzug", [81] = "Dungeon", [85] = "Heroisch", [88] = "Schlachtzug", [89] = "Schlachtzug" }
local tagCache = {}
local function DangerTag(guide, id)
  local m = guide.meta and guide.meta[id]
  if m and m.e then return DANGER[m.e] end
  if tagCache[id] == nil then
    local tag = false
    pcall(function()
      if C_QuestLog and C_QuestLog.GetQuestTagInfo then
        local info = C_QuestLog.GetQuestTagInfo(id)
        if type(info) == "table" then
          if info.isElite then tag = "Elite" elseif info.tagID and DANGER[info.tagID] then tag = DANGER[info.tagID] end
        end
      elseif GetQuestTagInfo then
        local tagID = GetQuestTagInfo(id)
        if tagID and DANGER[tagID] then tag = DANGER[tagID] end
      end
    end)
    tagCache[id] = tag
  end
  return tagCache[id] or nil
end

-- für andere Teile des Addons (z. B. automatisches Annehmen)
DG.IsHC = HC
function DG.QuestDanger(id)
  for _, g in ipairs(DG.Guides or {}) do
    if g.meta and g.meta[id] then
      local tag = DangerTag(g, id)
      if tag then return tag end
    end
  end
  return DangerTag({}, id)
end

-- Kannst du die Quest gerade annehmen? (Level, Vorquests)
local function CanAccept(guide, id, lvl)
  local m = guide.meta and guide.meta[id]
  if not m then return true end
  if (m.r or 1) > lvl then return false, "level" end
  if m.l and m.l > lvl + MaxAbove() then return false, "level" end  -- zu weit über deinem Level
  if HC() and DangerTag(guide, id) then return false, "elite" end
  if m.it then
    -- Quest startet durch einen Gegenstand: erst, wenn du ihn hast
    local n = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(m.it)) or (GetItemCount and GetItemCount(m.it)) or 0
    if n == 0 then return false, "item" end
  end
  if m.p1 then
    local any, relevant = false, false
    for _, p in ipairs(m.p1) do
      if Relevant(guide, p) then relevant = true; if IsTurnedIn(p) then any = true end end
    end
    if relevant and not any then return false, "pre" end
  end
  if m.pa then
    for _, p in ipairs(m.pa) do
      if Relevant(guide, p) and not IsTurnedIn(p) then return false, "pre" end
    end
  end
  return true
end

-- Bietet das Spiel die Quest gar nicht mehr an? (Folgequest, Hinführung, gegenseitiger Ausschluss)
local function Superseded(guide, id, log)
  local m = guide.meta and guide.meta[id]
  if not m then return false end
  local function hit(x) return IsTurnedIn(x) or (log and log[x]) and true or false end
  if m.nx and hit(m.nx) then return true end
  for _, list in ipairs({ m.fo or {}, m.bx or {}, m.ex or {} }) do
    for _, x in ipairs(list) do
      if hit(x) then return true end
    end
  end
  return false
end

local function StepKey(guide, i) return guide.key .. ":" .. i end

-- Status eines Schritts: "done", "open", "later" (Level), "wait" (Vorquest fehlt)
local function StepStatus(guide, i, log, lvl)
  local s = guide.steps[i]
  local db = CharDB()
  local key = StepKey(guide, i)
  if db.guideSkip[key] then return "done" end
  if s.t == "note" then
    if db.guideDone[key] then return "done" end
    for j = i + 1, #guide.steps do
      local s2 = guide.steps[j]
      if s2.q then
        for _, id in ipairs(s2.q) do
          if QState(id, log) ~= "none" then return "done" end
        end
      end
    end
    if (s.lvl or 0) > lvl then return "later" end
    return "open"
  end
  local open, later, wait = false, false, false
  for _, id in ipairs(s.q) do
    if Relevant(guide, id) then
      local st = QState(id, log)
      if not QuestOK(s.t, st) then
        if s.t == "accept" and (IsGrey(guide, id, lvl) or Superseded(guide, id, log)) then
          -- graue Quest lohnt nicht mehr / wird nicht mehr angeboten: nicht anzeigen
        elseif s.t == "accept" then
          local ok, why = CanAccept(guide, id, lvl)
          if ok then open = true elseif why == "level" then later = true else wait = true end
        elseif st ~= "none" then
          -- erledigen/abgeben nur für Quests, die du wirklich im Log hast
          if s.t == "complete" and (s.lvl or 0) > lvl then later = true else open = true end
        end
      end
    end
  end
  if open then return "open" end
  if later then return "later" end
  if wait then return "wait" end
  return "done"
end

local function StepDone(guide, i, log, lvl)
  return StepStatus(guide, i, log, lvl or UnitLevel("player")) == "done"
end

-- aktueller Schritt: erster offene Schritt
local function FindCurrent(guide, log, lvl)
  local later, cur, open = 0, nil, 0
  for i in ipairs(guide.steps) do
    local st = StepStatus(guide, i, log, lvl)
    if st == "open" then
      if not cur then cur = i end
      open = open + 1
    elseif st == "later" then
      later = later + 1
    end
  end
  return cur, later, open
end

-- Gebiet, in dem du gerade bist (Kartennummer der Zone)
local function CurrentZoneMap()
  if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
  local id = C_Map.GetBestMapForUnit("player")
  for _ = 1, 6 do
    if not id then return nil end
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    if not info then return id end
    if info.mapType == 3 or (Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Zone) then return id end
    if not info.parentMapID or info.parentMapID == 0 then return id end
    id = info.parentMapID
  end
  return id
end
DG.CurrentZoneMap = CurrentZoneMap

local state = {}

-- Guide passt zu deiner Fraktion?
local function MyFaction(g)
  if not g.faction then return true end
  return not UnitFactionGroup or g.faction == UnitFactionGroup("player")
end

-- Erfahrung, die eine Quest für dein Level bringt (wie WoW: ab 6 Level darunter weniger)
local function QuestXP(m, lvl)
  local base = m.x or math.floor((m.l or 1) * 75)
  local diff = lvl - (m.l or lvl)
  local f = 1
  if diff >= 10 then f = 0.1 elseif diff >= 6 then f = 1 - (diff - 5) * 0.2 end
  return math.floor(base * f)
end
DG.QuestXP = QuestXP

-- Summe der Erfahrung aller Quests eines Gebiets, die du jetzt machen kannst
local function GuideXP(g, log, lvl)
  local sum, n = 0, 0
  for id, m in pairs(g.meta or {}) do
    if Relevant(g, id) and not IsTurnedIn(id) and not IsGrey(g, id, lvl) and (m.l or 0) <= lvl + MaxAbove()
       and not DangerTag(g, id) then  -- Elite/Gruppe/Dungeon zählen nie für die Gebietswahl
      if log[id] or (CanAccept(g, id, lvl) and not Superseded(g, id, log)) then
        sum = sum + QuestXP(m, lvl)
        n = n + 1
      end
    end
  end
  return sum, n
end

local xpCache = {}
local function AllGuideXP(log, lvl)
  local now = GetTime and GetTime() or 0
  if xpCache.lvl == lvl and xpCache.t and now - xpCache.t < 5 then return xpCache.list end
  local list = {}
  for _, g in ipairs(DG.Guides or {}) do
    if MyFaction(g) then
      local xp, n = GuideXP(g, log, lvl)
      list[#list + 1] = { g = g, xp = xp, n = n }
    end
  end
  table.sort(list, function(a, b) return a.xp > b.xp end)
  xpCache = { t = now, lvl = lvl, list = list }
  return list
end
DG.AllGuideXP = AllGuideXP

-- für den Fehlerbericht: wo steht der Schritt-Guide gerade?
function DG.GuideStatus()
  local g = state.guide
  if not g then return "kein Gebiet" end
  return g.title .. ", Schritt " .. tostring(state.cur or "?") .. "/" .. #(g.steps or {}) ..
         (CharDB().activeGuide and " (selbst gewählt)" or "")
end

-- Reisezeit in Minuten zwischen zwei Karten (gemerkt für eine Minute)
local MIN_PER_QUEST = 5
local travelCache = {}
local function TravelMins(from, to)
  if not from or not to or from == to then return 0 end
  local key = from .. ">" .. to
  local c = travelCache[key]
  local now = GetTime and GetTime() or 0
  if c and now - c.t < 60 then return c.m end
  local m = 30  -- unbekannt: grob eine halbe Stunde
  if DG.Travel and DG.Travel.Route then
    local ok, legs = pcall(DG.Travel.Route, from, to)
    if ok and legs and legs.total then m = math.max(1, legs.total / 60) end
  end
  travelCache[key] = { t = now, m = m }
  return m
end

local function ActiveGuide(log, lvl)
  local db = CharDB()
  state.xpHere, state.here, state.best = nil, nil, nil
  if db.activeGuide then
    for _, g in ipairs(DG.Guides or {}) do
      if db.activeGuide == g.key then return g, "manuell" end
    end
  end
  -- Erfahrung pro Gebiet vergleichen
  local list = AllGuideXP(log, lvl)
  local map = CurrentZoneMap()
  local here
  for _, e in ipairs(list) do
    if map and e.g.map == map then here = e end
  end
  state.here = here
  -- Reisezeit einrechnen: Wertung = EP pro Minute (Questen ~MIN_PER_QUEST Min. pro Quest + Weg dorthin)
  -- So gewinnt ein etwas schwächeres Gebiet, wenn der Weg zum stärkeren viel länger dauert.
  local ranked = {}
  for _, e in ipairs(list) do
    if e.xp > 0 then
      e.mins = TravelMins(map, e.g.map)
      e.score = e.xp / ((e.n or 1) * MIN_PER_QUEST + e.mins)
      ranked[#ranked + 1] = e
    end
  end
  table.sort(ranked, function(a, b) return a.score > b.score end)
  -- bestes Gebiet, in dem es auch einen offenen Schritt gibt
  local best
  for _, e in ipairs(ranked) do
    if FindCurrent(e.g, log, lvl) then best = e; break end
  end
  state.best = best
  -- Alternative: das nächstbeste Gebiet (nicht das beste, nicht das hier) mit offenem Schritt
  state.alt = nil
  for _, e in ipairs(ranked) do
    if e ~= best and e ~= here and FindCurrent(e.g, log, lvl) then state.alt = e; break end
  end
  -- hierbleiben, solange es mindestens 75 % der Wertung des besten Gebiets bringt
  if here and here.xp > 0 and (not best or (here.score or 0) >= best.score * 0.75) and FindCurrent(here.g, log, lvl) then
    return here.g, "hier"
  end
  if best then return best.g, "vorschlag" end
  -- sonst: Gebiet aus der Levelroute
  if DG.ActiveRoute then
    for _, r in ipairs(DG.ActiveRoute()) do
      if lvl >= r.von and lvl <= r.bis then
        for _, g in ipairs(DG.Guides or {}) do
          if MyFaction(g) and r.zone:find(g.title, 1, true) and FindCurrent(g, log, lvl) then
            return g, "route"
          end
        end
      end
    end
  end
  return nil
end

-- " · ~25 Min. Weg" (nur wenn das Gebiet nicht hier ist)
local function WayMins(e)
  if not (e and e.mins and e.mins >= 1) then return "" end
  return " · ~" .. math.floor(e.mins + 0.5) .. " Min. Weg"
end


local function Num(n)
  local s = tostring(math.floor(n))
  return s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
end
-- geschätzte EP pro Stunde eines Gebiets (Questen + Weg dorthin), gerundet auf 100
local function PerHour(e)
  if not (e and e.score and e.score > 0) then return "" end
  local h = math.floor(e.score * 60 / 100 + 0.5) * 100
  return " · ~" .. Num(h) .. " EP/Std"
end

-- Schritt mit selbst aufgezeichneten Daten ergänzen (genauer als Wiki/QuestieDB)
-- Kauf-Gegenstände eines Schritts, die noch fehlen (Questziel noch offen)
local function OpenBuys(s, log)
  local out = {}
  if not (s and s.buy) then return out end
  for _, b in ipairs(s.buy) do
    local need = true
    for _, id in ipairs(s.q or {}) do
      local e = log and log[id]
      if e then
        need = false
        for _, o in ipairs(e.open or {}) do
          if o:find(b.i, 1, true) then need = true break end
        end
      end
    end
    if need then out[#out + 1] = b end
  end
  return out
end

local function Eff(guide, s)
  -- Gegenstände kaufen: Ziel ist der Händler für das nächste noch fehlende Teil
  if s and s.t == "complete" and s.buy and not s.c then
    local b = OpenBuys(s, state.log)[1]
    if b then
      local c = {}
      for k, v in pairs(s) do c[k] = v end
      c.c, c.z, c.npc = b.c, b.z, b.n
      return c
    end
  end
  if not s or not s.q or not DG.RecSpot then return s end
  local spot = DG.RecSpot(s.t, s.q)
  if not spot or not spot.x then return s end
  local c = {}
  for k, v in pairs(s) do c[k] = v end
  c.c = { spot.x, spot.y }
  c.m = spot.m
  c.z = nil
  if spot.npc then c.npc = spot.npc end
  c.rec = true
  return c
end

-- Wegpunkt setzen (TomTom, sonst WoW-Kartenmarkierung)
local lastWay
local function SetWaypoint(guide, s, quiet)
  if not s or not s.c then
    if not quiet then print(PREFIX .. "Für diesen Schritt gibt es keine Koordinaten.") end
    return
  end
  local map = s.m or (s.z and DG.ZoneMaps and DG.ZoneMaps[s.z]) or guide.map
  if not map then
    if not quiet then print(PREFIX .. "Wegpunkt nicht möglich: Karte für dieses Gebiet unbekannt (" .. tostring(s.z) .. ").") end
    return
  end
  local x, y = s.c[1] / 100, s.c[2] / 100
  local label = (s.npc or s.obj or guide.title)
  if TomTom and TomTom.AddWaypoint then
    if lastWay and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint, TomTom, lastWay) end
    local ok, uid = pcall(TomTom.AddWaypoint, TomTom, map, x, y, { title = label, persistent = false, minimap = true, world = true })
    if ok then lastWay = uid end
  elseif C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
    -- manche Karten (z. B. Städte) erlauben keine Markierung: dann die übergeordnete Karte nehmen
    if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(map) and C_Map.GetMapInfo then
      local info = C_Map.GetMapInfo(map)
      local parent = info and info.parentMapID
      if parent and C_Map.CanSetUserWaypointOnMap(parent) and C_Map.GetMapRectOnMap then
        local x1, x2, y1, y2 = C_Map.GetMapRectOnMap(map, parent)
        if x1 then map, x, y = parent, x1 + (x2 - x1) * x, y1 + (y2 - y1) * y end
      end
    end
    -- Beschriftung für den Tooltip der Kartenmarkierung (WoW selbst zeigt nur "Kartenmarkierung teilen")
    local kind = ({ accept = "Annehmen", turnin = "Abgeben", complete = "Erledigen" })[s.t]
    local qn = s.q and s.q[1] and guide.names and guide.names[s.q[1]]
    DG.WayLabel = (kind and (kind .. ": ") or "") .. (qn and (qn .. (s.npc and (" bei " .. s.npc) or "")) or label)
    local ok, err = pcall(function()
      C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
      if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
    end)
    if not ok and not quiet then print(PREFIX .. "Wegpunkt ging nicht: " .. tostring(err)) end
  end
  if not quiet then print(PREFIX .. "Wegpunkt: " .. label .. " (" .. s.c[1] .. ", " .. s.c[2] .. ")") end
end

-- Tooltip der Kartenmarkierung um "wofür" ergänzen (nur nachträglich anhängen, nichts am Kartenpin ändern)
if GameTooltip and hooksecurefunc then
  local adding = false
  hooksecurefunc(GameTooltip, "Show", function(tt)
    if adding or not DG.WayLabel then return end
    local owner = tt:GetOwner()
    if not (owner and owner.pinTemplate == "WaypointLocationPinTemplate") then return end
    if not (C_Map and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint()) then return end
    adding = true
    tt:AddLine("|cff33ff99Alu Guide:|r " .. DG.WayLabel, 1, 1, 1, true)
    tt:Show()
    adding = false
  end)
end

-- Wegpunkt für andere Teile des Addons: { z = Gebiet, c = {x, y}, npc = Name }
function DG.Waypoint(target)
  SetWaypoint({ title = target.npc or "Ziel" }, target, false)
end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local frame, title

local function ZoneLabel(guide, s)
  if s.z and DG.ZoneNames and DG.ZoneNames[s.z] then return DG.ZoneNames[s.z] end
  if s.z then return "anderes Gebiet" end
  return nil
end

local function StepLines(guide, s, log, full, lvl)
  local ty = TYPES[s.t]
  local lines = {}
  if s.t == "note" then
    lines[#lines + 1] = C(ty.hex, ty.text .. ": ") .. s.text
  else
    local names, items = {}, {}
    for _, id in ipairs(s.q) do
      if Relevant(guide, id) then
        local st = QState(id, log)
        local ok = QuestOK(s.t, st)
        local skip = (s.t ~= "accept" and st == "none")
          or (s.t == "accept" and st == "none" and (IsGrey(guide, id, lvl) or Superseded(guide, id, log)))
        local name = QTitle(guide, id)
        local m = guide.meta and guide.meta[id]
        local lv = m and m.l and C("9d9d9d", " [" .. m.l .. "]") or ""
        if full then
          if not skip then
            local note = ""
            if s.t == "accept" and not ok then
              local can, why = CanAccept(guide, id, lvl)
              if not can then
                note = C("9d9d9d", why == "level" and (" (ab Level " .. math.max(m.r or 1, (m.l or 0) - MaxAbove()) .. ")")
                  or why == "elite" and " (Elite/Gruppe - im Hardcore-Modus ausgelassen)"
                  or why == "item" and " (startet durch Gegenstand - erst finden)" or " (Vorquest fehlt)")
              end
            end
            local dtag = DangerTag(guide, id)
            local dmark = dtag and C("ff4040", " [" .. dtag .. "]") or ""
            local sub = {}
            if s.t == "complete" and not ok and log[id] then
              for _, o in ipairs(log[id].open) do
                sub[#sub + 1] = C("bbbbbb", "     - " .. o)
                -- kaufbar? dann gleich dazuschreiben, bei wem
                for _, b in ipairs(s.buy or {}) do
                  if o:find(b.i, 1, true) then
                    local zn = b.z and DG.ZoneNames and DG.ZoneNames[b.z]
                    sub[#sub + 1] = C("66ccff", "        Kaufen: " .. b.n .. (zn and (" in " .. zn) or "") ..
                                    " (" .. b.c[1] .. ", " .. b.c[2] .. ")")
                    break
                  end
                end
              end
            end
            items[#items + 1] = { ok = ok, text = (ok and C("9d9d9d", name) or name) .. lv .. dmark .. note, sub = sub }
          end
        elseif not skip then
          names[#names + 1] = name
        end
      end
    end
    if full then
      if #items == 1 then
        -- eine Quest: alles in eine Zeile
        local it = items[1]
        lines[#lines + 1] = C(ty.hex, ty.text .. ": ") .. (it.ok and C("40ff40", "[x] ") or "") .. it.text
        for _, l in ipairs(it.sub) do lines[#lines + 1] = l end
      else
        lines[#lines + 1] = C(ty.hex, ty.text .. ":")
        for _, it in ipairs(items) do
          lines[#lines + 1] = (it.ok and C("40ff40", "  [x] ") or C("ffffff", "  [ ] ")) .. it.text
          for _, l in ipairs(it.sub) do lines[#lines + 1] = l end
        end
      end
    else
      lines[#lines + 1] = C(ty.hex, ty.text .. ": ") .. table.concat(names, ", ")
    end
  end
  if full then
    local coord = s.c and (s.c[1] .. ", " .. s.c[2]) or nil
    local zone = ZoneLabel(guide, s)
    local where = {}
    if s.npc then where[#where + 1] = s.npc end
    if zone then where[#where + 1] = zone end
    if coord then where[#where + 1] = coord end
    if s.where then where[#where + 1] = s.where end
    if #where > 0 then lines[#lines + 1] = C("66ccff", "  " .. table.concat(where, " · ")) end
    if s.obj and s.t == "complete" then lines[#lines + 1] = C("bbbbbb", "  " .. s.obj) end
    if s.tip then lines[#lines + 1] = C("9d9d9d", "  Tipp: " .. s.tip) end
  end
  return lines
end

local RenderInner
local Layout
local secs = {}          -- Abschnitte: now (Jetzt), way (Weg), extra (Extras)
local lastData           -- zuletzt angezeigte Inhalte (zum Neu-Anordnen beim Breiterziehen)

local SECTIONS = {
  { key = "now",   label = "Jetzt",  icon = "Interface\\Icons\\INV_Misc_Note_01" },
  { key = "way",   label = "Weg",    icon = "Interface\\Icons\\INV_Misc_Map_01" },
  { key = "extra", label = "Extras", icon = "Interface\\Icons\\INV_Misc_Book_09" },
}

local function Compact() return DungeonGuideDB.compact and true or false end
local function Collapsed(key)
  DungeonGuideDB.collapsed = DungeonGuideDB.collapsed or {}
  if Compact() and key == "way" then return true end
  return DungeonGuideDB.collapsed[key] and true or false
end

local function Render()
  if not frame or not frame:IsShown() then return end
  local ok, err = pcall(RenderInner)
  if not ok then
    title:SetText("Schritt-Guide")
    Layout({ now = { C("ff4040", "Fehler im Schritt-Guide - bitte Screenshot an Claude schicken:"), tostring(err) } })
  end
end

RenderInner = function()
  local lvl = UnitLevel("player")
  local ok, log = pcall(function() return DG.WithAllExpanded and DG.WithAllExpanded(ScanLog) or ScanLog() end)
  if not ok then
    Layout({ now = { C("ff4040", "Fehler beim Lesen des Questlogs:"), tostring(log) } })
    return
  end
  local guide, why = ActiveGuide(log, lvl)
  state.guide, state.log = guide, log
  if not guide then
    title:SetText("Schritt-Guide")
    state.cur = nil
    Layout({ now = { C("9d9d9d", "Für Level " .. lvl .. " gibt es hier nichts mehr zu tun."),
                     C("9d9d9d", "Die Levelroute zeigt /lg route.") } })
    return
  end
  state.log = log
  local cur, later, openSteps = FindCurrent(guide, log, lvl)
  local now, way, extra, waySummary, wayTarget = {}, {}, {}, nil, nil
  -- Gebietswahl (kurz)
  if why == "vorschlag" and state.best then
    now[#now + 1] = C("ff9933", "Gebiet: " .. guide.title) .. C("9d9d9d", " · " .. Num(state.best.xp) .. " EP" .. WayMins(state.best) .. PerHour(state.best) .. ", beste Wahl")
    if state.here and not Compact() then
      now[#now + 1] = C("9d9d9d", "  hier (" .. state.here.g.title .. ") nur " .. Num(state.here.xp) .. " EP · bleiben: /sg " .. state.here.g.title)
    end
  elseif why == "hier" and state.here and not Compact() then
    -- grün = hier (gewählt), gelb = Gebiet mit mehr EP, grau = ab wann sich der Wechsel lohnt
    local line = C("40ff40", "Hier: " .. Num(state.here.xp) .. " EP") .. C("9d9d9d", PerHour(state.here))
    if state.best and state.best.g ~= guide and (state.best.score or 0) > (state.here.score or 0) then
      line = line .. C("9d9d9d", " · ") .. C("ffd100", state.best.g.title .. ": " .. Num(state.best.xp) .. " EP") ..
             C("9d9d9d", WayMins(state.best) .. PerHour(state.best) .. " · hier lohnt noch")
    else
      line = line .. C("40ff40", " · beste Wahl")
    end
    now[#now + 1] = line
  elseif why == "route" then
    now[#now + 1] = C("ff9933", "Gebiet: " .. guide.title) .. C("9d9d9d", " · aus der Levelroute")
  end
  -- alternatives Gebiet mit EP (falls du lieber woanders hinwillst)
  if (why == "vorschlag" or why == "hier") and state.alt and state.alt.g ~= guide and not Compact() then
    now[#now + 1] = C("9d9d9d", "  Alternativ: " .. state.alt.g.title .. ": " .. Num(state.alt.xp) .. " EP" ..
                    WayMins(state.alt) .. PerHour(state.alt) .. " · wechseln: /ag guide " .. state.alt.g.title)
  end
  -- deine echte EP-Rate (gemessen, Pausen zählen nicht)
  if not Compact() and DG.XPRate then
    local okR, rate, mob, eta = pcall(DG.XPRate)
    if okR and rate then
      now[#now + 1] = C("66ccff", "  Deine Rate: ") .. C("ffffff", Num(math.floor(rate / 100 + 0.5) * 100) .. " EP/Std") ..
        C("9d9d9d", " (davon Gegner " .. math.floor(mob * 100 + 0.5) .. " %)" ..
        (eta and (" · Level " .. (UnitLevel("player") + 1) .. " in ~" .. math.max(1, math.floor(eta + 0.5)) .. " Min.") or ""))
    end
  end
  -- du verlässt das Gebiet: lohnender Dungeon / fertige Quests hier zuerst
  DG.NearShownKey = nil
  if why ~= "hier" and DG.NearDungeon then
    local okN, line = pcall(DG.NearDungeon, lvl, log)
    if okN and line then now[#now + 1] = line end
  end
  state.turnTarget = nil
  DG.LeavingZone = (why ~= "hier")
  if why ~= "hier" and DG.TurnInsBefore then
    local okT, line, tgt = pcall(DG.TurnInsBefore, log)
    if okT and line then now[#now + 1] = line; state.turnTarget = tgt end
  end
  state.travel = nil
  if not cur then
    title:SetText(guide.title)
    if later > 0 then
      now[#now + 1] = C("40ff40", "Alles erledigt, was für Level " .. lvl .. " passt!")
      now[#now + 1] = C("9d9d9d", later .. " Schritt(e) kommen später mit höherem Level.")
    else
      now[#now + 1] = C("40ff40", "Gebiet komplett erledigt!")
    end
  else
    -- Titel: bist du nicht im Zielgebiet, "Hier -> Ziel" anzeigen
    local place = guide.title
    local hereMap = CurrentZoneMap()
    if hereMap and guide.map and hereMap ~= guide.map and DG.Travel and DG.Travel.AreaOfMap then
      local ha = DG.Travel.AreaOfMap(hereMap)
      local hn = ha and DG.ZoneNames and DG.ZoneNames[ha]
      if hn then place = hn .. " -> " .. guide.title end
    end
    title:SetText((HC() and C("ff4040", "[HC] ") or "") .. place .. "  " .. C("9d9d9d", "(noch " .. (openSteps or 0) .. (openSteps == 1 and " Aufgabe" or " Aufgaben") .. ")"))
    local step = Eff(guide, guide.steps[cur])
    -- Wegweiser
    local travel
    local curMap = CurrentZoneMap()
    local stepMap = step.m or (step.z and DG.ZoneMaps and DG.ZoneMaps[step.z]) or guide.map
    if DG.Travel and curMap and stepMap and curMap ~= stepMap then
      local okT, legs = pcall(DG.Travel.Route, curMap, stepMap, step.c)
      if okT and legs then travel = legs end
    end
    state.travel = travel
    if travel then
      local zn = DG.ZoneNames and DG.ZoneNames[DG.Travel.AreaOfMap(stepMap) or 0] or guide.title
      local mins = travel.total and ("~" .. math.max(1, math.floor(travel.total / 60 + 0.5)) .. " Min.") or ""
      local arts = {}
      for _, leg in ipairs(travel) do
        local a = ({ fuss = "zu Fuß", flug = "Flug", schiff = "Schiff", zeppelin = "Zeppelin", tram = "Tiefenbahn",
                     portal = "Portal", luftschiff = "Luftschiff", ruhestein = "Ruhestein" })[leg.art] or leg.art
        arts[#arts + 1] = a
      end
      waySummary = "nach " .. zn .. " " .. mins .. ": " .. table.concat(arts, " > ")
      wayTarget = "nach " .. zn .. (step.npc and (" zu " .. step.npc) or "") .. " " .. mins
      for i, leg in ipairs(travel) do
        if i > 6 then break end
        way[#way + 1] = C("ffd100", i .. ". ") .. leg.text
      end
      if DG.TurnInsOnRoute then
        local okR, line = pcall(DG.TurnInsOnRoute, log, travel, stepMap)
        if okR and line then way[#way + 1] = line end
      end
      if travel.unknown then
        way[#way + 1] = C("ff9933", "Flugpunkte noch unbekannt: einmal die Flugkarte beim Flugmeister öffnen.")
      end
    end
    for _, l in ipairs(StepLines(guide, step, log, true, lvl)) do now[#now + 1] = l end
    if step.rec then now[#now + 1] = C("9d9d9d", "  (Ort aus deiner Aufzeichnung)") end
    if step.q then
      for _, id in ipairs(step.q) do
        local dtag = DangerTag(guide, id)
        if dtag and log[id] and QState(id, log) ~= "turnedin" then
          now[#now + 1] = C("ff4040", "  Achtung: " .. dtag .. "-Quest - nur in Gruppe angehen!")
          break
        end
      end
    end
    -- die nächsten zwei Schritte in einer Zeile
    if not Compact() then
      -- gleiche Schritt-Arten zusammenfassen: "Danach: Annehmen: A, B"
      local nxt, count = {}, 0
      for i = cur + 1, #guide.steps do
        if count >= 2 then break end
        if StepStatus(guide, i, log, lvl) == "open" then
          local s2 = guide.steps[i]
          local names = {}
          if s2.t == "note" then names[1] = s2.text else
            for _, id in ipairs(s2.q or {}) do
              if Relevant(guide, id) and not IsGrey(guide, id, lvl)
                 and not (s2.t == "accept" and Superseded(guide, id, log)) then names[#names + 1] = QTitle(guide, id) end
            end
          end
          if #names > 0 then
            local last = nxt[#nxt]
            if last and last.t == s2.t then
              for _, n in ipairs(names) do last.names[#last.names + 1] = n end
            else
              nxt[#nxt + 1] = { t = s2.t, names = names }
            end
            count = count + 1
          end
        end
      end
      if #nxt > 0 then
        local parts = {}
        for _, e in ipairs(nxt) do
          parts[#parts + 1] = C(TYPES[e.t].hex, TYPES[e.t].text .. ": ") .. C("bbbbbb", table.concat(e.names, ", "))
        end
        now[#now + 1] = C("9d9d9d", "Danach: ") .. table.concat(parts, C("9d9d9d", " · "))
      end
      if later > 0 then now[#now + 1] = C("9d9d9d", "(" .. later .. " Schritt(e) erst mit höherem Level)") end
    end
    -- Wegpunkt automatisch, wenn sich der Schritt ändert (Abgabe vor Reise vor Schritt)
    local key = StepKey(guide, cur)
    local target = step
    if state.turnTarget then
      key = "abgabe:" .. state.turnTarget.c[1] .. "," .. state.turnTarget.c[2]
      target = state.turnTarget
    elseif travel and travel[1].c and travel[1].art ~= "ruhestein" then
      key = "reise:" .. curMap .. ">" .. stepMap .. ":" .. travel[1].c[1] .. "," .. travel[1].c[2]
      target = travel[1]
    end
    if key ~= state.wayKey and DungeonGuideDB.autoWay ~= false then
      state.wayKey = key
      SetWaypoint(guide, target, true)
    end
  end
  -- Hinweise anderer Teile (Klassenquests, Dungeons, Abgaben, Ruhestein)
  DG.GuideArea = guide.area
  DG.GuideStepCoords = cur and guide.steps[cur] and guide.steps[cur].c or nil
  if not Compact() then
    for _, fn in ipairs(DG.GuideHints or {}) do
      local okH, lines = pcall(fn, lvl, log)
      if okH and lines then for _, l in ipairs(lines) do extra[#extra + 1] = l end end
    end
  end
  state.cur = cur
  -- Symbol "Aufräumen" nur zeigen, wenn es graue Quests / Questreste gibt
  if frame.cleanBtn then
    local okC, list, names = false, nil, nil
    if DG.CleanupCandidates then okC, list, names = pcall(DG.CleanupCandidates, log) end
    if okC and list and #list > 0 then
      frame.cleanBtn.count:SetText(#list)
      frame.cleanBtn.names = names
      frame.cleanBtn:Show()
    else
      frame.cleanBtn:Hide()
    end
    if frame.UpdateIcons then frame.UpdateIcons() end
  end
  Layout({ now = now, way = way, extra = extra, waySummary = waySummary, wayTarget = wayTarget })
  if DG.QuestItemsAnchor then DG.QuestItemsAnchor() end
end
DG.RenderGuide = Render

-- Wegpunkt des Schritt-Guides wieder setzen (z. B. nachdem ein Wegpunkt aus dem Dungeon-Fenster erledigt ist)
function DG.ResetGuideWaypoint()
  state.wayKey = nil
  if frame and frame:IsShown() then Render() end
end

-- Abschnitte untereinander anordnen
Layout = function(data)
  lastData = data
  local w = frame:GetWidth() or DungeonGuideDB.stepWidth or 340
  local y = -28
  for _, sd in ipairs(SECTIONS) do
    local sec = secs[sd.key]
    local lines = data[sd.key] or {}
    if #lines == 0 then
      sec.head:Hide(); sec.body:Hide()
    else
      local col = Collapsed(sd.key)
      local summary = ""
      if col then
        summary = (sd.key == "way" and data.waySummary) or (#lines .. " Zeile(n)")
      elseif sd.key == "way" and data.wayTarget then
        summary = data.wayTarget  -- aufgeklappt: wohin der Weg führt
      end
      sec.head.text:SetText("|T" .. sd.icon .. ":14:14:0:0|t " .. C("ffd100", sd.label) ..
        (summary ~= "" and C("9d9d9d", "  " .. summary) or "") ..
        C("9d9d9d", col and "  [+]" or "  [-]"))
      sec.head:SetWidth(w - 16)
      sec.head:ClearAllPoints()
      sec.head:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, y)
      sec.head:Show()
      y = y - 17
      if col then
        sec.body:Hide()
      else
        sec.body:SetWidth(w - 28)
        sec.body:SetText(table.concat(lines, "\n"))
        sec.body:ClearAllPoints()
        sec.body:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, y)
        sec.body:Show()
        y = y - sec.body:GetStringHeight() - 6
      end
    end
  end
  frame:SetHeight(-y + 60)  -- unten: Symbolzeile + Knöpfe
end

local pending = false
local function RequestRender()
  if pending then return end
  pending = true
  C_Timer.After(0.3, function() pending = false; Render() end)
end

local function NextStep()
  local g, cur = state.guide, state.cur
  if not g or not cur then return end
  local key = StepKey(g, cur)
  if g.steps[cur].t == "note" then CharDB().guideDone[key] = true
  else CharDB().guideSkip[key] = true end
  Render()
end

local function PrevStep()
  local g = state.guide
  if not g then return end
  local db = CharDB()
  local from = (state.cur or (#g.steps + 1)) - 1
  for i = from, 1, -1 do
    local key = StepKey(g, i)
    if db.guideSkip[key] or db.guideDone[key] then
      db.guideSkip[key] = nil
      db.guideDone[key] = nil
      Render()
      return
    end
  end
  print(PREFIX .. "Kein übersprungener Schritt davor.")
end

local function MakeButton(parent, text, w, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 20)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

local function SetCompact(on)
  DungeonGuideDB.compact = on and true or false
  if frame and frame.UpdateIcons then frame.UpdateIcons() end
  Render()
end

local buttons = {}
local function PlaceButtons()
  local w = frame:GetWidth() or DungeonGuideDB.stepWidth or 340
  local bw = math.floor((w - 24) / 3)
  for _, b in ipairs(buttons) do b:SetWidth(bw) end
end

local function SavePos(self)
  local x, y = self:GetCenter()
  local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
  DungeonGuideDB.stepPos = { x * s, y * s }
  self:ClearAllPoints()
  self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * s, y * s)
end

local function CreateGuideFrame()
  frame = CreateFrame("Frame", "DungeonGuideStepFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetSize(DungeonGuideDB.stepWidth or 340, 140)
  local p = DungeonGuideDB.stepPos
  if p then frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p[1], p[2]) else frame:SetPoint("TOPRIGHT", -220, -220) end
  if frame.SetBackdrop then
    frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
                        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    frame:SetBackdropColor(0, 0, 0, 0.75)
    frame:SetBackdropBorderColor(1, 0.82, 0, 0.8)
  end
  frame:SetMovable(true)
  frame:SetResizable(true)
  if frame.SetResizeBounds then frame:SetResizeBounds(260, 80, 800, 2000)
  elseif frame.SetMinResize then frame:SetMinResize(260, 80); frame:SetMaxResize(800, 2000) end
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) if not DungeonGuideDB.locked then self:StartMoving() end end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePos(self)
    if DG.QuestItemsAnchor then DG.QuestItemsAnchor() end
  end)

  title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", 10, -9)
  title:SetPoint("RIGHT", -28, 0)
  title:SetJustifyH("LEFT")
  if title.SetWordWrap then title:SetWordWrap(false) end  -- eine Zeile, zu lang = "..."
  if title.SetMaxLines then title:SetMaxLines(1) end

  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  close:SetScript("OnClick", function() DG.ToggleGuide() end)

  -- Symbolzeile unten (über Zurück / Wegpunkt / Weiter)
  local function SetTex(t, ...)
    for _, path in ipairs({ ... }) do
      local ok = t:SetTexture(path)
      if ok ~= false then return end   -- ältere Clients geben nichts zurück: ersten nehmen
    end
  end
  local function Icon(tip, onClick, ...)
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(22, 22)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints()
    SetTex(b.tex, ...)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b.on = b:CreateTexture(nil, "OVERLAY")      -- Rahmen, wenn eingeschaltet
    b.on:SetTexture("Interface\\Buttons\\CheckButtonHilight"); b.on:SetBlendMode("ADD")
    b.on:SetPoint("TOPLEFT", -3, 3); b.on:SetPoint("BOTTOMRIGHT", 3, -3); b.on:Hide()
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      local t = type(tip) == "function" and tip(self) or tip
      for i, l in ipairs(type(t) == "table" and t or { t }) do
        if i == 1 then GameTooltip:AddLine(l) else GameTooltip:AddLine(l, 1, 1, 1, true) end
      end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end

  -- Aufräumen (nur sichtbar, wenn es etwas gibt; Zahl auf dem Symbol)
  -- eigenes Bestätigungsfenster (NICHT das Popup-System des Spiels: das würde es "verunreinigen",
  -- und das Spiel blockiert danach z. B. ESC -> "DungeonGuide wurde geblockt")
  local function Confirm(text, onYes)
    local d = frame.confirm
    if not d then
      d = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
      d:SetWidth(360); d:SetPoint("TOP", UIParent, "TOP", 0, -140); d:SetFrameStrata("DIALOG")
      d:EnableMouse(true)
      if d.SetBackdrop then
        d:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                        tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        d:SetBackdropColor(0, 0, 0, 0.92); d:SetBackdropBorderColor(1, 0.82, 0, 0.9)
      end
      d.text = d:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      d.text:SetPoint("TOP", 0, -14); d.text:SetWidth(330); d.text:SetJustifyH("CENTER")
      d.yes = CreateFrame("Button", nil, d, "UIPanelButtonTemplate"); d.yes:SetSize(120, 22); d.yes:SetText("Ja, aufräumen")
      d.yes:SetPoint("BOTTOMRIGHT", d, "BOTTOM", -6, 12)
      d.no = CreateFrame("Button", nil, d, "UIPanelButtonTemplate"); d.no:SetSize(120, 22); d.no:SetText("Nein")
      d.no:SetPoint("BOTTOMLEFT", d, "BOTTOM", 6, 12)
      d.no:SetScript("OnClick", function() d:Hide() end)
      frame.confirm = d
    end
    d.text:SetText(text)
    d.yes:SetScript("OnClick", function() d:Hide(); onYes() end)
    d:SetHeight(d.text:GetStringHeight() + 62)
    d:Show()
  end
  local clean = Icon(function(self)
      local t = { "Aufräumen: graue Quests abbrechen / Questreste zum Löschen an den Mauszeiger" }
      for _, n in ipairs(self.names or {}) do t[#t + 1] = n end
      t[#t + 1] = "|cff9d9d9dKlassenquests, wichtige Vorquests und Abgaben auf deinem Weg bleiben.|r"
      return t
    end,
    function(self)
      Confirm("Aufräumen - graue Quests (kaum noch EP) werden abgebrochen, Questreste kommen zum Löschen an den Mauszeiger:\n\n" ..
              table.concat(self.names or {}, "\n") .. "\n\nWirklich?",
              function() SlashCmdList.DGCLEANUP("jetzt"); C_Timer.After(1, Render) end)
    end,
    "Interface\\Icons\\Spell_Holy_DispelMagic")
  clean.count = clean:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  clean.count:SetPoint("BOTTOMRIGHT", -1, 1)
  clean:Hide()
  frame.cleanBtn = clean

  local lock = Icon(function() return DungeonGuideDB.locked and { "Fenster ist fixiert", "Klicken zum Lösen (/sg fix)" }
                                                        or { "Fenster fixieren", "Nicht mehr verschieben oder in der Breite ändern (/sg fix)" } end,
    function()
      DungeonGuideDB.locked = not DungeonGuideDB.locked
      if frame.ApplyLock then frame.ApplyLock() end
      print(PREFIX .. (DungeonGuideDB.locked and "Fenster fixiert." or "Fenster gelöst - verschieben und Breite ändern geht wieder."))
    end,
    "Interface\\Icons\\INV_Misc_Key_03")
  frame.lockBtn = lock

  local bag = Icon({ "Nachkauf-Liste", "Gifte, Reagenzien usw. automatisch bis zur Sollmenge kaufen (/nachkauf)" },
    function() if DG.ToggleRestock then DG.ToggleRestock() end end,
    "Interface\\Icons\\INV_Misc_Bag_08")

  local dq = Icon({ "Dungeon-Quests", "Welche Quests du für den passenden Dungeon schon hast und wo du die übrigen abholst (/dq)" },
    function() if DG.ToggleDungeonQuests then DG.ToggleDungeonQuests() end end,
    "Interface\\Icons\\INV_Misc_Bone_ElfSkull_01", "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01")

  local trackerBtn = Icon(function() return DungeonGuideDB.trackerOpen
      and { "Questliste des Spiels ausblenden", "Die Liste \"Alle Ziele\" rechts unsichtbar machen (/sg questliste zu)" }
      or { "Questliste des Spiels einblenden", "Die Liste \"Alle Ziele\" rechts wieder zeigen (/sg questliste auf)" } end,
    function() if DG.ToggleTracker then DG.ToggleTracker() end; frame.UpdateIcons() end,
    "Interface\\Icons\\INV_Scroll_03")

  local compact = Icon(function() return Compact() and { "Volle Ansicht", "Alle Abschnitte zeigen (/sg voll)" }
                                                 or { "Kompakt-Modus", "Nur der nächste Schritt und der Weg in einer Zeile (/sg kompakt)" } end,
    function() SetCompact(not Compact()) end,
    "Interface\\Buttons\\UI-MinusButton-Up")

  local bug = Icon({ "Fehler melden", "Bericht mit den letzten Fehlern zum Kopieren und Weiterschicken (/ag fehler)" },
    function() if DG.ShowSupport then DG.ShowSupport() end end,
    "Interface\\Icons\\INV_Misc_Note_01")

  local reload = Icon({ "Oberfläche neu laden", "wie /reload" },
    function()
      if InCombatLockdown and InCombatLockdown() then print(PREFIX .. "Im Kampf kein Neuladen - bitte danach.") return end
      ReloadUI()
    end,
    "Interface\\Buttons\\UI-RefreshButton", "Interface\\Icons\\INV_Misc_PocketWatch_01")

  -- Anordnung: Aufräumen zuerst (wenn sichtbar), dann die festen Symbole
  frame.UpdateIcons = function()
    local x = 10
    local list = { clean, lock, bag, dq, trackerBtn, compact, bug, reload }
    for _, b in ipairs(list) do
      if b:IsShown() or b ~= clean then
        b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, 30)
        x = x + 27
      end
    end
    if DungeonGuideDB.locked then lock.on:Show() else lock.on:Hide() end
    if DungeonGuideDB.trackerOpen then trackerBtn.on:Show() else trackerBtn.on:Hide() end
    if Compact() then compact.on:Show(); SetTex(compact.tex, "Interface\\Buttons\\UI-PlusButton-Up")
    else compact.on:Hide(); SetTex(compact.tex, "Interface\\Buttons\\UI-MinusButton-Up") end
  end

  -- Abschnitte (Überschrift zum Auf-/Zuklappen + Text)
  for _, sd in ipairs(SECTIONS) do
    local head = CreateFrame("Button", nil, frame)
    head:SetHeight(16)
    head.text = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    head.text:SetPoint("LEFT", 0, 0)
    head.text:SetPoint("RIGHT", 0, 0)
    head.text:SetJustifyH("LEFT")
    head:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    head:SetScript("OnClick", function()
      DungeonGuideDB.collapsed = DungeonGuideDB.collapsed or {}
      DungeonGuideDB.collapsed[sd.key] = not DungeonGuideDB.collapsed[sd.key]
      if lastData then Layout(lastData) end
    end)
    local body = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    body:SetJustifyH("LEFT")
    body:SetJustifyV("TOP")
    body:SetSpacing(2)
    secs[sd.key] = { head = head, body = body }
  end

  local back = MakeButton(frame, "< Zurück", 100, PrevStep)
  back:SetPoint("BOTTOMLEFT", 8, 7)
  local nxt = MakeButton(frame, "Weiter >", 100, NextStep)
  nxt:SetPoint("BOTTOMRIGHT", -20, 7)
  local way = MakeButton(frame, "Wegpunkt", 100, function()
    if not (state.guide and state.cur) then return end
    if state.turnTarget then SetWaypoint(state.guide, state.turnTarget)
    elseif state.travel and state.travel[1].c then SetWaypoint(state.guide, state.travel[1])
    else SetWaypoint(state.guide, Eff(state.guide, state.guide.steps[state.cur])) end
  end)
  way:SetPoint("BOTTOM", -6, 7)
  buttons = { back, way, nxt }
  PlaceButtons()

  -- Ecke unten rechts zum Breiterziehen
  local grip = CreateFrame("Button", nil, frame)
  grip:SetSize(14, 14)
  grip:SetPoint("BOTTOMRIGHT", -3, 3)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() if not DungeonGuideDB.locked then frame:StartSizing("RIGHT") end end)
  frame.grip = grip
  -- Fixierung anwenden: Ecke ausblenden, Knopf grün beschriften
  frame.ApplyLock = function()
    local locked = DungeonGuideDB.locked
    if locked then grip:Hide() else grip:Show() end
    if frame.UpdateIcons then frame.UpdateIcons() end
  end
  frame.ApplyLock()
  grip:SetScript("OnMouseUp", function()
    frame:StopMovingOrSizing()
    DungeonGuideDB.stepWidth = math.floor(frame:GetWidth())
    SavePos(frame)
    PlaceButtons()
    if lastData then Layout(lastData) end
  end)
  frame:SetScript("OnSizeChanged", function()
    PlaceButtons()
    if lastData and not frame.inLayout then
      frame.inLayout = true
      Layout(lastData)
      frame.inLayout = false
    end
  end)

  frame:SetScript("OnShow", Render)
  frame:Hide()
end

function DG.ToggleGuide()
  if not frame then CreateGuideFrame() end
  if frame:IsShown() then frame:Hide(); DungeonGuideDB.showGuide = false
  else frame:Show(); DungeonGuideDB.showGuide = true end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("QUEST_LOG_UPDATE")
ev:RegisterEvent("QUEST_ACCEPTED")
ev:RegisterEvent("QUEST_TURNED_IN")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
pcall(ev.RegisterEvent, ev, "QUEST_DATA_LOAD_RESULT")
ev:SetScript("OnEvent", function(_, event)
  if event == "QUEST_LOG_UPDATE" and DG.Suppressed and DG.Suppressed() then return end
  if event == "PLAYER_LOGIN" then
    DungeonGuideDB = DungeonGuideDB or {}
    CharDB()
    if DungeonGuideDB.showGuide ~= false then
      -- beim ersten Mal automatisch zeigen, danach wie zuletzt eingestellt
      CreateGuideFrame()
      frame:Show()
    end
  else
    RequestRender()
  end
end)

SLASH_DGSTEPGUIDE1 = "/sg"
SLASH_DGSTEPGUIDE2 = "/schritt"
SlashCmdList.DGSTEPGUIDE = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "weiter" then NextStep()
  elseif msg == "zurück" or msg == "zurueck" then PrevStep()
  elseif msg == "hc an" or msg == "hc aus" or msg == "hc" then
    if msg == "hc" then
      print(PREFIX .. "Hardcore-Modus ist " .. (HC() and "AN" or "aus") .. ".  (/sg hc an, /sg hc aus)")
    else
      CharDB().hc = (msg == "hc an")
      print(PREFIX .. "Hardcore-Modus " .. (CharDB().hc and "AN: höchstens 1 Level über dir, keine Elite-/Gruppen-/Dungeonquests."
        or "aus: Quests bis 2 Level über dir, Elite wird nur markiert."))
    end
    xpCache = {}
    Render()
  elseif msg == "questliste zu" or msg == "questliste auf" then
    DungeonGuideDB.trackerOpen = (msg == "questliste auf")
    print(PREFIX .. "Questliste des Spiels: " .. (DungeonGuideDB.trackerOpen and "eingeblendet" or "ausgeblendet") .. " (auch per Symbol unten im Schritt-Guide)")
    if DG.CollapseTracker then DG.CollapseTracker() end
    if frame and frame.UpdateIcons then frame.UpdateIcons() end
    return
  elseif msg == "fix" or msg == "fixieren" then
    if frame and frame.lockBtn then frame.lockBtn:Click() end
    return
  elseif msg == "kompakt" or msg == "voll" then
    if not frame then CreateGuideFrame() end
    SetCompact(msg == "kompakt" and not Compact() or false)
    print(PREFIX .. "Kompakt-Modus: " .. (Compact() and "AN" or "aus") .. "  (/sg kompakt schaltet um)")
  elseif msg:match("^quest") then
    -- /sg quest 164 165: ist die Quest erledigt oder im Log? (ohne /run-Skripte)
    local log = ScanLog()
    local any = false
    for id in msg:gmatch("%d+") do
      any = true
      id = tonumber(id)
      local name
      for _, g in ipairs(DG.Guides or {}) do
        if g.names and g.names[id] then name = QTitle(g, id); break end
      end
      local st = IsTurnedIn(id) and C("40ff40", "erledigt (abgegeben)")
        or (log[id] and (log[id].complete and C("40ff40", "im Log, fertig") or C("ffd100", "im Log, noch offen")))
        or C("ff4040", "nicht erledigt, nicht im Log")
      print(PREFIX .. "Quest " .. id .. (name and (" \"" .. name .. "\"") or "") .. ": " .. st)
    end
    if not any then print(PREFIX .. "Beispiel: /sg quest 164 165") end
  elseif msg == "flug" then
    if DG.Travel and DG.Travel.Report then DG.Travel.Report(function(l) print(PREFIX .. l) end) end
  elseif msg == "auto" then
    CharDB().activeGuide = nil
    print(PREFIX .. "Gebiet wird wieder automatisch gewählt.")
    Render()
  elseif msg == "weg aus" or msg == "weg an" then
    DungeonGuideDB.autoWay = (msg == "weg an")
    print(PREFIX .. "Automatische Wegpunkte: " .. (DungeonGuideDB.autoWay and "an" or "aus"))
  elseif msg ~= "" and msg ~= "reset" then
    for _, g in ipairs(DG.Guides or {}) do
      if MyFaction(g) and g.title:lower():find(msg, 1, true) then
        CharDB().activeGuide = g.key
        print(PREFIX .. "Gebiet gewählt: " .. g.title .. "  (/sg auto = wieder automatisch)")
        Render()
        return
      end
    end
    print(PREFIX .. "Kein Gebiet gefunden für: " .. msg)
  elseif msg == "reset" then
    DungeonGuideCharDB.guideDone, DungeonGuideCharDB.guideSkip = {}, {}
    print(PREFIX .. "Übersprungene Schritte zurückgesetzt.")
    Render()
  else
    DG.ToggleGuide()
  end
end

---------------------------------------------------------------------------
-- Questliste des Spiels ("Alle Ziele") aus- und einblenden - per Symbol unten im Schritt-Guide.
-- Nur über die Transparenz (SetAlpha): das "verunreinigt" nichts. Zuklappen (SetCollapsed) hat
-- dagegen vermutlich den Lua-Fehler beim Levelaufstieg ausgelöst, und in Forever klappt sie eh von selbst auf.
-- /sg questliste zu = ausblenden (Standard)   /sg questliste auf = anzeigen
---------------------------------------------------------------------------
local function TrackerFrames()
  local t = {}
  if ObjectiveTrackerFrame then t[#t + 1] = ObjectiveTrackerFrame end
  if QuestWatchFrame then t[#t + 1] = QuestWatchFrame end
  if WatchFrame then t[#t + 1] = WatchFrame end
  return t
end

local function ApplyTracker()
  local a = DungeonGuideDB.trackerOpen and 1 or 0
  for _, f in ipairs(TrackerFrames()) do
    if f.SetAlpha and f:GetAlpha() ~= a then f:SetAlpha(a) end
  end
end
DG.CollapseTracker = ApplyTracker

-- Eine frühere Version hat alle Quests aus der Liste genommen: dann ist sie leer und das Spiel zeigt sie
-- gar nicht an. Beim Einblenden in dem Fall die Quests aus dem Questlog wieder eintragen.
local function NumWatches()
  if C_QuestLog and C_QuestLog.GetNumQuestWatches then return C_QuestLog.GetNumQuestWatches() or 0 end
  if GetNumQuestWatches then return GetNumQuestWatches() or 0 end
  return 0
end
local function RewatchAll()
  local n = 0
  if C_QuestLog and C_QuestLog.AddQuestWatch and C_QuestLog.GetInfo and not GetQuestLogTitle then
    for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader and info.questID and not info.isHidden then
        if pcall(C_QuestLog.AddQuestWatch, info.questID) then n = n + 1 end
      end
    end
  elseif AddQuestWatch and GetQuestLogTitle then
    for i = 1, (GetNumQuestLogEntries() or 0) do
      local r = { GetQuestLogTitle(i) }
      if r[1] and not r[4] then if pcall(AddQuestWatch, i) then n = n + 1 end end
    end
  end
  return n
end

function DG.ToggleTracker()
  DungeonGuideDB.trackerOpen = not DungeonGuideDB.trackerOpen
  if DungeonGuideDB.trackerOpen and NumWatches() == 0 then
    local n = DG.WithAllExpanded and DG.WithAllExpanded(RewatchAll) or RewatchAll()
    if n > 0 then print(PREFIX .. "Questliste war leer - " .. n .. " Quest(s) aus dem Questlog wieder eingetragen.") end
  end
  ApplyTracker()
  print(PREFIX .. "Questliste des Spiels " .. (DungeonGuideDB.trackerOpen and "eingeblendet." or "ausgeblendet."))
end

local trk = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_ACCEPTED", "QUEST_WATCH_LIST_CHANGED", "PLAYER_LEVEL_UP" }) do
  pcall(trk.RegisterEvent, trk, e)
end
trk:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_ENTERING_WORLD" and not DungeonGuideDB.trackerCvarFixed then
    -- die Version davor hatte das automatische Eintragen abgeschaltet: wieder wie vom Spiel vorgesehen
    DungeonGuideDB.trackerCvarFixed = true
    if SetCVar and not (InCombatLockdown and InCombatLockdown()) then
      for _, cv in ipairs({ "autoQuestWatch", "autoQuestProgress" }) do
        if GetCVar(cv) == "0" then pcall(SetCVar, cv, "1") end
      end
    end
  end
  C_Timer.After(0.5, ApplyTracker)
end)
