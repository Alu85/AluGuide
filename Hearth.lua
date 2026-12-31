-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Ruhestein-Planer
-- * merkt sich, wo dein Ruhestein gebunden ist (beim Binden und nach jeder Benutzung)
-- * die Routenplanung nimmt den Ruhestein mit, wenn er bereit ist und schneller ans Ziel bringt
-- * schlägt vor, im Gasthaus deines Questgebiets zu binden
-- /ruhestein = Übersicht   /ruhestein weg = Wegpunkt zum Gastwirt im Questgebiet
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end
local HEARTHSTONE = 6948

-- Gasthäuser: Ortsname (wie im Spiel beim Binden), Gebiet, Koordinaten, Gastwirt, Fraktion
local INNS = {
  { "Goldhain", 12, 43.8, 65.8, "Gastwirt Farley", "A" },
  { "Kharanos", 1, 47.4, 52.5, "Gastwirt Belm", "A" },
  { "Menethil", 11, 10.7, 61.0, "Gastwirt Helbrek", "A" },
  { "Süderstade", 267, 51.2, 58.9, "Gastwirt Anderson", "A" },
  { "Darnassus", 1657, 67.4, 15.7, "Gastwirtin Saelienne", "A" },
  { "Eisenschmiede", 1537, 18.2, 51.5, "Gastwirt Firebrew", "A" },
  { "Theramore", 15, 66.6, 45.2, "Gastwirtin Janene", "A" },
  { "Seenhain", 44, 21.9, 44.8, "Gastwirtin Brianna", "A" },
  { "Thelsamar", 38, 35.5, 48.4, "Gastwirt Hearthstove", "A" },
  { "Dolanaar", 141, 55.6, 59.8, "Gastwirt Keldamyr", "A" },
  { "Auberdine", 148, 37.0, 44.1, "Gastwirtin Shaussiy", "A" },
  { "Astranaar", 331, 37.0, 49.2, "Gastwirtin Kimlya", "A" },
  { "Sturmwind", 1519, 60.4, 75.3, "Gastwirtin Allison", "A" },
  { "Dunkelhain", 10, 73.9, 44.4, "Gastwirtin Trelayne", "A" },
  { "Mondfederfeste", 357, 31.0, 43.5, "Gastwirtin Shyria", "A" },
  { "Nistgipfel", 47, 14.2, 41.6, "Gastwirt Thulfram", "A" },
  { "Späherkuppe", 40, 52.9, 53.7, "Gastwirtin Heather", "A" },
  { "Nijel", 405, 66.3, 6.6, "Gastwirtin Lyshaerya", "A" },
  { "Talrendis", 406, 35.8, 5.7, "Gastwirtin Faralia", "A" },
  { "Tarrens Mühle", 267, 62.8, 19.0, "Gastwirt Shay", "H" },
  { "Wegekreuz", 17, 52.0, 29.9, "Gastwirt Boorand Plainswind", "H" },
  { "Brill", 85, 61.7, 52.1, "Gastwirtin Renee", "H" },
  { "Grom'gol", 33, 31.5, 29.8, "Gastwirt Thulbek", "H" },
  { "Grabmal", 130, 43.2, 41.3, "Gastwirt Bates", "H" },
  { "Unterstadt", 1497, 67.7, 37.9, "Gastwirt Norman", "H" },
  { "Donnerfels", 1638, 45.8, 64.7, "Gastwirtin Pala", "H" },
  { "Bluthuf", 215, 45.9, 64.2, "Gastwirt Kauth", "H" },
  { "Klingenhügel", 14, 51.5, 41.6, "Gastwirt Grosk", "H" },
  { "Orgrimmar", 1637, 54.1, 68.4, "Gastwirtin Gryshka", "H" },
  { "Steinard", 8, 45.2, 56.7, "Gastwirt Karakul", "H" },
  { "Taurajo", 17, 45.6, 59.0, "Gastwirt Byula", "H" },
  { "Sonnenfels", 406, 47.5, 62.1, "Gastwirt Jayka", "H" },
  { "Mojache", 357, 74.8, 45.2, "Gastwirtin Greul", "H" },
  { "Sen'jin", 14, 55.2, 75.7, "Zjolnir", "H" },
  { "Kargath", 3, 2.8, 45.9, "Gastwirt Shul'kar", "H" },
  { "Hammerfall", 45, 73.8, 32.5, "Gastwirt Adegwa", "H" },
  { "Schattenflucht", 405, 24.1, 68.2, "Gastwirtin Sikewa", "H" },
  { "Freiwindposten", 400, 46.1, 51.5, "Gastwirt Abeqwa", "H" },
  { "Splitterholz", 331, 74.0, 60.7, "Gastwirtin Kaylisk", "H" },
  { "Bruchhauer", 47, 78.1, 81.4, "Lard", "H" },
  { "Ratschet", 17, 62.1, 39.4, "Gastwirt Wiley", "AH" },
  { "Beutebucht", 33, 27.0, 77.3, "Gastwirt Skindle", "AH" },
  { "Gadgetzan", 440, 52.5, 27.9, "Gastwirt Fizzgrimble", "AH" },
  { "Ewige Warte", 618, 61.4, 38.8, "Gastwirt Vizzie", "AH" },
  { "Burg Cenarius", 1377, 51.9, 39.2, "Calandrath", "AH" },
  { "Hoffnungsvollen Lichts", 139, 71.8, 48.5, "Jessica Chambers", "AH" },
}

local function MyFacLetter()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return f == "Horde" and "H" or "A"
end

local function DB()
  DungeonGuideCharDB = DungeonGuideCharDB or {}
  DungeonGuideCharDB.hearth = DungeonGuideCharDB.hearth or {}
  return DungeonGuideCharDB.hearth
end

local function Norm(s) return (s or ""):lower():gsub("[%s%-']", "") end

-- Gasthaus zu einem Ortsnamen (wie GetBindLocation ihn liefert)
local function InnByName(name)
  local n = Norm(name)
  if n == "" then return nil end
  for _, inn in ipairs(INNS) do
    local k = Norm(inn[1])
    if n == k or n:find(k, 1, true) or k:find(n, 1, true) then return inn end
  end
  return nil
end

local function HaveStone()
  local count = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(HEARTHSTONE)) or (GetItemCount and GetItemCount(HEARTHSTONE)) or 0
  return count > 0
end

-- Restzeit bis der Ruhestein bereit ist (Sekunden, 0 = bereit)
local function Remaining()
  local start, dur
  if C_Container and C_Container.GetItemCooldown then start, dur = C_Container.GetItemCooldown(HEARTHSTONE)
  elseif GetItemCooldown then start, dur = GetItemCooldown(HEARTHSTONE) end
  if not start or start == 0 or not dur or dur <= 1.5 then return 0 end
  return math.max(0, start + dur - (GetTime and GetTime() or 0))
end

-- Wo ist dein Ruhestein gebunden? { name, area, x, y, rec }
local function Bind()
  local name = GetBindLocation and GetBindLocation()
  if not name or name == "" then return nil end
  local r = DB()[name]
  if r and r.area then return { name = name, area = r.area, x = r.x, y = r.y, rec = true } end
  local inn = InnByName(name)
  if inn then return { name = name, area = inn[2], x = inn[3], y = inn[4] } end
  return { name = name }  -- Ort unbekannt (wird beim nächsten Benutzen gelernt)
end

-- für die Routenplanung: nur wenn vorhanden und (fast) bereit
function DG.HearthInfo()
  if not HaveStone() then return nil end
  local b = Bind()
  if not b or not b.area then return nil end
  b.remaining = Remaining()
  return b
end

-- aktuelle Position merken (beim Binden / nach dem Benutzen)
local function RememberHere()
  local name = GetBindLocation and GetBindLocation()
  if not name or name == "" then return end
  local map = DG.CurrentZoneMap and DG.CurrentZoneMap()
  local area = map and DG.Travel and DG.Travel.AreaOfMap(map)
  if not area then return end
  local x, y
  local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  local pos = m and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(m, "player")
  if pos and m == map then
    local px, py = pos:GetXY()
    x, y = math.floor(px * 1000 + 0.5) / 10, math.floor(py * 1000 + 0.5) / 10
  else
    local inn = InnByName(name)
    if inn and inn[2] == area then x, y = inn[3], inn[4] end
  end
  if not x then return end
  DB()[name] = { area = area, x = x, y = y }
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("HEARTHSTONE_BOUND")
ev:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
  if event == "HEARTHSTONE_BOUND" then
    C_Timer.After(0.5, function() RememberHere(); if DG.RenderGuide then pcall(DG.RenderGuide) end end)
  elseif unit == "player" and spellID == 8690 then
    -- angekommen: Ort lernen, falls noch unbekannt
    C_Timer.After(6, function()
      local name = GetBindLocation and GetBindLocation()
      if name and not DB()[name] then RememberHere() end
    end)
  end
end)

-- bestes Gasthaus im Gebiet (nah am aktuellen Schritt)
local function InnIn(area, near)
  local fac, best, bd = MyFacLetter(), nil, nil
  for _, inn in ipairs(INNS) do
    if inn[2] == area and inn[6]:find(fac, 1, true) then
      local d = near and ((inn[3] - near[1]) ^ 2 + (inn[4] - near[2]) ^ 2) or 0
      if not bd or d < bd then best, bd = inn, d end
    end
  end
  return best
end

local function ZName(a) return a and DG.ZoneNames and DG.ZoneNames[a] or "?" end

-- Hinweis "hier binden": nur im Questgebiet, wenn dein Ruhestein woanders steht
local function BindHint()
  if not HaveStone() then return nil end
  local area = DG.GuideArea
  if not area then return nil end
  local map = DG.CurrentZoneMap and DG.CurrentZoneMap()
  local here = map and DG.Travel and DG.Travel.AreaOfMap(map)
  if here ~= area then return nil end
  local inn = InnIn(area, DG.GuideStepCoords)
  if not inn then return nil end
  local b = Bind()
  if b and b.area == area then return nil end
  return inn, b
end

DG.GuideHints = DG.GuideHints or {}
table.insert(DG.GuideHints, function()
  local inn, b = BindHint()
  if not inn then return {} end
  return { C("66ccff", "Ruhestein: ") .. "hier binden bei " .. inn[5] .. " (" .. inn[3] .. ", " .. inn[4] .. ")" ..
           C("9d9d9d", " · jetzt: " .. ((b and b.name) or "?") .. "  (/ruhestein weg)") }
end)

local function Mins(s) return math.max(1, math.floor(s / 60 + 0.5)) end

SLASH_DGHEARTH1 = "/ruhestein"
SlashCmdList.DGHEARTH = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "weg" then
    local inn = DG.GuideArea and InnIn(DG.GuideArea, DG.GuideStepCoords)
    if not inn then print(PREFIX .. "Kein Gasthaus im Questgebiet bekannt.") return end
    print(PREFIX .. "Wegpunkt: " .. inn[5] .. " in " .. ZName(inn[2]))
    if DG.Waypoint then DG.Waypoint({ z = inn[2], c = { inn[3], inn[4] }, npc = inn[5] }) end
    return
  end
  if not HaveStone() then print(PREFIX .. "Du hast keinen Ruhestein dabei.") return end
  local b = Bind()
  local rem = Remaining()
  print(PREFIX .. "Ruhestein: " .. ((b and b.name) or "?") ..
        ((b and b.area) and (" (" .. ZName(b.area) .. ")") or " - Ort noch unbekannt, einmal benutzen") ..
        " · " .. (rem > 0 and ("bereit in " .. Mins(rem) .. " Min.") or C("40ff40", "bereit")))
  local inn = DG.GuideArea and InnIn(DG.GuideArea, DG.GuideStepCoords)
  if inn and not (b and b.area == DG.GuideArea) then
    print(PREFIX .. "Tipp: im Questgebiet " .. ZName(DG.GuideArea) .. " binden - " .. inn[5] .. " (" .. inn[3] .. ", " .. inn[4] .. ")")
  end
end
