-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Fehler melden
-- * merkt sich Lua-Fehler und blockierte Aktionen, die vom Addon kommen (letzte 10, gespeichert)
-- * /ag fehler (oder Symbol im Schritt-Guide): Fenster mit fertigem Bericht zum Kopieren (Strg+A, Strg+C)
--   -> auf GitHub (Issues) melden oder weiterschicken (Addons dürfen nichts selbst senden)
-- /ag = alle Befehle (Hilfe), /ag <was> = Befehl
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end
local MAX_ERRORS = 10
local SUPPORT_URL = "github.com/Alu85/AluGuide/issues"

local function Errors()
  DungeonGuideDB = DungeonGuideDB or {}
  DungeonGuideDB.errors = DungeonGuideDB.errors or {}
  return DungeonGuideDB.errors
end

local function Meta(field)
  local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  return f and f(ADDON, field) or "?"
end

---------------------------------------------------------------------------
-- Fehler sammeln
---------------------------------------------------------------------------
local told = false
local function Remember(kind, msg)
  msg = tostring(msg or "?"):gsub("\r", "")
  if #msg > 600 then msg = msg:sub(1, 600) .. " ..." end
  local list = Errors()
  for _, e in ipairs(list) do
    if e.msg == msg then e.n = (e.n or 1) + 1; e.t = time(); return end
  end
  table.insert(list, 1, { kind = kind, msg = msg, t = time(), n = 1 })
  while #list > MAX_ERRORS do table.remove(list) end
  if not told then
    told = true
    C_Timer.After(1, function()
      print(PREFIX .. C("ff9933", "Ein Fehler im Addon ist aufgetreten. Mit /ag fehler kannst du ihn melden."))
    end)
  end
end

-- Lua-Fehler: nur die, deren Text unseren Ordnernamen enthält (Ursprung im Addon)
if geterrorhandler and seterrorhandler then
  local orig = geterrorhandler()
  seterrorhandler(function(msg, ...)
    if type(msg) == "string" and (msg:find(ADDON, 1, true) or msg:find("DungeonGuide", 1, true)) then
      pcall(Remember, "Lua-Fehler", msg)
    end
    if orig then return orig(msg, ...) end
  end)
end

-- vom Spiel blockierte Aktionen ("Alu Guide wurde geblockt")
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_ACTION_BLOCKED")
ev:RegisterEvent("ADDON_ACTION_FORBIDDEN")
ev:SetScript("OnEvent", function(_, event, addon, func)
  if addon == ADDON then
    Remember(event == "ADDON_ACTION_BLOCKED" and "Blockiert" or "Verboten", tostring(func))
  end
end)

-- für andere Teile des Addons: abgefangene Fehler (pcall) melden
function DG.ReportError(where, err)
  Remember("Abgefangen", tostring(where) .. ": " .. tostring(err))
end

---------------------------------------------------------------------------
-- Bericht
---------------------------------------------------------------------------
local function Report()
  local t = {}
  local function add(s) t[#t + 1] = s end
  local ver, build = "?", "?"
  if GetBuildInfo then ver, build = GetBuildInfo() end
  local class = UnitClass("player")
  local race = UnitRace and UnitRace("player") or "?"
  local zone = (GetRealZoneText and GetRealZoneText()) or "?"
  local sub = GetSubZoneText and GetSubZoneText() or ""
  local x, y
  local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  if map and C_Map.GetPlayerMapPosition then
    local p = C_Map.GetPlayerMapPosition(map, "player")
    if p then x, y = p:GetXY() end
  end
  add("=== Alu Guide Fehlerbericht ===")
  add("Was ist passiert? -> (hier kurz beschreiben)")
  add("Melden unter: " .. SUPPORT_URL)
  add("")
  add("Addon: " .. Meta("Version") .. " (" .. ADDON .. ")")
  add("Spiel: " .. tostring(ver) .. " / " .. tostring(build) .. " / " .. (GetLocale and GetLocale() or "?"))
  add("Charakter: Level " .. (UnitLevel("player") or "?") .. " " .. tostring(race) .. " " .. tostring(class) ..
      " (" .. (UnitFactionGroup and UnitFactionGroup("player") or "?") .. ")" ..
      ((DG.IsHC and DG.IsHC()) and " Hardcore" or ""))
  add("Ort: " .. zone .. (sub ~= "" and (" - " .. sub) or "") ..
      (x and string.format(" (%.1f, %.1f)", x * 100, y * 100) or "") .. (map and (" Karte " .. map) or ""))
  if DG.GuideStatus then
    local ok, s = pcall(DG.GuideStatus)
    if ok and s then add("Schritt-Guide: " .. s) end
  end
  add("Datum: " .. date("%d.%m.%Y %H:%M"))
  add("")
  local list = Errors()
  if #list == 0 then
    add("Keine Fehler gespeichert.")
  else
    add("Letzte Fehler (neueste zuerst):")
    for i, e in ipairs(list) do
      add(i .. ") " .. date("%d.%m. %H:%M", e.t) .. " " .. e.kind .. (e.n > 1 and (" x" .. e.n) or "") .. ": " .. e.msg)
    end
  end
  add("=== Ende ===")
  return table.concat(t, "\n")
end
DG.SupportReport = Report

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local win
local function Window()
  if win then return win end
  win = CreateFrame("Frame", "AluGuideSupport", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  win:SetSize(520, 380); win:SetPoint("CENTER"); win:SetFrameStrata("DIALOG")
  win:EnableMouse(true); win:SetMovable(true); win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
  if win.SetBackdrop then
    win:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                      tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    win:SetBackdropColor(0, 0, 0, 0.92); win:SetBackdropBorderColor(1, 0.82, 0, 0.9)
  end
  local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", 0, -10); title:SetText("Alu Guide - Fehler melden")
  local help = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  help:SetPoint("TOPLEFT", 12, -30); help:SetPoint("TOPRIGHT", -12, -30); help:SetJustifyH("LEFT")
  help:SetText("1. Oben kurz beschreiben, was passiert ist.  2. Strg+A, dann Strg+C (kopieren).\n" ..
               "3. Auf " .. SUPPORT_URL .. " als \"Fehler melden\" einfügen (mit Screenshot),\n" ..
               "    oder an den schicken, von dem du das Addon hast.")
  local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  local sf = CreateFrame("ScrollFrame", "AluGuideSupportScroll", win, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 12, -62); sf:SetPoint("BOTTOMRIGHT", -32, 40)
  local eb = CreateFrame("EditBox", nil, sf)
  eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetFontObject(ChatFontNormal)
  eb:SetWidth(470)
  eb:SetScript("OnEscapePressed", function() win:Hide() end)
  sf:SetScrollChild(eb)
  win.eb = eb
  local clear = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  clear:SetSize(150, 22); clear:SetPoint("BOTTOMLEFT", 12, 10); clear:SetText("Fehlerliste leeren")
  clear:SetScript("OnClick", function()
    DungeonGuideDB.errors = {}
    eb:SetText(Report())
    print(PREFIX .. "Gespeicherte Fehler gelöscht.")
  end)
  local sel = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  sel:SetSize(150, 22); sel:SetPoint("BOTTOMRIGHT", -12, 10); sel:SetText("Alles markieren")
  sel:SetScript("OnClick", function() eb:SetFocus(); eb:HighlightText() end)
  tinsert(UISpecialFrames, "AluGuideSupport")
  return win
end

function DG.ShowSupport()
  local w = Window()
  w.eb:SetText(Report())
  w:Show()
  w.eb:SetFocus()
  w.eb:HighlightText()
end

---------------------------------------------------------------------------
-- /alu
---------------------------------------------------------------------------
-- /ag = ein Befehl für alles ("Alu Guide"). /ag <was> [weitere Angaben] leitet an den jeweiligen Teil weiter.
-- Die alten Einzelbefehle (/sg, /dq, /nachkauf ...) und /alu funktionieren weiter.
local SUB = {
  guide = "DGSTEPGUIDE", sg = "DGSTEPGUIDE", schritt = "DGSTEPGUIDE",
  dungeon = "DGDQ", dungeons = "DGDQ", dq = "DGDQ",
  route = "DGLEVELGUIDE", lg = "DGLEVELGUIDE",
  jetzt = "DUNGEONGUIDE", minimap = "DUNGEONGUIDE", knopf = "DUNGEONGUIDE",
  nachkauf = "DGRESTOCK", plunder = "DGJUNK", taschen = "DGBAGS",
  aufraeumen = "DGCLEANUP", ["aufräumen"] = "DGCLEANUP", abgeben = "DGABGEBEN",
  ah = "DGAHPRICES", ahpreise = "DGAHPRICES", belohnung = "DGREWARD", autoquest = "DGAUTOQUEST",
  ruhestein = "DGHEARTH", rezepte = "DGREZEPTE", klasse = "DGKLASSE", teilen = "DGSHARE",
  reparieren = "DGREPAIR", questitems = "DGQUESTITEMS", rec = "DGRECORD", eprate = "DGXPRATE", ep = "DGXPRATE",
}
local KEEP_WORD = { jetzt = true, minimap = true, knopf = true }  -- diese Wörter gehen mit an den Befehl

local function Help()
  print(PREFIX .. "Version " .. Meta("Version") .. " - alle Befehle beginnen mit " .. C("ffd100", "/ag") .. ":")
  print("  /ag guide  Schritt-Guide (auch Linksklick auf den Minikarten-Knopf) · /ag dungeon  Dungeon-Quests · /ag route  Levelroute")
  print("  /ag jetzt  optimale Dungeons im Chat · /ag minimap  Minikarten-Knopf an/aus · /ag knopf  Knopf zurück an die Minikarte")
  print("  /ag nachkauf  Nachkauf-Liste · /ag plunder  Plunderverkauf · /ag taschen  Taschen aufräumen")
  print("  /ag aufraeumen  Questlog aufräumen · /ag abgeben  Abgaben · /ag ah  Auktionshaus-Preise")
  print("  /ag belohnung  Questbelohnungen · /ag autoquest  Quests annehmen/abgeben · /ag ruhestein  Ruhestein")
  print("  /ag rezepte  Rezepte deiner Charaktere · /ag klasse  Klassenquests · /ag ep  deine EP-Rate")
  print("  " .. C("ffd100", "Alt+Klick") .. " auf einen Gegenstand in der Tasche: wird beim nächsten Händler verkauft (nochmal = aufheben, Liste: /ag plunder liste)")
  print("  " .. C("ff9933", "/ag fehler") .. "  Fehler melden (Bericht zum Kopieren)")
  print("  Fehler und Ideen: " .. C("66ccff", SUPPORT_URL))
end

SLASH_ALUGUIDE1 = "/ag"
SLASH_ALUGUIDE2 = "/alu"
SlashCmdList.ALUGUIDE = function(msg)
  msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local word, rest = msg:match("^(%S+)%s*(.-)$")
  word = word and word:lower()
  if not word or word == "" or word == "hilfe" or word == "help" then Help() return end
  if word == "fehler" or word == "bug" or word == "support" then DG.ShowSupport() return end
  local key = SUB[word]
  if key and SlashCmdList[key] then
    SlashCmdList[key](KEEP_WORD[word] and word or rest)
  else
    print(PREFIX .. "Unbekannter Befehl: " .. word .. "  (/ag zeigt alle Befehle)")
  end
end

---------------------------------------------------------------------------
-- Neue Version? Addons dürfen nicht ins Internet - deshalb tauschen Alu-Guide-Nutzer in Gilde und Gruppe
-- unauffällig ihre Versionsnummer aus. Hat jemand eine neuere, kommt einmal ein Hinweis im Chat.
---------------------------------------------------------------------------
local VPREFIX = "AluGuideVer"
local function VerNum(v)
  local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.?(%d*)")
  if not a then return 0 end
  return tonumber(a) * 10000 + tonumber(b) * 100 + (tonumber(c) or 0)
end
local myVer = Meta("Version")
-- höchstens einmal am Tag (über alle Charaktere)
local function Notify(newer)
  local today = date("%Y-%m-%d")
  if DungeonGuideDB.verNotifiedDay == today then return end
  DungeonGuideDB.verNotifiedDay = today
  print(PREFIX .. C("ff9933", "Neue Version " .. newer .. " verfügbar (du hast " .. myVer .. ")") ..
        " - bitte über WowUp aktualisieren oder hier laden: " .. C("66ccff", "github.com/Alu85/AluGuide/releases"))
end

local lastSend = {}
local function SendVersion(channel)
  if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
  local now = GetTime()
  if lastSend[channel] and now - lastSend[channel] < 60 then return end
  lastSend[channel] = now
  pcall(C_ChatInfo.SendAddonMessage, VPREFIX, myVer, channel)
end

local vev = CreateFrame("Frame")
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
  pcall(C_ChatInfo.RegisterAddonMessagePrefix, VPREFIX)
  vev:RegisterEvent("CHAT_MSG_ADDON")
end
vev:RegisterEvent("PLAYER_ENTERING_WORLD")
vev:RegisterEvent("GROUP_ROSTER_UPDATE")
vev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
  if event == "CHAT_MSG_ADDON" then
    if prefix ~= VPREFIX then return end
    if VerNum(msg) > VerNum(myVer) then
      DungeonGuideDB.newestVer = msg
      Notify(msg)
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    -- schon früher eine neuere Version gesehen und immer noch nicht aktualisiert?
    local seen = DungeonGuideDB and DungeonGuideDB.newestVer
    if seen and VerNum(seen) > VerNum(myVer) then C_Timer.After(10, function() Notify(seen) end) end
    C_Timer.After(15, function()
      if IsInGuild and IsInGuild() then SendVersion("GUILD") end
      if IsInGroup and IsInGroup() then SendVersion(IsInRaid and IsInRaid() and "RAID" or "PARTY") end
    end)
  elseif event == "GROUP_ROSTER_UPDATE" then
    if IsInGroup and IsInGroup() then
      C_Timer.After(3, function() SendVersion(IsInRaid and IsInRaid() and "RAID" or "PARTY") end)
    end
  end
end)
