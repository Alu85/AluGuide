-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Questlog aufräumen: graue Quests, die nichts mehr bringen, zum Abbrechen vorschlagen
-- Bleiben immer: Klassenquests, fertige Quests und Botengänge mit Abgabe auf dem Weg und Vorquests
-- für eine Folgequest, die noch lohnt (z. B. eine höherstufige Dungeon-Quest).
-- /aufraeumen = Liste   /aufraeumen jetzt = diese Quests abbrechen (nur auf deinen Befehl)
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

local function Title(id)
  local t = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
  return (t and t ~= "") and t or ("Quest " .. id)
end

-- Quests im Log mit Level, fertig?, Anzahl Ziele und Log-Position
local function ReadLog()
  local t = {}
  local head  -- Überschrift im Questlog (z. B. "Saisonbedingt")
  if C_QuestLog and C_QuestLog.GetInfo and not GetQuestLogTitle then
    for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
      local info = C_QuestLog.GetInfo(i)
      if info and info.isHeader then head = info.title
      elseif info and info.questID then
        local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(info.questID) or {}
        t[info.questID] = { level = info.level, obj = #objs, index = i, head = head,
                            complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID) or false }
      end
    end
  elseif GetQuestLogTitle then
    for i = 1, (GetNumQuestLogEntries() or 0) do
      local r = { GetQuestLogTitle(i) }
      if r[4] or (not r[8] and r[1]) then head = r[1] end
      if r[8] and not r[4] then
        t[r[8]] = { level = r[2], obj = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i) or 1, index = i,
                    head = head, complete = (r[6] == 1 or r[6] == true) }
      end
    end
  end
  return t
end

-- Bleibt eine graue Quest trotzdem? Fertige Quests und Quests ohne Zähl-Ziel (Botengang, "finde die Kiste",
-- "lies die Notiz" - die meldet das Spiel sofort als fertig) bleiben nur, wenn die Abgabe hier oder auf dem
-- aktuellen Weg des Guides liegt. Echt erledigte Quests mit unbekanntem Abgabeort bleiben sicherheitshalber.
local SEASONAL = { ["Saisonbedingt"] = true, ["Seasonal"] = true }
local function KeepGrey(id, e)
  if e.head and SEASONAL[e.head] then return "saisonbedingt" end
  if not (e.complete or (e.obj or 0) == 0) then return nil end
  local way = DG.TurnInOnWay and DG.TurnInOnWay(id)
  if way == true then return "Abgabe hier oder auf deinem Weg" end
  if way == nil and e.complete and (e.obj or 0) > 0 then return "fertig, Abgabeort unbekannt" end
  return nil
end

local function Candidates(log)
  local list = {}
  for id, e in pairs(log or {}) do
    if DG.IsGreyLog and DG.IsGreyLog(id, e) and not KeepGrey(id, e) then
      list[#list + 1] = id
    end
  end
  table.sort(list)
  return list
end

-- für den Knopf im Schritt-Guide: graue Quests + Questreste in den Taschen (Anzahl und Namen)
function DG.CleanupCandidates(log)
  local list, names = {}, {}
  for _, id in ipairs(Candidates(log)) do list[#list + 1] = id; names[#names + 1] = Title(id) end
  local ok, rest = pcall(function() return DG.QuestLeftovers and DG.QuestLeftovers() or {} end)
  for _, it in ipairs(ok and rest or {}) do
    list[#list + 1] = it
    names[#names + 1] = "Questrest löschen: " .. (it.name or "?") .. ((it.count or 1) > 1 and (" x" .. it.count) or "")
  end
  return list, names
end

-- unten im Schritt-Guide
DG.GuideHints = DG.GuideHints or {}
table.insert(DG.GuideHints, function(lvl, log)
  local list = Candidates(log)
  if #list == 0 then return {} end
  local names = {}
  for i, id in ipairs(list) do
    if i > 3 then names[#names + 1] = "..."; break end
    names[#names + 1] = Title(id)
  end
  return { C("ff9933", "Aufräumen: ") .. C("9d9d9d", #list .. " graue Quest(s) lohnen nicht mehr: " ..
    table.concat(names, ", ") .. "  (Knopf oben oder /aufraeumen)") }
end)

local function Abandon(id, e)
  if C_QuestLog and C_QuestLog.SetSelectedQuest and C_QuestLog.AbandonQuest then
    C_QuestLog.SetSelectedQuest(id)
    if C_QuestLog.SetAbandonQuest then C_QuestLog.SetAbandonQuest() end
    C_QuestLog.AbandonQuest()
  elseif SelectQuestLogEntry and AbandonQuest then
    SelectQuestLogEntry(e.index)
    if SetAbandonQuest then SetAbandonQuest() end
    AbandonQuest()
  end
end

SLASH_DGCLEANUP1 = "/aufraeumen"
SLASH_DGCLEANUP2 = "/aufräumen"
SlashCmdList.DGCLEANUP = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "jetzt" and InCombatLockdown and InCombatLockdown() then
    print(PREFIX .. "Im Kampf wird nichts abgebrochen oder gelöscht - bitte nach dem Kampf nochmal.")
    return
  end
  local log = DG.WithAllExpanded and DG.WithAllExpanded(ReadLog) or ReadLog()
  if msg == "warum" then  -- Prüfung: jede Quest im Log mit Grund
    local grey = DG.GreyLevel and DG.GreyLevel(UnitLevel("player")) or 0
    print(PREFIX .. "Questlog-Prüfung (grau bis Level " .. grey .. "):")
    local ids = {}
    for id in pairs(log) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return (log[a].level or 0) < (log[b].level or 0) end)
    for _, id in ipairs(ids) do
      local e = log[id]
      local why
      if not (DG.IsGreyLog and DG.IsGreyLog(id, e)) then
        why = ((e.level or 0) > grey) and "nicht grau" or (DG.GreyKeepReason and DG.GreyKeepReason(id) or "bleibt")
      else why = KeepGrey(id, e) or C("ff4040", "wird zum Abbrechen angeboten") end
      if e.complete then why = "fertig · " .. why end
      print("  [" .. (e.level or "?") .. "] " .. Title(id) .. C("9d9d9d", " (" .. id .. ", Ziele: " .. (e.obj or 0) .. ") - ") .. why)
    end
    return
  end
  local list = Candidates(log)
  local rest = DG.QuestLeftovers and DG.QuestLeftovers() or {}
  if msg == "jetzt" and #rest > 0 and DG.DeleteQuestLeftovers then
    local okD, err = pcall(DG.DeleteQuestLeftovers)
    if not okD then print(PREFIX .. "Questreste löschen ging nicht: " .. tostring(err)) end
  end
  if #list == 0 then
    if #rest == 0 then print(PREFIX .. "Nichts aufzuräumen - keine grauen Quests, die nichts mehr bringen.") end
    if msg == "jetzt" and DG.RenderGuide then pcall(DG.RenderGuide) end
    return
  end
  if msg ~= "jetzt" then
    for _, it in ipairs(rest) do print("  Questrest: " .. it.link) end
    print(PREFIX .. "Diese grauen Quests bringen kaum noch EP (Klassenquests, Botengänge und wichtige Vorquests bleiben):")
    for _, id in ipairs(list) do print("  " .. Title(id) .. C("9d9d9d", " [" .. (log[id].level or "?") .. "]")) end
    print(PREFIX .. "Zum Abbrechen: /aufraeumen jetzt")
    return
  end
  -- eine nach der anderen, mit Pause; danach prüfen und notfalls nochmal versuchen
  local function InLog(id)
    if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
      local idx = C_QuestLog.GetLogIndexForQuestID(id)
      return idx and idx > 0
    end
    return ReadLog()[id] ~= nil
  end
  local i, tries, done = 1, 0, 0
  local function Next()
    if i > #list then
      print(PREFIX .. done .. " von " .. #list .. " grauen Quest(s) abgebrochen.")
      if DG.RenderGuide then pcall(DG.RenderGuide) end
      return
    end
    local id = list[i]
    if tries == 0 then print(PREFIX .. "Breche ab: " .. Title(id)) end
    local fresh = ReadLog()[id]
    if fresh then pcall(Abandon, id, fresh) end
    C_Timer.After(1.2, function()
      if InLog(id) and tries < 2 then
        tries = tries + 1
      else
        if not InLog(id) then done = done + 1
        else print(PREFIX .. C("ff6060", "Konnte nicht abbrechen: ") .. Title(id) .. " - bitte von Hand.") end
        i, tries = i + 1, 0
      end
      Next()
    end)
  end
  Next()
end

-- Taint-Protokoll einschalten: blockiert das Spiel doch einmal etwas, steht in Logs\taint.log, welche Stelle es war
local tl = CreateFrame("Frame")
tl:RegisterEvent("PLAYER_LOGIN")
tl:SetScript("OnEvent", function()
  if GetCVar and SetCVar and GetCVar("taintLog") == "0" then pcall(SetCVar, "taintLog", "1") end
end)
