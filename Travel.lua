-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Wegweiser: wie kommst du vom aktuellen Gebiet ins Questgebiet?
-- Sucht den schnellsten Weg über Flugpunkte, Schiffe, Zeppeline und Fußwege.
local ADDON, DG = ...

local T = {}
DG.Travel = T

-- Flugmeister pro Gebiet (Fraktion, Name, x, y) - aus QuestieDB (Forever-Daten, GPL-3.0)
local FM = {
  [3] = { {"H","Gorrik",4,44.8} },
  [4] = { {"A","Alexandra Constantine",65.5,24.3} },
  [8] = { {"H","Breyk",46.1,54.8} },
  [10] = { {"A","Felicia Maline",77.5,44.3} },
  [11] = { {"A","Shellei Brondir",9.5,59.7} },
  [15] = { {"A","Baldruc",67.5,51.3}, {"H","Shardi",35.6,31.9} },
  [16] = { {"H","Kroum",22,49.6}, {"A","Jarrodenus",11.9,77.6} },
  [17] = { {"H","Devrak",51.5,30.3}, {"H","Omusa Thunderhorn",44.5,59.1}, {"AH","Bragok",63.1,37.2} },
  [28] = { {"A","Bibilfaz Featherwhistle",42.9,85.1} },
  [33] = { {"H","Thysta",32.5,29.4}, {"H","Gringer",26.9,77.1}, {"A","Gyll",27.5,77.8} },
  [38] = { {"A","Thorgrum Borrelson",33.9,51} },
  [40] = { {"A","Thor",56.5,52.6} },
  [44] = { {"A","Ariena Stormfeather",25.5,59.4} },
  [45] = { {"A","Cedrik Prose",45.7,46.1}, {"H","Urda",73,32.7} },
  [46] = { {"A","Borgus Stoutarm",84.3,68.3}, {"H","Vahgruk",65.7,24.2} },
  [47] = { {"H","Gorkas",81.7,81.8}, {"A","Guthrum Thunderfist",11.1,46.1} },
  [51] = { {"A","Lanie Reed",37.9,30.9}, {"H","Grisha",34.8,30.9} },
  [130] = { {"H","Karos Razok",45.6,42.6} },
  [139] = { {"A","Khaelyn Steelwing",71.8,49.6}, {"H","Georgia",70.5,47.5} },
  [141] = { {"A","Vesprystus",58.4,94} },
  [148] = { {"A","Caylais Moonfeather",36.3,45.6} },
  [267] = { {"H","Zarise",60.1,18.6}, {"A","Darla Harris",49.3,52.3} },
  [331] = { {"A","Daelyshia",34.4,48}, {"H","Andruk",12.2,33.8}, {"H","Vhulgra",73.2,61.6} },
  [357] = { {"A","Thyssiana",89.5,45.9}, {"A","Fyldren Moonfeather",30.2,43.2}, {"H","Shyn",75.5,44.4} },
  [361] = { {"H","Brakkar",34.4,54}, {"A","Mishellena",62.5,24.2} },
  [400] = { {"H","Nyse",45.1,49.1} },
  [405] = { {"A","Baritanas Skyriver",64.7,10.5}, {"H","Thalon",21.6,74.1} },
  [406] = { {"H","Tharm",45.1,59.8}, {"A","Teloren",36.4,7.2} },
  [440] = { {"A","Bera Stonehammer",51,29.3}, {"H","Bulkrek Ragefist",51.6,25.4} },
  [490] = { {"AH","Gryfe",45.2,5.8} },
  [618] = { {"A","Maethrya",62.3,36.6}, {"H","Yugrek",60.5,36.3} },
  [1377] = { {"A","Cloud Skydancer",50.6,34.5}, {"H","Runk Windtamer",48.7,36.7} },
  [1497] = { {"H","Michael Garrett",63.2,48.6} },
  [1519] = { {"A","Dungar Longdrink",71,72.5} },
  [1537] = { {"A","Gryth Thurden",55.5,47.7} },
  [1637] = { {"H","Doras",45.1,63.9} },
  [1638] = { {"H","Tal",47,49.8} },
  -- Riverglades (Forever): Flugpunkte laut Warcraft Wiki, Koordinaten noch unbekannt
  [16591] = { {"A","Burg Farholde"}, {"H","Rog'mar"} },
}
T.FM = FM

-- Kontinent pro Gebiet: 1 = Östliche Königreiche, 2 = Kalimdor, 3 = Zephras
local CONT = {}
for _, a in ipairs({ 1, 3, 4, 8, 10, 11, 12, 28, 33, 36, 38, 40, 44, 45, 46, 47, 51, 85, 130, 139, 267,
                     1497, 1519, 1537, 16591 }) do CONT[a] = 1 end
for _, a in ipairs({ 14, 15, 16, 17, 141, 148, 215, 331, 357, 361, 400, 405, 406, 440, 490, 616, 618, 1377,
                     1637, 1638, 1657, 16651 }) do CONT[a] = 2 end
CONT[16593] = 3

-- Verbindungen: a, b, Art, Hinweis (von a aus), Ort in a, Ort in b, Fraktion, nur eine Richtung, Kosten
-- Fußwege gelten in beide Richtungen; der Hinweis ist dann aus Sicht von a geschrieben.
local E = {
  -- Östliche Königreiche
  { 12, 1519, "fuss", "Nordwesten, Tor von Sturmwind" },
  { 12, 40, "fuss", "Westen" },
  { 12, 10, "fuss", "Süden" },
  { 12, 44, "fuss", "Osten" },
  { 40, 10, "fuss", "Osten" },
  { 10, 33, "fuss", "Süden" },
  { 10, 8, "fuss", "Osten, über den Gebirgspass der Totenwinde" },
  { 44, 46, "fuss", "Norden" },
  { 44, 16591, "fuss", "Osten, über den Schwarzfelspass" },
  { 46, 51, "fuss", "Nordwesten, durch den Schwarzfels" },
  { 3, 38, "fuss", "Norden" },
  { 3, 16591, "fuss", "Osten, nördlich von Twilight's Shroud" },
  { 8, 4, "fuss", "Süden" },
  { 8, 16591, "fuss", "Norden" },
  { 38, 1, "fuss", "Westen, durch den Tunnel" },
  { 38, 11, "fuss", "Norden, durch Dun Algaz" },
  { 1, 1537, "fuss", "Eingang von Eisenschmiede" },
  { 11, 45, "fuss", "Norden, über die Thandolbrücke" },
  { 45, 267, "fuss", "Westen" },
  { 45, 47, "fuss", "Norden" },
  { 267, 36, "fuss", "Norden" },
  { 267, 130, "fuss", "Westen" },
  { 267, 47, "fuss", "Osten" },
  { 36, 28, "fuss", "Norden" },
  { 130, 85, "fuss", "Norden" },
  { 85, 1497, "fuss", "Ruinen von Lordaeron" },
  { 85, 28, "fuss", "Osten" },
  { 28, 139, "fuss", "Osten" },
  -- Kalimdor
  { 141, 1657, "portal", "Portal in Rut'theran" },
  { 148, 331, "fuss", "Süden" },
  { 331, 17, "fuss", "Südosten" },
  { 331, 406, "fuss", "Südwesten" },
  { 331, 361, "fuss", "Nordosten" },
  { 331, 16, "fuss", "Osten" },
  { 361, 618, "fuss", "Norden, durch die Holzschlundfeste" },
  { 618, 616, "fuss", "Süden, durch die Dunkelflüsterschlucht" },
  { 406, 17, "fuss", "Osten" },
  { 406, 405, "fuss", "Süden" },
  { 405, 357, "fuss", "Süden" },
  { 405, 16651, "fuss", "Südosten, durch das Tal der Knochen", {64, 91} },
  { 17, 14, "fuss", "Osten" },
  { 17, 215, "fuss", "Westen" },
  { 17, 15, "fuss", "Südosten" },
  { 17, 400, "fuss", "Süden, über die Große Hebebühne" },
  { 14, 1637, "fuss", "Norden, Tor von Orgrimmar" },
  { 215, 1638, "fuss", "Norden, Aufzug nach Donnerfels" },
  { 400, 357, "fuss", "Westen" },
  { 400, 440, "fuss", "Südosten, über die Schimmernde Ebene" },
  { 440, 490, "fuss", "Westen" },
  { 490, 1377, "fuss", "Nordwesten" },
  -- Schiffe, Zeppeline, Tiefenbahn
  { 11, 148, "schiff", "Hafen von Menethil nach Auberdine", {5, 63}, {32, 45} },
  { 11, 15, "schiff", "Hafen von Menethil nach Theramore", {5, 57}, {71.5, 56.5} },
  { 148, 141, "schiff", "Auberdine nach Rut'theran", {32.5, 43.5}, {55, 96} },
  { 33, 17, "schiff", "Beutebucht nach Ratschet", {26, 73}, {63.5, 38.5} },
  { 16591, 440, "schiff", "Powderfuse Port nach Steamwheedle-Hafen", nil, {67, 22}, nil, nil, 8 },
  { 1519, 1537, "tram", "Tiefenbahn (Zwergendistrikt)", nil, {76.5, 51} },
  { 14, 85, "zeppelin", "Zeppelinturm vor Orgrimmar nach Tirisfal", {50.8, 13.7}, {60.7, 58.8}, "H" },
  { 14, 33, "zeppelin", "Zeppelinturm vor Orgrimmar nach Grom'gol", {50.8, 13.7}, {31.5, 29.1}, "H" },
  { 85, 33, "zeppelin", "Zeppelinturm in Tirisfal nach Grom'gol", {60.7, 58.8}, {31.5, 29.1}, "H" },
  -- Zephras: Luftschiff nur hinaus
  { 16593, 36, "luftschiff", "Luftschiff von Valanaar nach Dalaran", nil, nil, "A", true },
  { 16593, 215, "luftschiff", "Luftschiff von Valanaar zum Himmelswächter-Plateau", nil, nil, "H", true },
}

local COST = { fuss = 2, portal = 1, tram = 2, flug = 3, schiff = 4, zeppelin = 4, luftschiff = 4 }
local ART = { fuss = "Zu Fuß", portal = "Portal", tram = "Tiefenbahn", flug = "Fliegen",
              schiff = "Schiff", zeppelin = "Zeppelin", luftschiff = "Luftschiff", ruhestein = "Ruhestein" }

local function MyFac()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return f == "Horde" and "H" or "A"
end

local function ZName(a) return (DG.ZoneNames and DG.ZoneNames[a]) or ("Gebiet " .. a) end

-- Kartennummer -> Gebiet
local function AreaOfMap(map)
  if not map then return nil end
  for a, m in pairs(DG.ZoneMaps or {}) do
    if m == map then return a end
  end
  return nil
end
T.AreaOfMap = AreaOfMap

-- Bekannte Flugpunkte (pro Charakter, beim Öffnen der Flugkarte gemerkt)
local function FP()
  DungeonGuideCharDB = DungeonGuideCharDB or {}
  if DungeonGuideCharDB.fpv ~= 2 then  -- alte (falsch zugeordnete) Daten verwerfen
    DungeonGuideCharDB.fp, DungeonGuideCharDB.fpv = {}, 2
  end
  DungeonGuideCharDB.fp = DungeonGuideCharDB.fp or {}
  return DungeonGuideCharDB.fp
end
T.FP = FP

-- Gebiet zu einem Flugpunkt-Namen wie "Süderstade, Vorgebirge des Hügellands" oder "Sturmwind, Elwynn"
local function AreaByName(name)
  if not name or not DG.ZoneNames then return nil end
  local parts = {}
  for p in name:gmatch("[^,]+") do parts[#parts + 1] = (p:gsub("^%s+", ""):gsub("%s+$", "")) end
  -- erst genaue Treffer (Stadt vor Gebiet), dann Teilwörter
  for _, p in ipairs(parts) do
    for a, zn in pairs(DG.ZoneNames) do
      if zn == p then return a end
    end
  end
  for i = #parts, 1, -1 do
    local p = parts[i]
    if #p >= 4 then
      for a, zn in pairs(DG.ZoneNames) do
        if zn:find(p, 1, true) or p:find(zn, 1, true) then return a end
      end
    end
  end
  return nil
end
T.AreaByName = AreaByName

-- Flugmeister deiner Fraktion in einem Gebiet; der nächste zu dir, wenn du dort bist
local function MyFM(a, near)
  local fac, best, bd = MyFac(), nil, nil
  for _, f in ipairs(FM[a] or {}) do
    if f[1]:find(fac, 1, true) then
      local d = 0
      if near and f[3] then d = (f[3] - near[1]) ^ 2 + (f[4] - near[2]) ^ 2 end
      if not best or d < bd then best, bd = f, d end
    end
  end
  return best
end

local function PlayerPos(map)
  local ok, x, y = pcall(function()
    local p = C_Map.GetPlayerMapPosition(map, "player")
    if p then return p:GetXY() end
  end)
  if ok and x and x > 0 then return { x * 100, y * 100 } end
  return nil
end

-- Hauptstädte: der Weg hinein/hinaus ist kurz
local CAPITAL = { [1519] = true, [1537] = true, [1637] = true, [1638] = true, [1497] = true, [1657] = true }

local function EdgeCost(e)
  if e[9] then return e[9] end
  if e[3] == "fuss" and (CAPITAL[e[1]] or CAPITAL[e[2]]) then return 1 end
  return COST[e[3]]
end

-- Nachbarn eines Gebiets: { b, art, kosten, edge, rueckwaerts }
local function Neighbors(a)
  local fac, out = MyFac(), {}
  for _, e in ipairs(E) do
    if not e[7] or e[7] == fac then
      if e[1] == a then out[#out + 1] = { e[2], e[3], EdgeCost(e), e, false }
      elseif e[2] == a and not e[8] then out[#out + 1] = { e[1], e[3], EdgeCost(e), e, true } end
    end
  end
  if MyFM(a) then
    local fp = FP()
    for b in pairs(FM) do
      if b ~= a and CONT[b] == CONT[a] and MyFM(b) then
        local known = fp[DG.ZoneMaps and DG.ZoneMaps[b] or 0]
        if known ~= false then
          -- unbekannte Flugpunkte etwas teurer: evtl. noch nicht entdeckt
          out[#out + 1] = { b, "flug", COST.flug + (known and 0 or 1), nil, false }
        end
      end
    end
  end
  return out
end

-- Dijkstra über die Gebiete
local function Path(from, to)
  if from == to then return {} end
  local dist, prev, done = { [from] = 0 }, {}, {}
  while true do
    local u, du
    for n, d in pairs(dist) do
      if not done[n] and (not du or d < du) then u, du = n, d end
    end
    if not u then return nil end
    if u == to then break end
    done[u] = true
    for _, nb in ipairs(Neighbors(u)) do
      local v, nd = nb[1], du + nb[3]
      if not done[v] and (not dist[v] or nd < dist[v]) then
        dist[v] = nd
        prev[v] = { u, nb }
      end
    end
  end
  local legs, n = {}, to
  while prev[n] do
    table.insert(legs, 1, { from = prev[n][1], to = n, nb = prev[n][2] })
    n = prev[n][1]
  end
  return legs
end

local OPP = { Norden = "Süden", ["Süden"] = "Norden", Osten = "Westen", Westen = "Osten",
              Nordwesten = "Südosten", ["Südosten"] = "Nordwesten", Nordosten = "Südwesten", ["Südwesten"] = "Nordosten" }

local function Fmt(c) return c[1] .. ", " .. c[2] end

-- Ersatz ohne Weltkoordinaten: Reiseschritte nach Gebieten (grob)
local function ZoneRoute(fromMap, toMap)
  local from, to = AreaOfMap(fromMap), AreaOfMap(toMap)
  if not from or not to or from == to then return nil end
  local legs = Path(from, to)
  if not legs or #legs == 0 then return nil end
  local fp, here = FP(), PlayerPos(fromMap)
  local out = {}
  for i, l in ipairs(legs) do
    local art, e, back = l.nb[2], l.nb[4], l.nb[5]
    local leg = { art = art, from = l.from, to = l.to, m = DG.ZoneMaps[l.from] }
    local text
    if art == "flug" then
      local f = MyFM(l.from, i == 1 and here or nil)
      text = "Fliegen: " .. ZName(l.from) .. " -> " .. ZName(l.to)
      if f then
        text = text .. "  (Flugmeister " .. f[2] .. (f[3] and (" bei " .. Fmt({ f[3], f[4] })) or "") .. ")"
        if f[3] then leg.c = { f[3], f[4] }; leg.npc = "Flugmeister " .. f[2] end
      end
      if fp[DG.ZoneMaps[l.to] or 0] == nil then text = text .. "  - falls dort entdeckt"; out.unknown = true end
    else
      local hint = e[4]
      local c = back and e[6] or e[5]
      if art == "fuss" then
        -- Rückweg: Himmelsrichtung umdrehen
        if hint and back then
          local w = hint:match("^([^%s,]+)") or ""
          hint = OPP[w] and (OPP[w] .. hint:sub(#w + 1)) or hint
        end
        text = ART.fuss .. ": " .. ZName(l.from) .. " -> " .. ZName(l.to) .. (hint and (" (" .. hint .. ")") or "")
      else
        text = ART[art] .. ": " .. (back and (ZName(l.from) .. " -> " .. ZName(l.to)) or hint)
      end
      if c then
        text = text .. "  (ca. " .. Fmt(c) .. ")"
        leg.c = c
        leg.npc = ART[art] .. " nach " .. ZName(l.to)
      end
    end
    leg.text = text
    out[#out + 1] = leg
  end
  -- Wegpunkt für Abschnitte ohne eigene Koordinaten: Startpunkt des nächsten Abschnitts
  for i = #out - 1, 1, -1 do
    if not out[i].c and out[i + 1].c and CONT[out[i].from] == CONT[out[i + 1].from] then
      out[i].c, out[i].m, out[i].npc = out[i + 1].c, out[i + 1].m, out[i + 1].npc
    end
  end
  return out
end

---------------------------------------------------------------------------
-- Kürzester Weg nach Reisezeit (Weltkoordinaten aus dem Spiel)
---------------------------------------------------------------------------
local FLY_SPEED = 30          -- Meter/Sek. auf dem Greifen (grob)
local DETOUR = 1.3            -- Wege sind nie ganz gerade
local FIXED = { schiff = 240, zeppelin = 240, luftschiff = 240, tram = 180, portal = 15 }  -- inkl. Warten

local function Speed()
  local lvl = UnitLevel and UnitLevel("player") or 1
  return (lvl >= 40) and 11 or 7   -- mit Reittier etwa 60 % schneller
end

local function World(map, x, y)
  if not (map and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
  local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
  if ok and cont and pos then
    local wx, wy
    if pos.GetXY then wx, wy = pos:GetXY() else wx, wy = pos.x, pos.y end
    if wx then return cont, wx, wy end
  end
  return nil
end

-- Nachbargebiete (zu Fuß erreichbar) mit Hinweis
local ADJ = {}
for _, e in ipairs(E) do
  if e[3] == "fuss" then
    ADJ[e[1]] = ADJ[e[1]] or {}; ADJ[e[1]][e[2]] = e[4] or true
    ADJ[e[2]] = ADJ[e[2]] or {}; ADJ[e[2]][e[1]] = true
  end
end
local function Near(a, b) return a == b or (ADJ[a] and ADJ[a][b]) end

-- feste Punkte: Flugmeister, Anleger, Gebietsmitten (einmal berechnet, pro Fraktion)
local static, staticFac
local function MakeNode(kind, area, x, y, label, extra)  -- extra.exact: Ort genau bekannt
  local map = DG.ZoneMaps and DG.ZoneMaps[area]
  local cont, wx, wy = World(map, x, y)
  if not cont then return nil end
  local n = { kind = kind, area = area, map = map, x = x, y = y, cont = cont, wx = wx, wy = wy, label = label }
  if extra then for k, v in pairs(extra) do n[k] = v end end
  return n
end

-- Flugpunkt in diesem Gebiet entdeckt? (Städte meldet das Spiel evtl. unter dem umliegenden Gebiet)
local function FPKnown(fp, map)
  local v = fp[map]
  if v == nil and map and C_Map and C_Map.GetMapInfo then
    local info = C_Map.GetMapInfo(map)
    if info and info.parentMapID then v = fp[info.parentMapID] end
  end
  return v
end

local function Static()
  local fac = MyFac()
  if static and staticFac == fac then return static end
  local nodes, links = {}, {}
  for a in pairs(DG.ZoneMaps or {}) do
    if CONT[a] then
      local n = MakeNode("mitte", a, 50, 50, ZName(a))
      if n then nodes[#nodes + 1] = n end
    end
  end
  for a, list in pairs(FM) do
    for _, f in ipairs(list) do
      if f[1]:find(fac, 1, true) then
        -- ohne bekannte Koordinaten: Gebietsmitte als Schätzung
        local n = MakeNode("fm", a, f[3] or 50, f[4] or 50, "Flugmeister " .. f[2], { exact = f[3] and true })
        if n then nodes[#nodes + 1] = n end
      end
    end
  end
  for _, e in ipairs(E) do
    if e[3] ~= "fuss" and (not e[7] or e[7] == fac) then
      local ca, cb = e[5] or { 50, 50 }, e[6] or { 50, 50 }
      local na = MakeNode("hafen", e[1], ca[1], ca[2], e[4], { exact = e[5] and true })
      local nb = MakeNode("hafen", e[2], cb[1], cb[2], ART[e[3]] .. " nach " .. ZName(e[1]), { exact = e[6] and true })
      if na and nb then
        nodes[#nodes + 1] = na; nodes[#nodes + 1] = nb
        local t = FIXED[e[3]] + ((e[9] and 120) or 0)
        links[#links + 1] = { na, nb, e[3], t, e[4] }
        if not e[8] then links[#links + 1] = { nb, na, e[3], t, ZName(e[2]) .. " -> " .. ZName(e[1]) } end
      end
    end
  end
  if #nodes == 0 then return { nodes = nodes, links = links } end  -- Kartendaten noch nicht da
  static, staticFac = { nodes = nodes, links = links }, fac
  return static
end

local function Dist(a, b)
  local dx, dy = a.wx - b.wx, a.wy - b.wy
  return math.sqrt(dx * dx + dy * dy)
end

local function Minutes(sec) return math.max(1, math.floor(sec / 60 + 0.5)) end

-- Wegpunkt-Text für einen Punkt
local function Where(n)
  local exact = n.exact or n.kind == "start"
  return ZName(n.area) .. (exact and (" " .. Fmt({ math.floor(n.x * 10 + 0.5) / 10, math.floor(n.y * 10 + 0.5) / 10 })) or "")
end

local function TimeRoute(fromMap, toMap, tc)
  local from, to = AreaOfMap(fromMap), AreaOfMap(toMap)
  if not from or not to or from == to then return nil end
  local st = Static()
  local here = PlayerPos(fromMap) or { 50, 50 }
  local start = MakeNode("start", from, here[1], here[2], "Du")
  local tx, ty = 50, 50
  if tc then tx, ty = tc[1], tc[2] end
  local goal = MakeNode("ziel", to, tx, ty, "Ziel", { exact = tc and true })
  if not start or not goal then return nil end
  local nodes = { start, goal }
  for _, n in ipairs(st.nodes) do nodes[#nodes + 1] = n end
  -- Kanten aufbauen
  local out = {}
  for i = 1, #nodes do out[nodes[i]] = {} end
  local speed, fp = Speed(), FP()
  for i = 1, #nodes do
    local a = nodes[i]
    if a.kind ~= "ziel" then
      for j = 1, #nodes do
        local b = nodes[j]
        if i ~= j and b.kind ~= "start" and a.cont == b.cont then
          if Near(a.area, b.area) then
            table.insert(out[a], { b, "fuss", Dist(a, b) * DETOUR / speed })
          end
          if a.kind == "fm" and b.kind == "fm" and a.area ~= b.area and CONT[a.area] == CONT[b.area] then
            local known = FPKnown(fp, b.map)
            -- sobald Flugdaten da sind, nur entdeckte Flugpunkte anfliegen;
            -- ganz ohne Daten: unbekannte mit kleiner Strafzeit (wird nicht angezeigt)
            if known or (known == nil and not next(fp)) then
              local pen = known and 0 or 60
              table.insert(out[a], { b, "flug", Dist(a, b) * DETOUR / FLY_SPEED + 60 + pen, nil, pen })
            end
          end
        end
      end
    end
  end
  for _, l in ipairs(st.links) do table.insert(out[l[1]], { l[2], l[3], l[4], l[5] }) end
  -- Ruhestein: von deinem Standort direkt zum Gasthaus (10 s Zauber + Ladebildschirm),
  -- solange er bereit ist oder in wenigen Minuten bereit wird
  local hs = DG.HearthInfo and DG.HearthInfo()
  if hs and hs.area ~= from and hs.remaining <= 300 then
    local hn = MakeNode("ruhestein", hs.area, hs.x or 50, hs.y or 50, "Gasthaus " .. hs.name, { exact = hs.x and true })
    if hn then
      out[hn] = {}
      for _, b in ipairs(nodes) do
        if b.kind ~= "start" and b.cont == hn.cont and Near(hn.area, b.area) then
          table.insert(out[hn], { b, "fuss", Dist(hn, b) * DETOUR / speed })
        end
      end
      -- +3 Min. Aufschlag: der Ruhestein ist dann 1 Std. weg - nur nehmen, wenn er spürbar Zeit spart
      table.insert(out[start], { hn, "ruhestein", 30 + hs.remaining + 180, hs.name, 180, hs.remaining })
    end
  end
  -- Dijkstra
  local dist, prev, done = { [start] = 0 }, {}, {}
  while true do
    local u, du
    for n, d in pairs(dist) do
      if not done[n] and (not du or d < du) then u, du = n, d end
    end
    if not u then return nil end
    if u == goal then break end
    done[u] = true
    for _, ed in ipairs(out[u]) do
      local v, nd = ed[1], du + ed[3]
      if not done[v] and (not dist[v] or nd < dist[v]) then dist[v] = nd; prev[v] = { u, ed } end
    end
  end
  local steps, n = {}, goal
  while prev[n] do table.insert(steps, 1, { a = prev[n][1], b = n, ed = prev[n][2] }); n = prev[n][1] end
  -- zu Abschnitten zusammenfassen (mehrere Fußstücke = ein Fußweg)
  local legs, i = {}, 1
  while i <= #steps do
    local s = steps[i]
    if s.ed[2] == "fuss" then
      local t, via, j = 0, {}, i
      while j <= #steps and steps[j].ed[2] == "fuss" do
        t = t + steps[j].ed[3]
        local ar = steps[j].b.area
        if ar ~= s.a.area and ar ~= steps[#steps].b.area and not via[ar] then via[ar] = true; via[#via + 1] = ZName(ar) end
        j = j + 1
      end
      local e = steps[j - 1].b
      if t >= 20 then
        local text = "Zu Fuß: " .. (e.kind == "ziel" and "zum Ziel" or e.label) .. " in " .. Where(e)
        local hint = ADJ[s.a.area] and steps[i].b.area ~= s.a.area and ADJ[s.a.area][steps[i].b.area]
        if type(hint) == "string" then text = text .. " (" .. hint .. ")" end
        if #via > 0 then text = text .. ", über " .. table.concat(via, ", ") end
        legs[#legs + 1] = { art = "fuss", text = text .. "  ~" .. Minutes(t) .. " Min.", c = e.exact and { e.x, e.y } or nil, m = e.map,
                            npc = e.kind == "ziel" and nil or e.label, t = t }
      end
      i = j
    else
      local a, b, t = s.a, s.b, s.ed[3] - (s.ed[5] or 0)
      local text
      if s.ed[2] == "ruhestein" then
        text = "Ruhestein benutzen: nach " .. s.ed[4] .. " (" .. ZName(b.area) .. ")" ..
               ((s.ed[6] or 0) > 0 and (" - bereit in " .. Minutes(s.ed[6]) .. " Min.") or "")
      elseif s.ed[2] == "flug" then
        text = "Fliegen: " .. ZName(a.area) .. " -> " .. ZName(b.area) .. "  (" .. a.label .. ")"
        if FPKnown(fp, b.map) == nil then text = text .. " - falls dort entdeckt"; legs.unknown = true end
      else
        text = ART[s.ed[2]] .. ": " .. (s.ed[4] or (ZName(a.area) .. " -> " .. ZName(b.area)))
      end
      local rs = s.ed[2] == "ruhestein"  -- kein Wegpunkt nötig: einfach benutzen
      legs[#legs + 1] = { art = s.ed[2], text = text .. "  ~" .. Minutes(t) .. " Min.",
                          c = (not rs and a.exact) and { a.x, a.y } or nil, m = (not rs) and a.map or nil,
                          npc = (not rs) and a.label or nil, t = t }
      i = i + 1
    end
  end
  if #legs == 0 then return nil end
  -- Abschnitte ohne genauen Ort: Wegpunkt zum nächsten bekannten Punkt
  for k = #legs - 1, 1, -1 do
    if not legs[k].c and legs[k + 1].c then legs[k].c, legs[k].m, legs[k].npc = legs[k + 1].c, legs[k + 1].m, legs[k + 1].npc end
  end
  local total = 0
  for _, l in ipairs(legs) do total = total + l.t end
  legs.total = total
  return legs
end

-- Reiseschritte vom aktuellen Gebiet (Karte) zum Ziel (Karte, Koordinaten)
local cache = {}
function T.Route(fromMap, toMap, tc)
  local now = GetTime and GetTime() or 0
  local pos = PlayerPos(fromMap)
  local key = fromMap .. ">" .. toMap .. ":" .. (tc and (tc[1] .. "," .. tc[2]) or "") .. ":" ..
              (pos and (math.floor(pos[1]) .. "," .. math.floor(pos[2])) or "") .. ":" ..
              (function() local h = DG.HearthInfo and DG.HearthInfo()
                 return h and (h.name .. math.floor(h.remaining / 60)) or "-" end)()
  if cache.key == key and now - cache.t < 5 then return cache.legs end
  local ok, legs = pcall(TimeRoute, fromMap, toMap, tc)
  if not ok or not legs then legs = ZoneRoute(fromMap, toMap) end
  cache = { key = key, t = now, legs = legs }
  return legs
end

---------------------------------------------------------------------------
-- Entdeckte Flugpunkte merken, sobald du die Flugkarte öffnest
---------------------------------------------------------------------------
-- Flugpunkte einer Karte eintragen (state: 0/1 = bekannt, 2 = noch nicht entdeckt)
local function MarkNodes(tm, nodes)
  local fp = FP()
  local raw = {}
  for _, n in ipairs(nodes or {}) do
    if n.state ~= nil then
      -- Gebiet über den Namen, sonst über die Position auf der Karte
      local map
      local area = AreaByName(n.name)
      if area then map = DG.ZoneMaps and DG.ZoneMaps[area] end
      if not map and C_Map.GetMapInfoAtPosition then
        local pos = n.position
        local x, y
        if pos then
          if pos.GetXY then x, y = pos:GetXY() else x, y = pos.x, pos.y end
        end
        local info = x and y and C_Map.GetMapInfoAtPosition(tm, x, y)
        if info then map = info.mapID end
      end
      local known = n.state ~= 2  -- 2 = noch nicht entdeckt
      raw[#raw + 1] = (n.name or "?") .. (known and "" or " (fehlt)") .. (map and "" or " [kein Gebiet]")
      if map then
        if known then fp[map] = true
        elseif fp[map] == nil then fp[map] = false end
      end
    end
  end
  if #raw > 0 then DungeonGuideCharDB.fpRaw = raw end
end

local function RecordTaxi()
  pcall(function()
    if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and GetTaxiMapID) then return end
    local tm = GetTaxiMapID()
    if tm then MarkNodes(tm, C_TaxiMap.GetAllTaxiNodes(tm)) end
  end)
end

-- Beim Einloggen: wenn das Spiel die Flugpunkte auch ohne Flugmeister verrät, gleich übernehmen
local function ProbeTaxi()
  pcall(function()
    if not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return end
    for _, cm in ipairs({ 1414, 1415 }) do  -- Kalimdor, Östliche Königreiche
      local ok, nodes = pcall(C_TaxiMap.GetTaxiNodesForMap, cm)
      if ok then MarkNodes(cm, nodes) end
    end
  end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("TAXIMAP_OPENED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then ProbeTaxi(); return end
  RecordTaxi()
  cache = {}
  if DG.RenderGuide then DG.RenderGuide() end
end)

-- Anzeige für /sg flug: was hat das Addon über deine Flugpunkte gelernt?
function T.Report(print)
  local fp = FP()
  local yes, no = {}, {}
  for a, m in pairs(DG.ZoneMaps or {}) do
    local v = fp[m]
    if v == true then yes[#yes + 1] = ZName(a) elseif v == false then no[#no + 1] = ZName(a) end
  end
  table.sort(yes); table.sort(no)
  if #yes == 0 and #no == 0 then
    print("Noch keine Flugpunkte bekannt - öffne einmal die Flugkarte bei einem Flugmeister.")
    return
  end
  print("Entdeckt: " .. (#yes > 0 and table.concat(yes, ", ") or "-"))
  print("Noch nicht entdeckt: " .. (#no > 0 and table.concat(no, ", ") or "-"))
  local bad = {}
  for _, r in ipairs(DungeonGuideCharDB.fpRaw or {}) do
    if r:find("[kein Gebiet]", 1, true) then bad[#bad + 1] = r end
  end
  if #bad > 0 then print("Nicht zugeordnet (bitte Screenshot an Claude): " .. table.concat(bad, "; ")) end
end
