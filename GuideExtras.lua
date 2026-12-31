-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Ergänzungen zu den automatisch erzeugten Guides
-- Neue Forever-Quests, die in den QuestieDB-Daten noch fehlen (Quelle: Warcraft Wiki).
local ADDON, DG = ...

local function FindGuide(key)
  for _, g in ipairs(DG.Guides or {}) do if g.key == key then return g end end
end

-- Schritt finden, der eine bestimmte Quest enthält (für Position und Questgeber)
local function FindStep(g, stepType, questID)
  for i, s in ipairs(g.steps) do
    if s.t == stepType and s.q then
      for _, id in ipairs(s.q) do if id == questID then return i, s end end
    end
  end
end

-- Rotkammgebirge: "Alther's Mill" und "Blackrock Blockade" (neu in Forever)
do
  local g = FindGuide("z44")
  if g then
    g.names[98386] = "Alther's Mill"
    g.names[98387] = "Blackrock Blockade"
    g.meta[98386] = { l = 21, r = 15, p1 = { 89 } }   -- nach "Die Brücke über den Immerruhsee"
    g.meta[98387] = { l = 21, r = 18 }
    local _, marris = FindStep(g, "accept", 20)        -- Marschall Marris
    local iOslow, oslow = FindStep(g, "turnin", 89)    -- Vorarbeiter Oslow
    local pos = iOslow or #g.steps
    local extra = {
      { t = "accept", q = { 98387 }, npc = marris and marris.npc or "Marschall Marris", c = marris and marris.c, lvl = 18 },
      { t = "accept", q = { 98386 }, npc = oslow and oslow.npc or "Vorarbeiter Oslow", c = oslow and oslow.c, lvl = 15 },
      { t = "complete", q = { 98387 }, obj = "8 gestohlene Waffen und 10 Vorräte der Schwarzfelsorcs aus ihren Lagern südöstlich unterhalb der Steinwacht.", lvl = 19 },
      { t = "complete", q = { 98386 }, obj = "12 große Taranteln töten und 6 Tarantelnester zerstören, in Althers Mühle östlich von Seenhain.", lvl = 19 },
      { t = "turnin", q = { 98387 }, npc = marris and marris.npc or "Marschall Marris", c = marris and marris.c, lvl = 19 },
      { t = "turnin", q = { 98386 }, npc = oslow and oslow.npc or "Vorarbeiter Oslow", c = oslow and oslow.c, lvl = 19 },
    }
    for k, s in ipairs(extra) do table.insert(g.steps, pos + k, s) end
  end
end
