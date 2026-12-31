-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Aufzeichnung beim Spielen
-- Merkt sich beim Annehmen und Abgeben von Quests: deutschen Questnamen, Questziel,
-- deutschen NPC-Namen, NPC-Nummer und deine Position. Beim ersten Fortschritt einer
-- Quest (z. B. "1/8") außerdem den Ort, an dem man sie erledigt. Daraus werden später genauere
-- Guide-Daten gebaut. Gespeichert in DungeonGuideRecDB (SavedVariables).
local ADDON, DG = ...

local PREFIX = "|cff33ff99Aufzeichnung|r: "

local function DB()
  DungeonGuideRecDB = DungeonGuideRecDB or {}
  local db = DungeonGuideRecDB
  db.v = 1
  db.q = db.q or {}      -- pro Quest: Name, Ziel, Annahme- und Abgabeort
  db.log = db.log or {}  -- Reihenfolge, in der du gespielt hast
  if db.on == nil then db.on = true end
  return db
end

local function Round(v) return math.floor(v * 1000 + 0.5) / 10 end

-- Kartennummer und Position des Spielers (0-100)
local function Where()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
  local map = C_Map.GetBestMapForUnit("player")
  if not map then return nil end
  local pos = C_Map.GetPlayerMapPosition(map, "player")
  if not pos then return map end
  local x, y = pos:GetXY()
  if not x or (x == 0 and y == 0) then return map end
  -- auf die Zonen-Karte umrechnen (statt Unterkarte, z. B. Gebäude)
  local zone = DG.CurrentZoneMap and DG.CurrentZoneMap() or map
  if zone and zone ~= map and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos then
    local ok, cont, world = pcall(C_Map.GetWorldPosFromMapPos, map, pos)
    if ok and cont and world then
      local ok2, _, zpos = pcall(C_Map.GetMapPosFromWorldPos, cont, world, zone)
      if ok2 and zpos then
        local zx, zy = zpos:GetXY()
        if zx and zx > 0 then return zone, Round(zx), Round(zy) end
      end
    end
  end
  return map, Round(x), Round(y)
end

-- NPC/Objekt, mit dem du gerade sprichst
local function Partner()
  local guid = UnitGUID and (UnitGUID("questnpc") or UnitGUID("npc"))
  local name = UnitName and (UnitName("questnpc") or UnitName("npc"))
  if not guid then return { k = "item" } end
  local kind, _, _, _, _, id = strsplit("-", guid)
  local k = (kind == "GameObject") and "obj" or (kind == "Creature" or kind == "Vehicle") and "npc" or kind
  return { k = k, id = tonumber(id), n = name }
end

local pending = {}   -- Daten aus dem Questfenster, bis WoW Annahme/Abgabe meldet

local function Remember(kind, questID)
  local db = DB()
  if not db.on or not questID or questID == 0 then return end
  local p = pending[kind]
  if not p or (GetTime() - p.time) > 30 then p = { partner = { k = "?" } } end
  local map, x, y = Where()
  local e = db.q[questID] or {}
  e.n = p.title or e.n
  e.o = p.obj or e.o
  local spot = { k = p.partner.k, id = p.partner.id, npc = p.partner.n, m = map, x = x, y = y }
  if kind == "accept" then e.a = spot else e.t = spot end
  e.lvl = e.lvl or UnitLevel("player")
  db.q[questID] = e
  db.log[#db.log + 1] = { (kind == "accept") and "a" or "t", questID, UnitLevel("player"), map, x, y, time() }
  pending[kind] = nil
end

local function Capture(kind)
  pending[kind] = {
    time = GetTime(),
    title = GetTitleText and GetTitleText() or nil,
    obj = (kind == "accept" and GetObjectiveText) and GetObjectiveText() or nil,
    partner = Partner(),
  }
end

-- erster Fortschritt bei einer Quest: Ort zum Erledigen merken
local function Progress(arg)
  local db = DB()
  if not db.on or not arg then return end
  local id = arg
  if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
    if not C_QuestLog.GetLogIndexForQuestID(arg) and C_QuestLog.GetInfo then
      local info = C_QuestLog.GetInfo(arg)  -- ältere Clients melden den Log-Index
      id = info and info.questID
    end
  elseif GetQuestLogTitle then
    id = select(8, GetQuestLogTitle(arg))
  end
  if not id or id == 0 then return end
  local e = db.q[id] or {}
  if e.w then return end
  local map, x, y = Where()
  if not x then return end
  e.w = { m = map, x = x, y = y }
  db.q[id] = e
end

-- Gespeicherter Ort für einen Schritt (für Guide-Schritte ohne Koordinaten)
function DG.RecSpot(stepType, ids)
  local db = DungeonGuideRecDB
  if not db or not db.q or not ids then return nil end
  for _, id in ipairs(ids) do
    local e = db.q[id]
    local spot = e and ((stepType == "accept" and e.a) or (stepType == "turnin" and e.t) or (stepType == "complete" and e.w))
    if spot and spot.x then return spot end
  end
end

function DG.RecCount()
  local db = DungeonGuideRecDB
  if not db or not db.q then return 0 end
  local n = 0
  for _ in pairs(db.q) do n = n + 1 end
  return n
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("QUEST_DETAIL")      -- Questangebot offen
ev:RegisterEvent("QUEST_COMPLETE")    -- Abgabefenster offen
ev:RegisterEvent("QUEST_ACCEPTED")
ev:RegisterEvent("QUEST_TURNED_IN")
pcall(ev.RegisterEvent, ev, "QUEST_WATCH_UPDATE")  -- Fortschritt bei einem Questziel
ev:SetScript("OnEvent", function(_, event, a1, a2)
  if event == "PLAYER_LOGIN" then
    DB()
  elseif event == "QUEST_DETAIL" then
    Capture("accept")
  elseif event == "QUEST_COMPLETE" then
    Capture("turnin")
  elseif event == "QUEST_ACCEPTED" then
    -- Classic: (Log-Index, Quest-ID), neuere Clients: (Quest-ID)
    Remember("accept", a2 or a1)
  elseif event == "QUEST_TURNED_IN" then
    Remember("turnin", a1)
  elseif event == "QUEST_WATCH_UPDATE" then
    pcall(Progress, a1)
  end
end)

SLASH_DGRECORD1 = "/rec"
SlashCmdList.DGRECORD = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local db = DB()
  if msg == "aus" then
    db.on = false
    print(PREFIX .. "aus.")
  elseif msg == "an" then
    db.on = true
    print(PREFIX .. "an.")
  else
    print(PREFIX .. (db.on and "läuft" or "aus") .. " - " .. DG.RecCount() .. " Quests gespeichert, " .. #db.log ..
      " Einträge.  (/rec an, /rec aus)")
  end
end
