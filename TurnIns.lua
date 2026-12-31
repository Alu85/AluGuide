-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Abgaben bündeln: fertige Quests nach Abgabeort sammeln und rechtzeitig daran erinnern
-- /abgeben      = alle fertigen Quests mit Abgabeort    /abgeben weg = Wegpunkt zum nächsten Abgabeort
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

local names = {}  -- Ersatz-Namen aus den Daten (falls das Spiel den Titel noch nicht kennt)
local function QTitle(id)
  local t = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
  return (t and t ~= "") and t or names[id] or ("Quest " .. id)
end

local function ZName(a) return a and DG.ZoneNames and DG.ZoneNames[a] or "?" end

---------------------------------------------------------------------------
-- Wo wird eine Quest abgegeben?
---------------------------------------------------------------------------
local index
local function BuildIndex()
  index = {}
  local fac = UnitFactionGroup and UnitFactionGroup("player")
  for _, g in ipairs(DG.Guides or {}) do
    if not g.faction or g.faction == fac then
      for _, s in ipairs(g.steps or {}) do
        if s.t == "turnin" and s.q then
          for _, id in ipairs(s.q) do
            if not index[id] then index[id] = { npc = s.npc, z = s.z or g.area, c = s.c } end
            names[id] = names[id] or (g.names and g.names[id])
          end
        end
      end
    end
  end
  local function addList(list)
    for _, q in ipairs(list or {}) do
      if not index[q.id] and (q.en or q.ez) then
        local c = (q.ec and (q.ec[1] or 0) >= 0) and q.ec or nil  -- -1/-1 = im Dungeon
        index[q.id] = { npc = q.en, z = q.ez, c = c }
      end
      names[q.id] = names[q.id] or q.n
    end
  end
  for _, list in pairs(DG.ClassQuests or {}) do addList(list) end
  for _, list in pairs(DG.DungeonQuests or {}) do addList(list) end
end

-- deine Aufzeichnung zuerst (stimmt sicher), sonst die Daten
function DG.TurnInSpot(id)
  if DG.RecSpot then
    local r = DG.RecSpot("turnin", { id })
    if r and r.x then
      local area = DG.Travel and DG.Travel.AreaOfMap and DG.Travel.AreaOfMap(r.m)
      return { npc = r.npc, z = area, c = { r.x, r.y }, m = r.m, rec = true }
    end
  end
  if not index then BuildIndex() end
  return index[id]
end

---------------------------------------------------------------------------
-- Fertige Quests nach Abgabeort bündeln (gleiches Gebiet, nah beieinander = ein Ort)
---------------------------------------------------------------------------
-- Folgequests (mit Level) jeder Quest: aus den Schritt-Guides und den Klassen-/Dungeon-Daten
local followers, levels
local function BuildFollowers()
  followers, levels = {}, {}
  local function add(pre, id) followers[pre] = followers[pre] or {}; followers[pre][id] = true end
  for _, g in ipairs(DG.Guides or {}) do
    for id, m in pairs(g.meta or {}) do
      levels[id] = levels[id] or m.l
      for _, f in ipairs(m.fo or {}) do add(id, f) end
    end
  end
  local function addList(list)
    for _, q in ipairs(list or {}) do
      levels[q.id] = levels[q.id] or q.l
      for _, p in ipairs(q.p1 or {}) do add(p, q.id) end
      for _, p in ipairs(q.pa or {}) do add(p, q.id) end
    end
  end
  for _, list in pairs(DG.ClassQuests or {}) do addList(list) end
  for _, list in pairs(DG.DungeonQuests or {}) do addList(list) end
end

-- lohnt eine Folgequest noch (nicht grau, noch nicht erledigt)? - auch über mehrere Stufen
local function WorthFollower(id, grey, seen)
  if not followers then BuildFollowers() end
  seen = seen or {}
  if seen[id] then return false end
  seen[id] = true
  for f in pairs(followers[id] or {}) do
    if not (DG.IsQuestTurnedIn and DG.IsQuestTurnedIn(f)) then
      if (levels[f] or 0) > grey then return true end
      if WorthFollower(f, grey, seen) then return true end
    end
  end
  return false
end

-- Graue Quest, die nichts mehr bringt? Nie: Klassenquests und Vorquests für eine Folgequest, die noch lohnt.
local function IsGreyLog(id, e)
  if not (e and e.level and DG.GreyLevel) then return false end
  local grey = DG.GreyLevel(UnitLevel("player"))
  if e.level > grey then return false end
  if DG.IsClassQuest and DG.IsClassQuest(id) then return false end
  if WorthFollower(id, grey) then return false end
  -- Dungeon-Quest für einen Dungeon, der für dein Level noch passt: bleibt
  local dk = DG.QuestDungeons and DG.QuestDungeons(id)
  if dk then
    local lvl = UnitLevel("player")
    for _, d in ipairs(DG.Dungeons or {}) do
      if dk[d.key] and lvl <= (d.max or 0) then return false end
    end
  end
  return true
end
DG.IsGreyLog = IsGreyLog

-- Warum bleibt eine graue Quest? (für /aufraeumen warum)
function DG.GreyKeepReason(id)
  local grey = DG.GreyLevel(UnitLevel("player"))
  if DG.IsClassQuest and DG.IsClassQuest(id) then return "Klassenquest" end
  if WorthFollower(id, grey) then return "Vorquest für eine lohnende Folgequest" end
  if DG.QuestDungeons and DG.QuestDungeons(id) then return "Dungeon-Quest, Dungeon passt noch" end
  return nil
end

-- Questlevel aus den Addon-Daten (für Quests, die noch nicht im Log sind)
function DG.QuestLevel(id)
  if not followers then BuildFollowers() end
  return id and levels[id]
end

-- withGrey: graue Quests mitnehmen (nur wenn sie ohnehin auf dem Weg liegen)
local function Clusters(log, withGrey)
  if not index then BuildIndex() end  -- auch für die Ersatz-Namen
  local list = {}
  for id, e in pairs(log or {}) do
    if e.complete and not (DG.IsQuestTurnedIn and DG.IsQuestTurnedIn(id)) and (withGrey or not IsGreyLog(id, e)) then
      local s = DG.TurnInSpot(id)
      if s and s.z then
        local found
        for _, cl in ipairs(list) do
          if cl.z == s.z and (not cl.c or not s.c or (math.abs(cl.c[1] - s.c[1]) < 6 and math.abs(cl.c[2] - s.c[2]) < 6)) then
            found = cl
            break
          end
        end
        if not found then
          found = { z = s.z, c = s.c, m = s.m, npc = s.npc, ids = {} }
          list[#list + 1] = found
        end
        if not found.c and s.c then found.c, found.m, found.npc = s.c, s.m, s.npc end
        found.ids[#found.ids + 1] = id
      end
    end
  end
  for _, cl in ipairs(list) do table.sort(cl.ids) end
  table.sort(list, function(a, b) if #a.ids ~= #b.ids then return #a.ids > #b.ids end return a.z < b.z end)
  return list
end

local function CurArea()
  local map = DG.CurrentZoneMap and DG.CurrentZoneMap()
  return map and DG.Travel and DG.Travel.AreaOfMap(map)
end

local function Describe(cl)
  local n = #cl.ids
  local what = (n == 1) and QTitle(cl.ids[1]) or (n .. " Quests")
  return what .. " in " .. ZName(cl.z) .. (cl.npc and (" bei " .. cl.npc) or "") ..
    (cl.c and (" (" .. cl.c[1] .. ", " .. cl.c[2] .. ")") or "")
end

local function Target(cl)
  if not cl or not cl.c then return nil end
  return { z = cl.z, m = cl.m, c = cl.c, npc = cl.npc or "Abgabe" }
end

-- Vor dem Gebietswechsel: fertige Quests, die hier abgegeben werden
function DG.TurnInsBefore(log)
  local cur = CurArea()
  if not cur then return nil end
  for _, cl in ipairs(Clusters(log)) do
    if cl.z == cur then
      return C("40ff40", "Vorher abgeben: ") .. Describe(cl), Target(cl)
    end
  end
  return nil
end

-- Unterwegs: Abgabeorte in Gebieten, durch die der Weg führt (oder am Ziel)
function DG.TurnInsOnRoute(log, travel, targetMap)
  local cur = CurArea()
  local onWay = {}
  for _, leg in ipairs(travel or {}) do
    local a = leg.m and DG.Travel.AreaOfMap(leg.m)
    if a then onWay[a] = true end
  end
  local ta = targetMap and DG.Travel.AreaOfMap(targetMap)
  if ta then onWay[ta] = true end
  DG.RouteAreas, DG.RouteAreasTime = onWay, GetTime()  -- fürs Aufräumen: graue Botengänge auf dem Weg behalten
  local out = {}
  for _, cl in ipairs(Clusters(log, true)) do  -- auf dem Weg: auch graue Quests mitnehmen
    if cl.z ~= cur and onWay[cl.z] then out[#out + 1] = Describe(cl) end
  end
  if #out == 0 then return nil end
  return C("40ff40", "Unterwegs abgeben: ") .. table.concat(out, "; ")
end

-- Liegt die Abgabe einer Quest hier oder auf dem aktuellen Weg des Guides?
function DG.TurnInOnWay(id)
  local spot = DG.TurnInSpot(id)
  if not (spot and spot.z) then return nil end  -- unbekannt
  if spot.z == CurArea() then return true end
  if DG.RouteAreas and GetTime() - (DG.RouteAreasTime or 0) < 300 and DG.RouteAreas[spot.z] then return true end
  return false
end

-- unten im Schritt-Guide: Überblick
DG.GuideHints = DG.GuideHints or {}
table.insert(DG.GuideHints, function(lvl, log)
  local list = Clusters(log)
  if #list == 0 then return {} end
  local t, parts, cur = {}, {}, CurArea()
  local perZone, order = {}, {}  -- pro Gebiet zusammenzählen
  for _, cl in ipairs(list) do
    if cl.z == cur then
      -- steht beim Gebietswechsel schon oben ("Vorher abgeben")
      if not DG.LeavingZone then t[#t + 1] = C("40ff40", "Hier abgeben: ") .. Describe(cl) end
    else
      if not perZone[cl.z] then perZone[cl.z] = 0; order[#order + 1] = cl.z end
      perZone[cl.z] = perZone[cl.z] + #cl.ids
    end
  end
  table.sort(order, function(a, b) if perZone[a] ~= perZone[b] then return perZone[a] > perZone[b] end return a < b end)
  for _, z in ipairs(order) do parts[#parts + 1] = ZName(z) .. " " .. perZone[z] end
  if #parts > 0 then t[#t + 1] = C("40ff40", "Abgeben: ") .. C("9d9d9d", table.concat(parts, " · ") .. "  (/abgeben)") end
  return t
end)

---------------------------------------------------------------------------
-- /abgeben
---------------------------------------------------------------------------
local function LogComplete()
  local t = {}
  if C_QuestLog and C_QuestLog.GetInfo and not GetQuestLogTitle then
    for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader and info.questID then
        t[info.questID] = { complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID) or false, level = info.level }
      end
    end
  elseif GetQuestLogTitle then
    for i = 1, (GetNumQuestLogEntries() or 0) do
      local r = { GetQuestLogTitle(i) }
      if r[8] then t[r[8]] = { complete = (r[6] == 1 or r[6] == true), level = r[2] } end
    end
  end
  return t
end

SLASH_DGABGEBEN1 = "/abgeben"
SlashCmdList.DGABGEBEN = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local log = DG.WithAllExpanded and DG.WithAllExpanded(LogComplete) or LogComplete()
  local list = Clusters(log, true)
  if #list == 0 then print(PREFIX .. "Keine fertigen Quests mit bekanntem Abgabeort.") return end
  local cur = CurArea()
  table.sort(list, function(a, b)
    if (a.z == cur) ~= (b.z == cur) then return a.z == cur end
    if #a.ids ~= #b.ids then return #a.ids > #b.ids end
    return a.z < b.z
  end)
  if msg == "weg" then
    local tg = Target(list[1])
    if not tg then print(PREFIX .. "Für " .. Describe(list[1]) .. " kenne ich keinen genauen Ort.") return end
    print(PREFIX .. "Abgeben: " .. Describe(list[1]))
    if DG.Waypoint then DG.Waypoint(tg) end
    return
  end
  print(PREFIX .. "Fertig zum Abgeben (Wegpunkt zum ersten Ort: /abgeben weg):")
  for _, cl in ipairs(list) do
    print("  " .. ZName(cl.z) .. (cl.npc and (" bei " .. cl.npc) or "") .. (cl.c and (" (" .. cl.c[1] .. ", " .. cl.c[2] .. ")") or "") .. ":")
    for _, id in ipairs(cl.ids) do print("    " .. QTitle(id) .. (IsGreyLog(id, log[id]) and C("9d9d9d", " (grau)") or "")) end
  end
end
