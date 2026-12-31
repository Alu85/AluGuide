-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Levelroute Allianz
-- Route nach Gebieten: bewährte Allianz-Route, angepasst an WoW Forever
-- (neue Gebiete, Dungeons und Schiffsrouten laut Warcraft Wiki, Dez. 2026).
--
-- von/bis = in diesem Levelbereich lohnt sich das Gebiet am meisten
-- zone    = Gebietsname (so wie er im deutschen Client heißt)
-- hub     = Basis / Flugpunkt im Gebiet
-- tipp    = worauf man achten sollte

local ADDON, DG = ...

DG.Route = {
  { von = 1,  bis = 12, zone = "Startgebiet deines Volkes",
    hub = "Mensch: Wald von Elwynn (Goldhain)  |  Zwerg/Gnom: Dun Morogh (Kharanos)  |  Nachtelf: Teldrassil (Dolanaar)  |  Skyborne: Zephras (endet in Dalaran)",
    tipp = "Alle Quests im Startgebiet machen. Um Level 5 vor dem Haupt-Questort einen Abenteurer suchen: schaltet das Camping frei. In Forever gibt es Berufslehrer schon im Startgebiet." },

  { von = 10, bis = 14, zone = "Westfall  oder  Loch Modan  oder  Dunkelküste",
    hub = "Späherkuppe (Westfall)  |  Thelsamar (Loch Modan)  |  Auberdine (Dunkelküste)",
    tipp = "Menschen: Westfall. Zwerge/Gnome: Loch Modan. Nachtelfen: Dunkelküste. Ab 14 in Westfall: Quest '...and that note you found' für den Gemütlichen Schlafsack (Erholungs-EP)." },

  { von = 14, bis = 18, zone = "Westfall / Loch Modan beenden",
    hub = "Späherkuppe  |  Thelsamar",
    tipp = "Dungeon Halle der Thane (13-20) in Eisenschmiede: Kette bei Erdseher Farsen in Dun Morogh. Nachtelfen: In Forever fährt ein Schiff direkt von Auberdine nach Sturmwind." },

  { von = 18, bis = 21, zone = "Rotkammgebirge",
    hub = "Seenhain",
    quests = {246, 92, 125, 89, 124, 122, 20, 98387, 98386, 126}, -- alle abgegeben = Gebiet erledigt
    tipp = "Gute Gruppenquests gegen die Gnolle und Schwarzfelsorcs. Danach die Todesminen (17-26) mit den gesammelten Quests. Ruinen von Lordaeron (15-22) sind für die Allianz weit weg - lohnt kaum." },

  { von = 21, bis = 24, zone = "Dunkelküste (Rest) / Eschental",
    hub = "Auberdine  |  Astranaar",
    tipp = "Tiefschwarze Grotte (24-32) mit den Quests aus Auberdine, Darnassus und Eisenschmiede einplanen." },

  { von = 24, bis = 28, zone = "Dämmerwald",
    hub = "Dunkelhain",
    tipp = "Viele Quests und Ketten (z. B. rund um Morbent Teufel). Das Verlies (24-32) passt zeitlich gut." },

  { von = 25, bis = 28, zone = "Sumpfland",
    hub = "Menethil",
    tipp = "Abwechselnd mit Dämmerwald machen. Quests für den neuen Dungeon Ausgrabungsstätte (26-33) in Menethil sammeln, z. B. bei James Halloran." },

  { von = 28, bis = 31, zone = "Vorgebirge des Hügellands / Eschental",
    hub = "Süderstade  |  Astranaar",
    tipp = "Neu in Forever: Schiff Menethil -> Süderstade. Dungeon Stadt Dalaran (28-35): Kanalschlüssel beim Abbild von Modera im Silberwald (68.6, 45.1). Kloster und Gnomeregan einplanen." },

  { von = 30, bis = 33, zone = "Schlingendorntal (Norden)",
    hub = "Rebellenlager  |  Expedition von Nesingwary",
    tipp = "Nesingwary-Jagdquests (Tiger, Panther, Raptoren) - sehr viel EP. Quests für die Versunkene Stadt (35-42) im Rebellenlager holen." },

  { von = 30, bis = 34, zone = "Tausend Nadeln / Desolace",
    hub = "Schimmernde Ebene (Tausend Nadeln)  |  Nijels Punkt (Desolace)",
    tipp = "Desolace hat viele Quests; Kral der Klingenhauer (29-38) liegt auf dem Weg." },

  { von = 33, bis = 36, zone = "Arathihochland",
    hub = "Zuflucht (Refuge Pointe)",
    tipp = "Danach in Süderstade und Arathi offene Quests abschließen." },

  { von = 35, bis = 38, zone = "Düstermarschen",
    hub = "Theramore",
    tipp = "Viele Quests in Theramore. Kloster (Waffenkammer/Kathedrale) einplanen." },

  { von = 48, bis = 53, zone = "Düstermarschen: Gefängnis von Alcaz",
    hub = "Theramore",
    tipp = "Neuer Dungeon (48-55). Startquest bei Meister Mathias Shaw in Sturmwind (78.4, 70.6) oder Erzmagier Lan'dalock in Dalaran." },

  { von = 36, bis = 40, zone = "Alteracgebirge / Schlingendorntal (Mitte)",
    hub = "Süderstade  |  Beutebucht",
    tipp = "Ab 40: Reittier beim Volkslehrer kaufen!" },

  { von = 38, bis = 44, zone = "Riverglades (neu in Forever)",
    hub = "Burg Farholde",
    tipp = "Neues Gebiet östlich von Ödland und Brennender Steppe (35-45). Dungeon Festung Krol'dok (40-47). Von Gadgetzan gibt es ein Schiff nach Powderfuse Port." },

  { von = 38, bis = 44, zone = "Shen'dralas (neu in Forever, optional)",
    hub = "Umkämpftes Gebiet südöstlich von Desolace (Zugang durch das Tal der Knochen)",
    tipp = "Alternative oder Ergänzung zu Riverglades (35-45)." },

  { von = 38, bis = 42, zone = "Ödland",
    hub = "Kein Allianzlager - Flugpunkt Thelsamar / Eisenschmiede",
    tipp = "Quests für Uldaman (41-51) mitnehmen. Hügel der Klingenhauer (37-46) passt ebenfalls." },

  { von = 40, bis = 43, zone = "Sümpfe des Elends / Schlingendorntal (Süden)",
    hub = "Burg Nethergarde (Verwüstete Lande)  |  Beutebucht",
    tipp = "Schlingendorntal fertig machen. Tempel von Atal'Hakkar wird hier schon vorbereitet." },

  { von = 43, bis = 46, zone = "Tanaris",
    hub = "Gadgetzan",
    tipp = "Zul'Farrak (44-54) mit den Gadgetzan-Quests. Wasserbeutel-Quests der Wasserverkäufer nicht vergessen." },

  { von = 45, bis = 48, zone = "Feralas",
    hub = "Mondfederfeste",
    tipp = "Danach Hinterland. Maraudon (46-55) in Desolace einplanen." },

  { von = 47, bis = 49, zone = "Hinterland",
    hub = "Nistgipfel",
    tipp = "Gute Elite-Quests in den Trollruinen – in Gruppe." },

  { von = 48, bis = 50, zone = "Sengende Schlucht",
    hub = "Thoriumspitze",
    tipp = "Kurz, aber viele Quests. Vorbereitung für Schwarzfelstiefen." },

  { von = 49, bis = 52, zone = "Krater von Un'Goro",
    hub = "Marshals Zuflucht",
    tipp = "Kristalle sammeln, A-Me-Kette (Eskorte). Tempel von Atal'Hakkar (50-56)." },

  { von = 51, bis = 54, zone = "Azshara / Teufelswald",
    hub = "Talrendisspitze (Azshara)  |  Smaragdrefugium (Teufelswald)",
    tipp = "Teufelswald hat viele Quests von der Cenarischen Expedition. Neuer Dungeon Schwarzschlundfeste (55-60) in Azshara." },

  { von = 53, bis = 55, zone = "Brennende Steppe",
    hub = "Morgans Wacht",
    tipp = "Schwarzfelstiefen (52-60) und Onyxia-Vorquests hier starten." },

  { von = 54, bis = 56, zone = "Winterquell",
    hub = "Ewige Warte",
    tipp = "Donova-Schneewehen-Kette, Bärenquests, Eulen. Danach Pestländer." },

  { von = 56, bis = 58, zone = "Westliche Pestländer",
    hub = "Kaltwindlager",
    tipp = "Skelettschlüssel für Scholomance hier starten. Argentumdämmerung-Ruf sammeln." },

  { von = 57, bis = 59, zone = "Östliche Pestländer",
    hub = "Kapelle des Hoffnungsvollen Lichts",
    tipp = "Sehr viele Quests. Stratholme (58-60) mit den Quests der Kapelle." },

  { von = 58, bis = 60, zone = "Silithus / Winterquell (Rest)",
    hub = "Burg Cenarius  |  Ewige Warte",
    tipp = "Restliche Quests abschließen." },

  { von = 60, bis = 60, zone = "Berg Hyjal (neu in Forever)",
    hub = "Hyjal",
    tipp = "Endgame: Raids Grabhügeltiefen (10) und Hyjalgipfel (20), dazu Onyxia. Dungeons: Terrasse der Former, Obere Schwarzfelsspitze, Scholomance, Stratholme. Wochenquest bei Pix Xizzix in Beutebucht." },
}

-- nach Level sortieren (Einträge können in beliebiger Reihenfolge ergänzt werden)
for i, s in ipairs(DG.Route) do s._i = i end
table.sort(DG.Route, function(a, b)
  if a.von ~= b.von then return a.von < b.von end
  if a.bis ~= b.bis then return a.bis < b.bis end
  return a._i < b._i
end)
