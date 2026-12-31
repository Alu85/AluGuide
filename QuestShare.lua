-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Quests automatisch mit der Gruppe teilen
-- Geteilt wird nur in einem Dungeon: beim Betreten (und wenn drinnen jemand dazukommt)
-- gehen genau die Quests für diesen Dungeon raus. Außerhalb wird nichts automatisch geteilt.
-- /teilen an | aus | jetzt  (jetzt: im Dungeon dessen Quests, draußen deine normalen Quests)
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "

local function DB()
  DungeonGuideDB = DungeonGuideDB or {}
  return DungeonGuideDB
end
local function On() return DB().autoShare ~= false end  -- Standard: an

-- Darf die Quest geteilt werden?
-- Normale Quests ja. Dungeon-/Elite-/Raid-Quests nur, wenn sie zum Dungeon gehören,
-- in dem du gerade bist (target).
local skipped = 0
local function Allowed(id, target, onlyDungeon)
  if not id then return not onlyDungeon end
  local dungeons = DG.QuestDungeons and DG.QuestDungeons(id)
  if dungeons then
    if target and dungeons[target] then return true end
    skipped = skipped + 1
    return false
  end
  if onlyDungeon then return false end  -- beim Betreten: nur die Quests dieses Dungeons
  if DG.QuestDanger and DG.QuestDanger(id) then
    skipped = skipped + 1
    return false
  end
  return true
end

-- teilbare Quests im Log (Quest-IDs bzw. Log-Nummern)
local function Shareable(target, onlyDungeon)
  local list = {}
  if C_QuestLog and C_QuestLog.GetInfo and C_QuestLog.IsPushableQuest then
    for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader and info.questID and C_QuestLog.IsPushableQuest(info.questID)
         and Allowed(info.questID, target, onlyDungeon) then
        list[#list + 1] = { id = info.questID }
      end
    end
  elseif GetNumQuestLogEntries and SelectQuestLogEntry and GetQuestLogPushable then
    for i = 1, GetNumQuestLogEntries() do
      local r = { GetQuestLogTitle(i) }
      if not r[4] or type(r[4]) == "number" and not r[5] then
        SelectQuestLogEntry(i)
        if GetQuestLogPushable() and Allowed(r[8], target, onlyDungeon) then list[#list + 1] = { index = i } end
      end
    end
  end
  return list
end

local function Push(q)
  if q.id and C_QuestLog.SetSelectedQuest then
    C_QuestLog.SetSelectedQuest(q.id)
  elseif q.index and SelectQuestLogEntry then
    SelectQuestLogEntry(q.index)
  end
  QuestLogPushQuest()
end

local busy = false
local function ShareAll(quiet, onlyDungeon)
  if busy or not QuestLogPushQuest then return end
  if not (IsInGroup and IsInGroup()) then
    if not quiet then print(PREFIX .. "Du bist in keiner Gruppe.") end
    return
  end
  -- Dungeon-Quests nur, wenn du gerade in dem Dungeon bist
  local target, targetName
  if DG.TargetDungeon then
    local ok, k, n = pcall(DG.TargetDungeon, true)
    if ok then target, targetName = k, n end
  end
  if onlyDungeon and not target then return end
  skipped = 0
  local function Scan() return Shareable(target, onlyDungeon) end
  local list = DG.WithAllExpanded and DG.WithAllExpanded(Scan) or Scan()
  local note = (targetName and (" (Dungeon: " .. targetName .. ")") or "") ..
    (skipped > 0 and (", " .. skipped .. " andere Elite-/Dungeon-Quest(s) nicht geteilt") or "")
  if #list == 0 then
    if not quiet or onlyDungeon then print(PREFIX .. "Keine teilbaren Quests im Log" .. note .. ".") end
    return
  end
  busy = true
  local old = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
  local i = 1
  -- eine Quest pro halbe Sekunde (sonst verschluckt der Server welche)
  local function Next()
    if i > #list or not IsInGroup() then
      busy = false
      if old and C_QuestLog.SetSelectedQuest then pcall(C_QuestLog.SetSelectedQuest, old) end
      print(PREFIX .. (i - 1) .. " Quest(s) mit der Gruppe geteilt" .. note .. ".")
      return
    end
    pcall(Push, list[i])
    i = i + 1
    C_Timer.After(0.5, Next)
  end
  Next()
end

local lastCount, lastInstance = 0, nil
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(_, event)
  local n = (GetNumGroupMembers and GetNumGroupMembers()) or 0
  if event == "PLAYER_LOGIN" then lastCount = n; return end
  if event == "PLAYER_ENTERING_WORLD" then
    -- Dungeon betreten: dessen Quests teilen (einmal pro Betreten)
    local inside = IsInInstance and IsInInstance()
    local name = inside and GetInstanceInfo and GetInstanceInfo() or nil
    if inside and name ~= lastInstance and n >= 2 and On() then
      C_Timer.After(3, function() pcall(ShareAll, true, true) end)
    end
    lastInstance = name
    return
  end
  -- jemand ist dazugekommen: nur im Dungeon teilen (dessen Quests)
  if n > lastCount and n >= 2 and On() and IsInInstance and IsInInstance() then
    C_Timer.After(2, function() pcall(ShareAll, true, true) end)  -- kurz warten, bis der Neue geladen ist
  end
  lastCount = n
end)

SLASH_DGSHARE1 = "/teilen"
SlashCmdList.DGSHARE = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "jetzt" then ShareAll(false, IsInInstance and IsInInstance() or false) return end
  if msg == "an" then DB().autoShare = true
  elseif msg == "aus" then DB().autoShare = false end
  print(PREFIX .. "Dungeon-Quests automatisch teilen, wenn ihr den Dungeon betretet: " .. (On() and "AN" or "aus") ..
    "  (/teilen an, /teilen aus, /teilen jetzt)")
end
