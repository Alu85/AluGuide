-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Daten
-- min/max  = empfohlener Levelbereich des Dungeons
-- opt      = {von, bis} = Level, mit dem der Dungeon am meisten bringt (XP + Beute + Quests)
-- faction  = "Horde" / "Alliance" / nil (beide)
-- attune   = Schlüssel / Zugang (nötig oder sehr empfohlen)
-- quests   = Quests, die man VOR dem Dungeon abholen sollte
--            f = "A" (Allianz), "H" (Horde), nil = beide
-- Level-Bereiche: Gruppensuche in WoW Forever (laut Warcraft Wiki).
-- Namen sind deutsch. ne/ge = englischer Originalname (Schalter 'Englische Namen' im Fenster).

local ADDON, DG = ...

DG.Dungeons = {
  {
    key = "RFC", name = "Flammenschlund", en = "Ragefire Chasm",
    zone = "Orgrimmar", entrance = "Kluft der Schatten in Orgrimmar",
    min = 13, max = 19, opt = {15, 17}, faction = "Horde",
    quests = {
      { n = "Die Suche nach dem verlorenen Ranzen", ne = "Searching for the Lost Satchel", g = "Rahauro", l = "Donnerfels, Anhöhe der Ältesten", f = "H" },
      { n = "Die Stärke des Feindes testen", ne = "Testing an Enemy's Strength", g = "Rahauro", l = "Donnerfels, Anhöhe der Ältesten", f = "H" },
      { n = "Die Macht zu zerstören...", ne = "The Power to Destroy...", g = "Varimathras", l = "Unterstadt, Königsviertel", f = "H" },
      { n = "Verborgene Feinde (Kette)", ne = "Hidden Enemies (Kette)", g = "Thrall", l = "Orgrimmar, Tal der Weisheit", f = "H" },
    },
  },
  {
    key = "WC", name = "Höhlen des Wehklagens", en = "Wailing Caverns",
    zone = "Brachland", entrance = "Oase südwestlich vom Wegekreuz",
    min = 15, max = 24, opt = {17, 20},
    quests = {
      { n = "Deviatbälge", ne = "Deviate Hides", g = "Nalpak", l = "Höhle über dem Eingang" },
      { n = "Ausrottung der Deviatkreaturen", ne = "Deviate Eradication", g = "Ebru", l = "Höhle über dem Eingang" },
      { n = "Ärger an den Docks", ne = "Trouble at the Docks", g = "Kranführer Bigglefuzz", l = "Ratschet" },
      { n = "Schlaue Getränke", ne = "Smart Drinks", g = "Mebok Mizzyrix", l = "Ratschet" },
      { n = "Schlangenflaum", ne = "Serpentbloom", g = "Apotheker Zamah", l = "Donnerfels, Anhöhe der Geister", f = "H" },
      { n = "Anführer der Giftzähne", ne = "Leaders of the Fang", g = "Nara Wildmähne", ge = "Nara Wildmane", l = "Donnerfels, Anhöhe der Ältesten", f = "H" },
    },
    notes = "Am Ende den Tauren Naralex wecken (Eskorte) - gibt gute Beute.",
  },
  {
    key = "DM", name = "Die Todesminen", en = "The Deadmines",
    zone = "Westfall", entrance = "Mondbruch, im Haus hinten in der Mine",
    min = 17, max = 26, opt = {19, 22}, faction = "Alliance",
    quests = {
      { n = "Rote Seidenkopftücher", ne = "Red Silk Bandanas", g = "Späher Riell", l = "Turm auf der Späherkuppe, Westfall", f = "A" },
      { n = "Die Defiasbruderschaft (Kette)", ne = "The Defias Brotherhood (Kette)", g = "Gryan Starkmantel", ge = "Gryan Stoutmantle", l = "Späherkuppe, Westfall", f = "A" },
      { n = "Erinnerungen sammeln", ne = "Collecting Memories", g = "Wilder Distelnessel", ge = "Wilder Thistlenettle", l = "Sturmwind, Zwergendistrikt", f = "A" },
      { n = "Oh Bruder...", ne = "Oh Brother...", g = "Wilder Distelnessel", ge = "Wilder Thistlenettle", l = "Sturmwind, Zwergendistrikt", f = "A" },
      { n = "Unterirdischer Angriff", ne = "Underground Assault", g = "Shoni die Stille", l = "Sturmwind, Zwergendistrikt", f = "A" },
    },
    notes = "Die Defias-Kette ist sehr lang und gibt am Ende eine starke Belohnung - unbedingt vorher machen.",
  },
  {
    key = "SFK", name = "Burg Schattenfang", en = "Shadowfang Keep",
    zone = "Silberwald", entrance = "Burg südlich von Pyrewood",
    min = 20, max = 30, opt = {22, 26},
    quests = {
      { n = "Todespirscher in Schattenfang", ne = "Deathstalkers in Shadowfang", g = "Hochexekutor Hadrec", l = "Das Grabmal, Silberwald", f = "H" },
      { n = "Arugal muss sterben", ne = "Arugal Must Die", g = "Dalar Dämmerweber", ge = "Dalar Dawnweaver", l = "Das Grabmal, Silberwald", f = "H" },
      { n = "Das Buch des Ur", ne = "The Book of Ur", g = "Hüter Bel'dugur", l = "Unterstadt, Apothekarium", f = "H" },
      { n = "Die Prüfung der Rechtschaffenheit", ne = "The Test of Righteousness", g = "Jordan Stilwell", l = "Eisenschmiede, Eingang (nur Paladine)", f = "A" },
    },
    notes = "Für die Allianz gibt es hier kaum Quests - trotzdem gute Beute.",
  },
  {
    key = "BFD", name = "Tiefschwarze Grotte", en = "Blackfathom Deeps",
    zone = "Eschental", entrance = "Zoram-Strand, Küste im Nordwesten (unter Wasser)",
    min = 24, max = 32, opt = {26, 29},
    quests = {
      { n = "Wissen in der Tiefe", ne = "Knowledge in the Deeps", g = "Gerrig Knochengriff", ge = "Gerrig Bonegrip", l = "Eisenschmiede, Die verlassene Höhle", f = "A" },
      { n = "Die Verderbnis erforschen", ne = "Researching the Corruption", g = "Gershala Nachtflüstern", ge = "Gershala Nightwhisper", l = "Auberdine, Dunkelküste", f = "A" },
      { n = "Der Fall des Zwielichts", ne = "Twilight Falls", g = "Argentumwache Manados", l = "Darnassus, Terrasse der Handwerker", f = "A" },
      { n = "Die Essenz von Aku'Mai", ne = "The Essence of Aku'Mai", g = "Je'neu Sancrea", l = "Zoram'gar-Außenposten, Eschental", f = "H" },
      { n = "Bosheit in der Tiefschwarzen Grotte", ne = "Blackfathom Villainy", g = "Argentumwache Thaelrid", l = "in der Instanz", },
    },
  },
  {
    key = "STOCKS", name = "Das Verlies", en = "The Stockade",
    zone = "Sturmwind", entrance = "Kanäle in Sturmwind",
    min = 24, max = 32, opt = {26, 29}, faction = "Alliance",
    quests = {
      { n = "Den Aufstand niederschlagen", ne = "Quell The Uprising", g = "Aufseher Thelwasser", ge = "Aufseher Thelwater", l = "Eingang zum Verlies", f = "A" },
      { n = "Die Farbe des Blutes", ne = "The Color of Blood", g = "Nikova Raskol", l = "Sturmwind, Altstadt", f = "A" },
      { n = "Verbrechen und Strafe", ne = "Crime and Punishment", g = "Ratsherr Millstipe", l = "Dunkelhain, Dämmerwald", f = "A" },
      { n = "Was man sät...", ne = "What Comes Around...", g = "Wache Berton", l = "Seenhain, Rotkammgebirge", f = "A" },
      { n = "Der Zorn sitzt tief", ne = "The Fury Runs Deep", g = "Motley Garmason", l = "Dun Modr, Sumpfland", f = "A" },
    },
  },
  {
    key = "GNOMER", name = "Gnomeregan", en = "Gnomeregan",
    zone = "Dun Morogh", entrance = "Westlich von Kharanos",
    min = 29, max = 38, opt = {31, 34},
    attune = {
      { n = "Werkstattschlüssel (optional)", t = "Nur für den Hintereingang. Für den normalen Weg nicht nötig." },
    },
    quests = {
      { n = "Rettet Techbot!", ne = "Save Techbot!", g = "Bruder Sarno", l = "Sturmwind, Kathedralenplatz", f = "A" },
      { n = "Gnogain", ne = "Gnogaine", g = "Ozzie Togglevolt", l = "Kharanos, Dun Morogh", f = "A" },
      { n = "Datenrettung", ne = "Data Rescue", g = "Meistermechaniker Gussrohr", ge = "Meistermechaniker Castpipe", l = "Eisenschmiede, Tüftlerstadt", f = "A" },
      { n = "Gnomeregan ist hiiiin!", ne = "Gnomer-gooooone!", g = "Scooty", l = "Beutebucht, Schlingendorntal", f = "H" },
      { n = "Krieg der Maschinen", ne = "Rig Wars", g = "Nogg", l = "Orgrimmar, Tal der Ehre", f = "H" },
      { n = "Eine schöne Bescherung", ne = "A Fine Mess", g = "Kernobee", l = "in der Instanz (Eskorte)" },
    },
  },
  {
    key = "RFK", name = "Kral der Klingenhauer", en = "Razorfen Kraul",
    zone = "Brachland (Süden)", entrance = "Südliches Brachland, an der Grenze zu Tausend Nadeln",
    min = 29, max = 38, opt = {31, 34},
    quests = {
      { n = "Blaublattknollen", ne = "Blueleaf Tubers", g = "Mebok Mizzyrix", l = "Ratschet" },
      { n = "Willix der Importeur", ne = "Willix the Importer", g = "Willix der Importeur", l = "in der Instanz (Eskorte)" },
      { n = "Die Sterblichkeit schwindet", ne = "Mortality Wanes", g = "Treshala Herbstbach", ge = "Treshala Fallowbrook", l = "Darnassus, Terrasse der Händler", f = "A" },
      { n = "Guano, Guano, Guano!", ne = "Going, Going, Guano!", g = "Meisterapotheker Faranell", l = "Unterstadt, Apothekarium", f = "H" },
      { n = "Die Vettel des Krals", ne = "The Crone of the Kraul", g = "Auld Steinturm", ge = "Auld Stonespire", l = "Donnerfels", f = "H" },
    },
  },
  {
    key = "SMGY", name = "Scharlachrotes Kloster: Friedhof", en = "Scarlet Monastery: Graveyard",
    zone = "Tirisfal", entrance = "Nordöstliches Tirisfal",
    min = 30, max = 38, opt = {32, 35},
    quests = {
      { n = "Ins Scharlachrote Kloster (alle Flügel)", ne = "Into The Scarlet Monastery (alle Flügel)", g = "Varimathras", l = "Unterstadt, Königsviertel", f = "H" },
      { n = "Herzen des Eifers", ne = "Hearts of Zeal", g = "Meisterapotheker Faranell", l = "Unterstadt, Apothekarium", f = "H" },
    },
  },
  {
    key = "SMLIB", name = "Scharlachrotes Kloster: Bibliothek", en = "Scarlet Monastery: Library",
    zone = "Tirisfal", entrance = "Nordöstliches Tirisfal",
    min = 33, max = 41, opt = {35, 38},
    attune = {
      { n = "Scharlachroter Schlüssel", t = "Liegt im Bibliotheksflügel. Wird für Waffenkammer und Kathedrale gebraucht." },
    },
    quests = {
      { n = "Mythologie der Titanen", ne = "Mythology of the Titans", g = "Bibliothekarin Mae Bleichstaub", ge = "Bibliothekarin Mae Paledust", l = "Eisenschmiede, Halle der Forscher", f = "A" },
      { n = "Im Namen des Lichts (Kette)", ne = "In the Name of the Light (Kette)", g = "Raleigh der Andächtige", l = "Süderstade, Vorgebirge des Hügellands", f = "A" },
      { n = "Kompendium der Gefallenen", ne = "Compendium of the Fallen", g = "Weiser Wahrheitssucher", ge = "Weiser Truthseeker", l = "Donnerfels", f = "H" },
      { n = "Prüfung des Wissens (Kette)", ne = "Test of Lore (Kette)", g = "Parqual Fintallas", l = "Unterstadt", f = "H" },
      { n = "Herzen des Eifers", ne = "Hearts of Zeal", g = "Meisterapotheker Faranell", l = "Unterstadt, Apothekarium", f = "H" },
    },
  },
  {
    key = "SMARM", name = "Scharlachrotes Kloster: Waffenkammer", en = "Scarlet Monastery: Armory",
    zone = "Tirisfal", entrance = "Nordöstliches Tirisfal",
    min = 36, max = 44, opt = {38, 41},
    attune = {
      { n = "Scharlachroter Schlüssel", t = "Aus der Bibliothek. Ein Gruppenmitglied reicht (oder Schurke mit Schlossknacken)." },
    },
    quests = {
      { n = "Ins Scharlachrote Kloster", ne = "Into The Scarlet Monastery", g = "Varimathras", l = "Unterstadt, Königsviertel", f = "H" },
      { n = "Im Namen des Lichts", ne = "In the Name of the Light", g = "Raleigh der Andächtige", l = "Süderstade", f = "A" },
    },
  },
  {
    key = "SMCATH", name = "Scharlachrotes Kloster: Kathedrale", en = "Scarlet Monastery: Cathedral",
    zone = "Tirisfal", entrance = "Nordöstliches Tirisfal",
    min = 38, max = 46, opt = {40, 43},
    attune = {
      { n = "Scharlachroter Schlüssel", t = "Aus der Bibliothek." },
    },
    quests = {
      { n = "Ins Scharlachrote Kloster (Mograine, Weißsträhne)", ne = "Into The Scarlet Monastery (Mograine, Whitemane)", g = "Varimathras", l = "Unterstadt, Königsviertel", f = "H" },
      { n = "Im Namen des Lichts (Mograine, Weißsträhne)", ne = "In the Name of the Light (Mograine, Whitemane)", g = "Raleigh der Andächtige", l = "Süderstade", f = "A" },
    },
  },
  {
    key = "RFD", name = "Hügel der Klingenhauer", en = "Razorfen Downs",
    zone = "Brachland / Tausend Nadeln", entrance = "Direkt an der Grenze Brachland - Tausend Nadeln",
    min = 37, max = 46, opt = {39, 42},
    quests = {
      { n = "Eine Schar des Bösen", ne = "A Host of Evil", g = "Myriam Mondsang", ge = "Myriam Moonsinger", l = "Vor dem Kral der Klingenhauer, Brachland" },
      { n = "Das Götzenbild auslöschen", ne = "Extinguishing the Idol", g = "Belnistrasz", l = "in der Instanz (Eskorte/Event)" },
      { n = "Bringt das Licht", ne = "Bring the Light", g = "Erzbischof Benedictus", l = "Sturmwind, Kathedrale des Lichts", f = "A" },
      { n = "Eine unheilige Allianz", ne = "An Unholy Alliance", g = "Varimathras", l = "Unterstadt, Königsviertel", f = "H" },
      { n = "Bringt das Ende", ne = "Bring the End", g = "Andrew Brownell", l = "Unterstadt, Magierviertel", f = "H" },
    },
  },
  {
    key = "ULDA", name = "Uldaman", en = "Uldaman",
    zone = "Ödland", entrance = "Nordöstliches Ödland",
    min = 41, max = 51, opt = {43, 47},
    quests = {
      { n = "Die verschollenen Zwerge", ne = "The Lost Dwarves", g = "Prospektor Sturmlanze", ge = "Prospektor Stormpike", l = "Eisenschmiede, Halle der Forscher", f = "A" },
      { n = "Reagenzien aus Uldaman", ne = "Uldaman Reagent Run", g = "Ghak Heilhand", ge = "Ghak Healtouch", l = "Thelsamar, Loch Modan", f = "A" },
      { n = "Zurückgeholte Schätze", ne = "Reclaimed Treasures", g = "Krom Starkarm", ge = "Krom Stoutarm", l = "Eisenschmiede, Halle der Forscher", f = "A" },
      { n = "Die verlorene Halskette (Kette)", ne = "Necklace Recovery (Kette)", g = "Dran Droffers", l = "Orgrimmar, Die Gasse", f = "H" },
      { n = "Reagenzien aus dem Ödland II", ne = "Badlands Reagent Run II", g = "Jarkal Moosmeld", ge = "Jarkal Mossmeld", l = "Kargath, Ödland", f = "H" },
      { n = "Machtsteine", ne = "Power Stones", g = "Rigglefuzz", l = "Ödland (Lager im Osten)" },
      { n = "Die Platinscheiben", ne = "The Platinum Discs", g = "Steinwächter-Disk", l = "in der Instanz" },
    },
  },
  {
    key = "ZF", name = "Zul'Farrak", en = "Zul'Farrak",
    zone = "Tanaris", entrance = "Nordwestliches Tanaris",
    min = 44, max = 54, opt = {46, 50},
    attune = {
      { n = "Schlägel von Zul'Farrak (optional)", t = "Zum Beschwören von Gahz'rilla. Nicht nötig für den Rest." },
    },
    quests = {
      { n = "Wünschelrute-o-matik", ne = "Divino-matic Rod", g = "Chefingenieur Bilgewhizzle", l = "Gadgetzan, Tanaris" },
      { n = "Trollzorn", ne = "Troll Temper", g = "Trenton Lichthammer", ge = "Trenton Lighthammer", l = "Gadgetzan, Tanaris" },
      { n = "Skarabäuspanzer", ne = "Scarab Shells", g = "Tran'rek", l = "Gadgetzan, Tanaris" },
      { n = "Gahz'rilla", g = "Wizzle Messingbolzen", ge = "Wizzle Brassbolts", l = "Schimmernde Ebene, Tausend Nadeln" },
      { n = "Die Prophezeiung von Mosh'aru", ne = "The Prophecy of Mosh'aru", g = "Yeh'kinya", l = "Dampfdruckpier, Tanaris" },
      { n = "Diadem der Tiefe", ne = "Tiara of the Deep", g = "Tabetha", l = "Düstermarschen", },
      { n = "Nekrums Medaillon", ne = "Nekrum's Medallion", g = "Thadius Grimmschatten", ge = "Thadius Grimshade", l = "Burg Nethergarde, Verwüstete Lande" },
    },
  },
  {
    key = "MARA", name = "Maraudon", en = "Maraudon",
    zone = "Desolace", entrance = "Westliches Desolace (Zentaurenhöhle)",
    min = 46, max = 55, opt = {48, 51},
    attune = {
      { n = "Szepter von Celebras (optional)", t = "Kette 'Legenden von Maraudon'. Erlaubt Abkürzung direkt zum inneren Teil." },
    },
    quests = {
      { n = "Legenden von Maraudon", ne = "Legends of Maraudon", g = "Cavindra", l = "Vor dem Instanzeingang" },
      { n = "Die Anweisungen des Ausgestoßenen", ne = "The Pariah's Instructions", g = "Zentauren-Ausgestoßener", ge = "Zentaurenparia", l = "Südliches Desolace" },
      { n = "Verderbnis von Erde und Saat", ne = "Corruption of Earth and Seed", g = "Hüter Marandis", l = "Nijels Punkt, Desolace", f = "A" },
      { n = "Verderbnis von Erde und Saat", ne = "Corruption of Earth and Seed", g = "Selendra", l = "Schattenflucht, Desolace", f = "H" },
      { n = "Verdrehtes Böses", ne = "Twisted Evils", g = "Willow", l = "Desolace", f = "A" },
      { n = "Verdrehtes Böses", ne = "Twisted Evils", g = "Vark Kampfnarbe", ge = "Vark Battlescar", l = "Schattenflucht, Desolace", f = "H" },
      { n = "Schattensplitterfragmente", ne = "Shadowshard Fragments", g = "Erzmagier Tervosh", l = "Theramore, Düstermarschen", f = "A" },
      { n = "Schattensplitterfragmente", ne = "Shadowshard Fragments", g = "Uthel'nay", l = "Orgrimmar, Tal der Geister", f = "H" },
    },
  },
  {
    key = "ST", name = "Der Tempel von Atal'Hakkar", en = "Sunken Temple",
    zone = "Sümpfe des Elends", entrance = "Im See in der Mitte der Sümpfe (unter Wasser)",
    min = 50, max = 60, opt = {52, 56},
    quests = {
      { n = "Der Tempel von Atal'Hakkar", ne = "The Temple of Atal'Hakkar", g = "Brohann Fassbauch", ge = "Brohann Caskbelly", l = "Sturmwind, Zwergendistrikt", f = "A" },
      { n = "Der Tempel von Atal'Hakkar", ne = "The Temple of Atal'Hakkar", g = "Fel'Zerul", l = "Steinard, Sümpfe des Elends", f = "H" },
      { n = "In die Tiefe / Das Geheimnis des Kreises", ne = "Into the Depths / Secret of the Circle", g = "Marvon Nietensucher", ge = "Marvon Rivetseeker", l = "Tanaris (südlich von Gadgetzan)" },
      { n = "Jammal'an der Prophet", ne = "Jammal'an the Prophet", g = "Atal'ai-Verbannter", l = "Hinterland" },
    },
  },
  {
    key = "BRD", name = "Schwarzfelstiefen", en = "Blackrock Depths",
    zone = "Schwarzfels", entrance = "Schwarzfels (zwischen Sengender Schlucht und Brennender Steppe)",
    min = 52, max = 60, opt = {54, 57},
    attune = {
      { n = "Schattenschmiedeschlüssel", t = "Quest 'Das Vermächtnis der Dunkeleisenzwerge' von Franclorn Schmiedevater (Geist, nur als Toter sichtbar, mitten in Schwarzfels). Öffnet viele Türen." },
    },
    quests = {
      { n = "Kharan Mighthammer / Die königliche Rettung", ne = "Kharan Mighthammer / The Royal Rescue", g = "König Magni Bronzebart", ge = "König Magni Bronzebeard", l = "Eisenschmiede, Thronsaal", f = "A" },
      { n = "Hurley Pechatem", ne = "Hurley Blackbreath", g = "Ragnar Donnerbräu", ge = "Ragnar Thunderbrew", l = "Kharanos, Dun Morogh", f = "A" },
      { n = "Marschall Windsor (Onyxia-Kette)", ne = "Marshal Windsor (Onyxia-Kette)", g = "Marschall Maxwell", l = "Morgans Wacht, Brennende Steppe", f = "A" },
      { n = "Kommandant Gor'shak (Kette)", ne = "Commander Gor'shak (Kette)", g = "Galamav der Schütze", l = "Kargath, Ödland", f = "H" },
      { n = "Das verlorene Donnerbräu-Rezept", ne = "Lost Thunderbrew Recipe", g = "Schattenmagierin Vivian Lagrave", l = "Kargath, Ödland", f = "H" },
      { n = "Ribbly Schraubstutz", ne = "Ribbly Screwspigot", g = "Yuka Schraubstutz", ge = "Yuka Screwspigot", l = "Flammenkamm, Brennende Steppe" },
      { n = "Das Herz des Berges", ne = "The Heart of the Mountain", g = "Maxwort Überglanz", ge = "Maxwort Uberglint", l = "Flammenkamm, Brennende Steppe" },
    },
  },
  {
    key = "LBRS", name = "Untere Schwarzfelsspitze", en = "Lower Blackrock Spire",
    zone = "Schwarzfels", entrance = "Schwarzfels, oberer Bereich",
    min = 55, max = 60, opt = {57, 58},
    quests = {
      { n = "Siegel des Aufstiegs (Schlüssel für die Obere Spitze)", ne = "Seal of Ascension (UBRS-Schlüssel)", g = "Vaelan", l = "in der Instanz, gleich am Anfang" },
      { n = "Bijous Habseligkeiten", ne = "Bijou's Belongings", g = "Bijou", l = "in der Instanz" },
      { n = "Kiblers exotische Tiere", ne = "Kibler's Exotic Pets", g = "Kibler", l = "Flammenkamm, Brennende Steppe" },
      { n = "Muttermilch", ne = "Mother's Milk", g = "Zerlumpter John", ge = "Ragged John", l = "Brennende Steppe" },
      { n = "Wichtige Dokumente der Schwarzfelsorcs (Onyxia-Kette)", ne = "Important Blackrock Documents (Onyxia-Kette)", g = "Kriegsherr Blutzahn", ge = "Warlord Goretooth", l = "Kargath, Ödland", f = "H" },
    },
  },
  {
    key = "UBRS", name = "Obere Schwarzfelsspitze", en = "Upper Blackrock Spire",
    zone = "Schwarzfels", entrance = "Schwarzfels, oberer Bereich (gleicher Eingang wie LBRS)",
    min = 59, max = 60, opt = {60, 60}, maxGroup = 10,
    attune = {
      { n = "Siegel des Aufstiegs", t = "Kette 'Siegel des Aufstiegs' von Vaelan (Untere Schwarzfelsspitze). 3 Edelsteine von Omokk, Vosh'gajin und Voone + 'Schmuckloses Siegel' (Drop von normalen Gegnern), danach zu Glutsturm (Düstermarschen). Einer in der Gruppe reicht." },
    },
    quests = {
      { n = "Für die Horde! (Rend Schwarzfaust)", ne = "For The Horde! (Rend Blackhand)", g = "Thrall", l = "Orgrimmar, Tal der Weisheit", f = "H" },
      { n = "Blut des Schwarzen Drachenchampions (Onyxia-Kette)", ne = "Blood of the Black Dragon Champion (Onyxia-Kette)", g = "Onyxia-Kette", l = "siehe Onyxia" },
    },
  },
  {
    key = "DME", name = "Düsterbruch: Ost", en = "Dire Maul: East",
    zone = "Feralas", entrance = "Mitte von Feralas (Ostseite der Ruinen)",
    min = 54, max = 60, opt = {56, 58},
    attune = {
      { n = "Mondsichelschlüssel", t = "Droppt von Pusillin in Düsterbruch Ost. Öffnet Düsterbruch West und Nord." },
    },
    quests = {
      { n = "Pusillin und der Älteste Azj'Tordin", ne = "Pusillin and the Elder Azj'Tordin", g = "Azj'Tordin", l = "Lariss-Pavillon, Feralas" },
      { n = "Lethtendris' Netz", ne = "Lethtendris's Web", g = "Latronicus Mondspeer", ge = "Latronicus Moonspear", l = "Mondfederfeste, Feralas", f = "A" },
      { n = "Lethtendris' Netz", ne = "Lethtendris's Web", g = "Talo Dornhuf", ge = "Talo Thornhoof", l = "Camp Mojache, Feralas", f = "H" },
      { n = "Splitter der Teufelsranke", ne = "Shards of the Felvine", g = "Rabine Saturna", l = "Nachthafen, Mondlichtung" },
    },
  },
  {
    key = "DMW", name = "Düsterbruch: West", en = "Dire Maul: West",
    zone = "Feralas", entrance = "Mitte von Feralas (Westseite der Ruinen)",
    min = 56, max = 60, opt = {58, 59},
    attune = {
      { n = "Mondsichelschlüssel", t = "Aus Düsterbruch Ost (Pusillin). Oder Schurke mit Schlossknacken." },
    },
    quests = {
      { n = "Elfenlegenden", ne = "Elven Legends", g = "Gelehrter Runendorn", ge = "Gelehrter Runethorn", l = "Mondfederfeste, Feralas", f = "A" },
      { n = "Elfenlegenden", ne = "Elven Legends", g = "Weiser Korolusk", l = "Camp Mojache, Feralas", f = "H" },
      { n = "Der Wahnsinn im Innern / Der Schatz der Shen'dralar", ne = "The Madness Within / The Treasure of the Shen'dralar", g = "Shen'dralar-Geist", l = "in der Instanz" },
    },
  },
  {
    key = "DMN", name = "Düsterbruch: Nord", en = "Dire Maul: North",
    zone = "Feralas", entrance = "Mitte von Feralas (Nordseite der Ruinen)",
    min = 56, max = 60, opt = {58, 59},
    attune = {
      { n = "Mondsichelschlüssel", t = "Aus Düsterbruch Ost (Pusillin)." },
    },
    quests = {
      { n = "Eine kaputte Falle / Der Gordok-Ogeranzug", ne = "A Broken Trap / The Gordok Ogre Suit", g = "Knot Zwingschraub", ge = "Knot Thimblejack", l = "in der Instanz" },
    },
    notes = "Tribut-Lauf (König Gordok am Leben lassen, alle Wachen 'leise' umgehen) gibt Buffs und extra Beute.",
  },
  {
    key = "SCHOLO", name = "Scholomance", en = "Scholomance",
    zone = "Westliche Pestländer", entrance = "Caer Darrow (Insel im See)",
    min = 58, max = 60, opt = {60, 60},
    attune = {
      { n = "Skelettschlüssel", t = "Kette 'Der Schlüssel zur Scholomance': Allianz bei Kommandant Ashlam Tapferfaust (Kaltwindlager), Horde bei Hochexekutor Derrington (Das Bollwerk). Ohne Schlüssel nur mit Schurke (Schlossknacken 280)." },
    },
    quests = {
      { n = "Verseuchte Jungtiere", ne = "Plagued Hatchlings", g = "Alchemist Arbington", l = "Kaltwindlager, Westliche Pestländer", f = "A" },
      { n = "Verseuchte Jungtiere", ne = "Plagued Hatchlings", g = "Apotheker Dithers", l = "Das Bollwerk, Tirisfal", f = "H" },
      { n = "Das Vermögen der Familie Barov", ne = "Barov Family Fortune", g = "Weldon Barov", l = "Kaltwindlager", f = "A" },
      { n = "Das Vermögen der Familie Barov", ne = "Barov Family Fortune", g = "Alexi Barov", l = "Das Bollwerk", f = "H" },
      { n = "Doktor Theolen Krastinov, der Schlächter", ne = "Doctor Theolen Krastinov, the Butcher", g = "Eva Sarkhoff", l = "Caer Darrow (vor der Instanz)" },
      { n = "Kirtonos der Herold", ne = "Kirtonos the Herald", g = "Eva Sarkhoff", l = "Caer Darrow (vor der Instanz)" },
      { n = "Gambit der Morgendämmerung", ne = "Dawn's Gambit", g = "Betina Bigglezink", l = "Kapelle des Hoffnungsvollen Lichts, Östl. Pestländer" },
    },
  },
  {
    key = "STRAT", name = "Stratholme", en = "Stratholme",
    zone = "Östliche Pestländer", entrance = "Norden der Östl. Pestländer (Haupttor und Diensteingang)",
    min = 58, max = 60, opt = {60, 60},
    attune = {
      { n = "Schlüssel zur Stadt (optional)", t = "Für den Diensteingang (Untoten-Seite). Droppt von Magistrat Barthilas." },
    },
    quests = {
      { n = "Die Bitte eines Toten", ne = "Dead Man's Plea", g = "Anthion Harmon", l = "Geist vor dem Eingang (nur mit Spektralbrille sichtbar)" },
      { n = "Der Archivar", ne = "The Archivist", g = "Herzog Nicholas Zverenhoff", l = "Kapelle des Hoffnungsvollen Lichts" },
      { n = "Häuser der Heiligen", ne = "Houses of the Holy", g = "Leonid Barthalomew der Verehrte", ge = "Leonid Barthalomew", l = "Kapelle des Hoffnungsvollen Lichts" },
      { n = "Der große Fras Siabi", ne = "The Great Fras Siabi", g = "Smokey LaRue", l = "Kapelle des Hoffnungsvollen Lichts" },
    },
  },

  -- ===== Neu in WoW Forever (Daten: Warcraft Wiki, Dez. 2026) =====
  -- Dungeon- und Questnamen hier sind eigene Übersetzungen (offizielle deutsche Namen unbekannt).
  {
    key = "HOT", name = "Halle der Thane", en = "Hall of Thanes", new = true,
    zone = "Eisenschmiede", entrance = "Unter dem Hohen Sitz, links bei Deliana (44.0, 51.8) die Treppe runter",
    min = 13, max = 20, opt = {15, 18}, faction = "Alliance",
    quests = {
      { n = "Ein Besucher in Dun Morogh (optional)", ne = "A Visitor to Dun Morogh", g = "Beldin Stahlgrill", ge = "Beldin Steelgrill", l = "Kharanos, Dun Morogh (50.4, 49.0)", f = "A" },
      { n = "Farsens Wacht -> Im Keim ersticken -> Vorstoß ins Alte Eisenschmiede", ne = "Farsen's Watch -> Nip 'Em in the Bud -> Old Ironforge Incursion", g = "Erdseher Farsen", ge = "Earthseer Farsen", l = "Dun Morogh (64.8, 58.4)", f = "A" },
      { n = "Wichtige Erbstücke", ne = "Important Heirlooms", g = "Thom Filch", l = "Eisenschmiede (32.2, 44.4)", f = "A" },
      { n = "Die ruhelosen Toten", ne = "The Restless Dead", g = "Afadra Dunwall", l = "Eisenschmiede (33.7, 47.5)", f = "A" },
      { n = "Ein alter Groll", ne = "An Ancient Grudge", g = "Geisterhafter Diener", ge = "Ghostly Attendant", l = "in der Instanz" },
    },
    notes = "Die Hauptkette (Erdseher Farsen) geht schon ab Level 9. Zwei weitere Quests starten durch Gegenstände in der Instanz (Karte, Vertrag).",
  },
  {
    key = "ROL", name = "Ruinen von Lordaeron", en = "Ruins of Lordaeron", new = true,
    zone = "Tirisfal", entrance = "Ruinen über Unterstadt, nahe dem Zugang von Brill (Unterstadt 70.4, 11.4)",
    min = 15, max = 22, opt = {16, 20},
    quests = {
      { n = "Scheußliche Kreaturen", ne = "Abominable Creatures", g = "Hauptmann Truman", ge = "Captain Truman", l = "in der Instanz", f = "A" },
      { n = "Vergiss nicht, dass ich dich liebe (Kette)", ne = "Remember That I Love You", g = "Zerknittertes Papier (Drop)", ge = "Crumpled Paper", l = "in der Instanz, Abgabe bei Waisenmatrone Nightingale, Sturmwind (47.2, 38.4)", f = "A" },
      { n = "Blutiges Abzeichen", ne = "Bloodied Insignia", g = "Gegenstand (Drop)", l = "in der Instanz", f = "A" },
      { n = "Eine verängstigte Bitte", ne = "A Frightened Request", g = "Tabitha Heartweaver", l = "Silberwald (44.4, 42.8)", f = "H" },
      { n = "Gerechtigkeit des Lichts", ne = "Light's Justice", g = "Morbin Lightbane", l = "Unterstadt (57.8, 88.2)", f = "H" },
      { n = "Endlose Qual (Kette)", ne = "Unending Torment", g = "Meisterapotheker Faranell", ge = "Master Apothecary Faranell", l = "Unterstadt (48.4, 69.4)", f = "H" },
      { n = "Die neue Seuche", ne = "The New Plague", g = "Theodore Griffs", l = "Unterstadt (46.6, 71.8)", f = "H" },
      { n = "Der Zorn von Rath'mael", ne = "The Wrath of Rath'mael", g = "Todeswache Kristof", ge = "Deathguard Kristof", l = "Tirisfal (65.2, 60.2)", f = "H" },
    },
    notes = "Allianz-Quests gibt es nur in der Instanz. Weiter Weg für die Allianz: Schiff nach Süderstade, durch den Silberwald nach Tirisfal (PvP-Gefahr).",
  },
  {
    key = "EXC", name = "Ausgrabungsstätte: Sumpfland", en = "Excavation Site: Wetlands", new = true,
    zone = "Sumpfland", entrance = "Über Whelgars Ausgrabungsstätte (53.4, 65.3)",
    min = 26, max = 33, opt = {29, 32},
    quests = {
      { n = "Tägliche Lieferung (Kette)", ne = "Daily Delivery", g = "Einar Stonegrip", l = "Sumpfland (49.8, 39.4)", f = "A" },
      { n = "Junge Krokiliskenhäute -> Hochlandbälge / Pflichten eines Lehrlings", ne = "Young Crocolisk Skins -> Highland Hides / Apprentice's Duties", g = "James Halloran", l = "Menethil (8.6, 55.6)", f = "A" },
      { n = "Schrecken im Hochland", ne = "Horrors in the Highland", g = "Rethiel der Grünwächter", ge = "Rethiel the Greenwarden", l = "Sumpfland (56.2, 40.4)", f = "A" },
      { n = "Auf der Suche nach Caitlin (Kette)", ne = "Seeking Caitlin", g = "Llana", l = "Eschental (35.0, 48.4), weiter bei Caitlin Grassman, Sumpfland (11.8, 58.6)", f = "A" },
      { n = "Prähistorisches Prisma", ne = "Prehistoric Prism", g = "Prospektor Whelgar", ge = "Prospector Whelgar", l = "Sumpfland (38.8, 52.2)", f = "A" },
      { n = "Suche nach Songblade (Kette)", ne = "Songblade Search", g = "Dorin Songblade", l = "Rotkammgebirge (30.8, 46.6)", f = "A" },
      { n = "Geschmackswandel", ne = "Changing Tastes", g = "Borstan", l = "Orgrimmar (57.4, 53.4)", f = "H" },
      { n = "Gerüchte über die Drachenmal", ne = "Dragonmaw Rumors", g = "Zaruk", l = "Hammerfall, Arathihochland (74.4, 35.6)", f = "H" },
    },
    notes = "Quests ab Level 24, aber der Endboss ist Level 31 - nicht zu früh reingehen. Der Endboss droppt eine weitere Quest (Titanenrelikt).",
  },
  {
    key = "DAL", name = "Stadt Dalaran", en = "City of Dalaran", new = true,
    zone = "Alteracgebirge", entrance = "Kanalgitter an der Westmauer von Dalaran (8, 61)",
    min = 28, max = 35, opt = {30, 33},
    attune = {
      { n = "Dalaran-Kanalschlüssel", t = "Einer in der Gruppe braucht ihn. Gibt es sofort beim Abbild von Erzmagierin Modera, Südufer des Lordamere-Sees im Silberwald (68.6, 45.1)." },
    },
    quests = {
      { n = "Eine alarmierende Bitte -> Herz der Störung -> Freund der Kirin Tor", ne = "An Alarming Request -> Heart of Disruption -> Friend of the Kirin Tor", g = "Gesandter Jacques", ge = "Emissary Jacques", l = "Süderstade (48.3, 60.1)", f = "A" },
      { n = "Eine grüne Probe", ne = "A Green Sample", g = "Shylamiir", l = "Sturmwind (31.3, 62.9)", f = "A" },
      { n = "Überwältigende Macht", ne = "Power Overwhelming", g = "Hochzauberer Andromath", ge = "High Sorcerer Andromath", l = "Sturmwind (37.6, 81.6)", f = "A" },
      { n = "Arkaner Hunger", ne = "Starving Arcane", g = "Abbild von Erzmagierin Modera", ge = "Image of Archmage Modera", l = "Silberwald (68.6, 45.2)", f = "A" },
      { n = "Einbruch ins Gefängnis (Kette, inkl. Schlüssel)", ne = "Prison Break In", g = "Magus Wordeen Voidglare", l = "Tarrens Mühle (61.6, 20.8)", f = "H" },
      { n = "Quelle der Macht", ne = "Source of Power", g = "Doktor Martin Felben", l = "Unterstadt (46.6, 74.4)", f = "H" },
      { n = "Der Grabritter", ne = "The Grave Knight", g = "Melisara", l = "Tarrens Mühle (62.6, 20.6)", f = "H" },
    },
  },
  {
    key = "DROWN", name = "Die versunkene Stadt", en = "The Drowned City", new = true,
    zone = "Schlingendorntal", entrance = "Unter Wasser südlich der Geisterinsel, westlich von Grom'gol (21, 28)",
    min = 35, max = 42, opt = {38, 41},
    quests = {
      { n = "Die zweite Rebellion / Schlechte Medizin -> Trollhexerei -> Zweiter Versuch mit Wasser", ne = "The Second Rebellion / Bad Medicine -> Troll Witchery -> Take Two With Water", g = "Sergeant Yohwa", l = "Rebellenlager, Schlingendorntal", f = "A" },
      { n = "Magie der versunkenen Stadt", ne = "Magics of the Drowned City", g = "Gelehrter Dibbs", ge = "Loremaster Dibbs", l = "Rebellenlager oder Dalaran", f = "A" },
      { n = "Uralte Geheimnisse der Gurubashi", ne = "Ancient Gurubashi Secrets", g = "Erzmagier Timear", ge = "Archmage Timear", l = "Rebellenlager oder Dalaran", f = "A" },
      { n = "Zwielichtige Salzseher / Der Salzseher-Kapitän", ne = "Shady Saltseers / The Saltseer Captain", g = "Krazek", l = "Beutebucht" },
      { n = "Die versunkene Stadt (Kette)", ne = "The Drowned City", g = "Kin'weelay", l = "Grom'gol", f = "H" },
      { n = "Uraltes Götzenbild der Gurubashi", ne = "Ancient Gurubashi Idol", g = "Mazu'kon", l = "Grom'gol", f = "H" },
    },
    notes = "Quests ab Level 30, Endboss ist Level 40. Nächster Flugpunkt für die Allianz: Beutebucht.",
  },
  {
    key = "KROL", name = "Festung Krol'dok", en = "Krol'dok Stronghold", new = true,
    zone = "Riverglades", entrance = "Nördlich von Sunnyglade (39, 39), nahe dem Übergang vom Ödland/Rotkammgebirge",
    min = 40, max = 47, opt = {41, 45},
    quests = {
      { n = "Verweilende Essenz (Kette)", ne = "Lingering Essence", g = "Sergeant Riftan", l = "Riverglades (30.6, 49.0)", f = "A" },
      { n = "Weitere Quests", g = "verschiedene", l = "Riverglades (Burg Farholde), eine Allianz-Quest startet in Dalaran", f = "A" },
      { n = "Ein Zeichen der Rache", ne = "A Token of Vengeance", g = "Da'grosh", l = "Riverglades (Rog'mar)", f = "H" },
    },
    notes = "Nächster Flugpunkt Allianz: Burg Farholde (Farholde Keep).",
  },
  {
    key = "ALCAZ", name = "Gefängnis von Alcaz", en = "Alcaz Prison", new = true,
    zone = "Düstermarschen", entrance = "Insel Alcaz: im Westen an Land, nördlich in die Festung, Keller (75, 15)",
    min = 48, max = 55, opt = {50, 53},
    quests = {
      { n = "Unser Mann in Theramore (Startquest)", ne = "Our Man in Theramore", g = "Meister Mathias Shaw", ge = "Master Mathias Shaw", l = "Sturmwind (78.4, 70.6)", f = "A" },
      { n = "...oder: Das Tagebuch des Drachen", ne = "The Dragon's Journal", g = "Erzmagier Lan'dalock", ge = "Archmage Lan'dalock", l = "Dalaran, Alteracgebirge (15.4, 73.8)", f = "A" },
      { n = "Pass auf dich auf -> Die Rückkehr des Königs? -> Das geheime Gefängnis / Nasse Arbeit", ne = "Watch Yer Back -> The Return of the King? -> The Secret Prison / A Bit of Wet Work", g = "Sully McCleary", l = "Düstermarschen (66.2, 45.2)", f = "A" },
      { n = "Die vermissten Kor'kron (Kette)", ne = "The Missing Kor'kron", g = "Eitrigg", l = "Orgrimmar (34.2, 39.0)", f = "H" },
      { n = "Der Mann in den Eisenketten (geheime Kette)", ne = "The Man in the Iron Chains", g = "Mason Connery", l = "in der Instanz: 'Den Befrager' überspringen, nach dem Endboss zu ihm zurück" },
    },
    notes = "Quests ab Level 48, Endboss ist Level 51.",
  },
  {
    key = "BMH", name = "Schwarzschlundfeste", en = "Blackmaw Hold", new = true,
    zone = "Azshara", entrance = "Nördliches Azshara (Gebirge im Norden)",
    min = 55, max = 60, opt = {57, 60},
    notes = "Quests ab Level 45, Endboss ist Level 57. Das Wiki hat noch keine Questliste. Auch ein Zugang zum Raid Grabhügeltiefen.",
  },
  {
    key = "SHAPER", name = "Terrasse der Former", en = "Shaper's Terrace", new = true,
    zone = "Krater von Un'Goro", entrance = "Am nördlichen Pylon (56, 12)",
    min = 58, max = 60, opt = {59, 60},
    notes = "Das Wiki hat noch keine Questliste.",
  },

  -- ===== Schlachtzüge in WoW Forever =====
  {
    key = "ONY", name = "Onyxias Hort", en = "Onyxia's Lair", raid = true,
    zone = "Düstermarschen", entrance = "Drachensumpf (Wyrmbog), Süden der Düstermarschen",
    min = 60, max = 60, opt = {60, 60},
    notes = "40-Spieler-Schlachtzug. JEDER im Raid braucht das Drachenfeueramulett.",
    attune = {
      { n = "Allianz: Drachentöter-Kette", t = "Start 'Die Bedrohung durch die Drachenbrut' bei Helendis Flusshorn (Morgans Wacht, Brennende Steppe). Über Marschall Windsor (Schwarzfelstiefen), Sturmwind (Lady Prestor) bis General Drakkisath (Obere Schwarzfelsspitze) -> Drachenfeueramulett.", f = "A" },
      { n = "Horde: Befehl des Kriegsherrn", t = "Bei Kriegsherr Blutzahn (Kargath, Ödland), braucht 'Wichtige Dokumente der Schwarzfelsorcs' aus der Unteren Schwarzfelsspitze. Weiter über Rexxar (Desolace), Myranda die Vettel (Westl. Pestländer), Eitrigg bis Drakkisath (Obere Schwarzfelsspitze) -> Drachenfeueramulett.", f = "H" },
    },
  },
  {
    key = "BARROW", name = "Grabhügeltiefen", en = "Barrow Deeps", raid = true, new = true,
    zone = "Hyjal", entrance = "Eingänge am Berg Hyjal, in Winterquell und in der Schwarzschlundfeste",
    min = 60, max = 60, opt = {60, 60},
    notes = "Neuer 10-Spieler-Schlachtzug.",
  },
  {
    key = "HYJAL", name = "Hyjalgipfel", en = "Hyjal Summit", raid = true, new = true,
    zone = "Hyjal", entrance = "Ganz oben auf dem Berg Hyjal",
    min = 60, max = 60, opt = {60, 60},
    notes = "Neuer 20-Spieler-Schlachtzug.",
  },
}
