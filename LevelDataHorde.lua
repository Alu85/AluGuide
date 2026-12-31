-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Levelroute Horde
-- Bewährte Horde-Route, angepasst an WoW Forever (neue Gebiete, Dungeons und
-- Verbindungen laut Warcraft Wiki, Dez. 2026). Aufbau wie LevelData.lua.
local ADDON, DG = ...

DG.RouteHorde = {
  { von = 1, bis = 12, zone = "Startgebiet deines Volkes",
    hub = "Orc/Troll: Durotar (Klingenhügel)  |  Tauren: Mulgore (Bluthufdorf)  |  Untote: Tirisfal (Brill)  |  Skyborne: Zephras (endet am Himmelswächter-Plateau in Mulgore)",
    tipp = "Alle Quests im Startgebiet machen. Um Level 5 vor dem Haupt-Questort einen Abenteurer suchen: schaltet das Camping frei. Berufslehrer gibt es schon im Startgebiet." },

  { von = 10, bis = 16, zone = "Brachland  oder  Silberwald",
    hub = "Das Wegekreuz (Brachland)  |  Das Grabmal (Silberwald)",
    tipp = "Orcs, Trolle, Tauren und Skyborne: Brachland. Untote: Silberwald. Ab 14 im Brachland: Quest '...and that note you found' für den Gemütlichen Schlafsack (Erholungs-EP)." },

  { von = 13, bis = 19, zone = "Brachland",
    hub = "Das Wegekreuz  |  Ratschet",
    tipp = "Dungeons: Flammenschlund (13-19) in Orgrimmar, Höhlen des Wehklagens (15-24) im Brachland, Ruinen von Lordaeron (15-22) über Unterstadt - mit vielen Horde-Quests." },

  { von = 18, bis = 23, zone = "Steinkrallengebirge",
    hub = "Sonnenfels-Rückzugsort",
    tipp = "Danach weiter im Brachland (Süden). Burg Schattenfang (20-30) im Silberwald einplanen." },

  { von = 20, bis = 25, zone = "Silberwald  /  Brachland (Süden)",
    hub = "Das Grabmal  |  Camp Taurajo",
    tipp = "Burg Schattenfang mit den Quests aus dem Grabmal und Unterstadt." },

  { von = 22, bis = 27, zone = "Eschental",
    hub = "Splitterholzposten  |  Zoram'gar-Außenposten",
    tipp = "Tiefschwarze Grotte (24-32) mit der Quest aus Zoram'gar." },

  { von = 25, bis = 30, zone = "Vorgebirge des Hügellands",
    hub = "Tarrens Mühle",
    tipp = "Dungeon Stadt Dalaran (28-35): Kette bei Magus Wordeen Voidglare in Tarrens Mühle (61.6, 20.8), inklusive Kanalschlüssel." },

  { von = 25, bis = 30, zone = "Tausend Nadeln",
    hub = "Freiwindposten",
    tipp = "Abwechselnd mit dem Vorgebirge. Kral der Klingenhauer (29-38) liegt auf dem Weg." },

  { von = 26, bis = 32, zone = "Sumpfland: Ausgrabungsstätte (Dungeon)",
    hub = "Hammerfall (Arathihochland)",
    tipp = "Neuer Dungeon (26-33). Quests in Orgrimmar (Borstan), Donnerfels und bei Zaruk in Hammerfall." },

  { von = 30, bis = 34, zone = "Arathihochland",
    hub = "Hammerfall",
    tipp = "Scharlachrotes Kloster (30-46) mit den Quests aus Unterstadt einplanen." },

  { von = 30, bis = 35, zone = "Desolace",
    hub = "Schattenflucht",
    tipp = "Viele Quests. Maraudon kommt später (46-55)." },

  { von = 31, bis = 37, zone = "Schlingendorntal",
    hub = "Grom'gol",
    tipp = "Nesingwary-Jagdquests. Quests für die Versunkene Stadt (35-42) in Grom'gol holen." },

  { von = 35, bis = 39, zone = "Düstermarschen",
    hub = "Brackenwall",
    tipp = "Ab 40: Reittier beim Volkslehrer kaufen!" },

  { von = 35, bis = 40, zone = "Alteracgebirge",
    hub = "Tarrens Mühle",
    tipp = "Danach Ödland oder Riverglades." },

  { von = 38, bis = 44, zone = "Riverglades (neu in Forever)",
    hub = "Rog'mar  |  Bolder'ok",
    tipp = "Neues Gebiet östlich von Ödland und Brennender Steppe (35-45). Dungeon Festung Krol'dok (40-47). Schiff von Gadgetzan nach Powderfuse Port." },

  { von = 38, bis = 44, zone = "Shen'dralas (neu in Forever, optional)",
    hub = "Umkämpftes Gebiet südöstlich von Desolace (Zugang durch das Tal der Knochen)",
    tipp = "Alternative oder Ergänzung zu Riverglades." },

  { von = 38, bis = 42, zone = "Ödland",
    hub = "Kargath",
    tipp = "Quests für Uldaman (41-51). Hügel der Klingenhauer (37-46) passt ebenfalls." },

  { von = 40, bis = 43, zone = "Sümpfe des Elends",
    hub = "Steinard",
    tipp = "Tempel von Atal'Hakkar wird hier vorbereitet." },

  { von = 43, bis = 46, zone = "Tanaris",
    hub = "Gadgetzan",
    tipp = "Zul'Farrak (44-54) mit den Gadgetzan-Quests." },

  { von = 45, bis = 48, zone = "Feralas",
    hub = "Camp Mojache",
    tipp = "Maraudon (46-55) in Desolace einplanen." },

  { von = 47, bis = 49, zone = "Hinterland",
    hub = "Revantusk-Dorf",
    tipp = "Elite-Quests in den Trollruinen - in Gruppe." },

  { von = 48, bis = 53, zone = "Düstermarschen: Gefängnis von Alcaz",
    hub = "Brackenwall",
    tipp = "Neuer Dungeon (48-55). Startquest bei Eitrigg in Orgrimmar (34.2, 39.0)." },

  { von = 48, bis = 50, zone = "Sengende Schlucht",
    hub = "Flammenkamm (Brennende Steppe)",
    tipp = "Vorbereitung für die Schwarzfelstiefen." },

  { von = 49, bis = 52, zone = "Krater von Un'Goro",
    hub = "Marshals Zuflucht",
    tipp = "Kristalle sammeln, A-Me-Eskorte. Tempel von Atal'Hakkar (50-60)." },

  { von = 51, bis = 54, zone = "Azshara / Teufelswald",
    hub = "Valormok (Azshara)  |  Blutgiftposten (Teufelswald)",
    tipp = "Neuer Dungeon Schwarzschlundfeste (55-60) in Azshara." },

  { von = 53, bis = 55, zone = "Brennende Steppe",
    hub = "Flammenkamm",
    tipp = "Schwarzfelstiefen (52-60) und Onyxia-Vorquests (Kriegsherr in Kargath)." },

  { von = 54, bis = 56, zone = "Winterquell",
    hub = "Ewige Warte",
    tipp = "Danach Pestländer." },

  { von = 56, bis = 58, zone = "Westliche Pestländer",
    hub = "Das Bollwerk (Tirisfal)",
    tipp = "Skelettschlüssel für Scholomance beim Hochexekutor im Bollwerk." },

  { von = 57, bis = 59, zone = "Östliche Pestländer",
    hub = "Kapelle des Hoffnungsvollen Lichts",
    tipp = "Sehr viele Quests. Stratholme (58-60)." },

  { von = 58, bis = 60, zone = "Silithus / Winterquell (Rest)",
    hub = "Burg Cenarius  |  Ewige Warte",
    tipp = "Restliche Quests abschließen." },

  { von = 60, bis = 60, zone = "Berg Hyjal (neu in Forever)",
    hub = "Hyjal",
    tipp = "Endgame: Raids Grabhügeltiefen (10) und Hyjalgipfel (20), dazu Onyxia. Dungeons: Terrasse der Former, Obere Schwarzfelsspitze, Scholomance, Stratholme." },
}

for i, s in ipairs(DG.RouteHorde) do s._i = i end
table.sort(DG.RouteHorde, function(a, b)
  if a.von ~= b.von then return a.von < b.von end
  if a.bis ~= b.bis then return a.bis < b.bis end
  return a._i < b._i
end)
