-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - deine echte EP-Rate
-- * misst alle EP (Gegner, Quests, Entdecken ...) und die aktive Spielzeit
-- * Pausen zählen nicht: eine Minute zählt nur, wenn du dich bewegt hast, gekämpft hast oder EP bekommen hast
-- * Auswertung über die letzten 60 aktiven Minuten, gespeichert pro Charakter (übersteht /reload und Ausloggen)
-- DG.XPRate() -> epProStunde, anteilGegner (0..1), minutenBisLevel, aktiveMinuten   (nil, wenn noch zu wenig Daten)
local ADDON, DG = ...

local WINDOW = 60        -- so viele aktive Minuten werden ausgewertet
local MIN_ACTIVE = 5     -- erst ab so vielen aktiven Minuten eine Rate zeigen
local TICK = 10          -- Sekunden je Prüfung

local function Store()
  DungeonGuideCharDB = DungeonGuideCharDB or {}
  local s = DungeonGuideCharDB.xpRate
  if not s then s = { mins = {} }; DungeonGuideCharDB.xpRate = s end
  s.mins = s.mins or {}
  return s
end

-- aktuelle Minute (in aktiver Spielzeit): { xp = alle EP, quest = EP aus Questabgaben, sec = aktive Sekunden }
local function Cur()
  local s = Store()
  local m = s.mins[#s.mins]
  if not m or (m.sec or 0) >= 60 then
    m = { xp = 0, quest = 0, sec = 0 }
    s.mins[#s.mins + 1] = m
    while #s.mins > WINDOW do table.remove(s.mins, 1) end
  end
  return m
end

local lastXP, lastMax, lastLevel
local lastGain, lastQuestXP, lastQuestT = 0, 0, 0
local lastGainAmt, lastGainMin = 0, nil   -- letzte EP-Gutschrift (falls die Questabgabe erst danach gemeldet wird)
local function ReadXP()
  local xp, max, lvl = UnitXP("player") or 0, UnitXPMax("player") or 0, UnitLevel("player") or 0
  if issecretvalue and (issecretvalue(xp) or issecretvalue(max) or issecretvalue(lvl)) then return nil end
  return xp, max, lvl
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_XP_UPDATE")
ev:RegisterEvent("QUEST_TURNED_IN")
ev:SetScript("OnEvent", function(_, event, a1, a2)
  if event == "PLAYER_ENTERING_WORLD" then
    lastXP, lastMax, lastLevel = ReadXP()
  elseif event == "QUEST_TURNED_IN" then
    -- (questID, xpReward, moneyReward): EP der Questabgabe von Gegner-EP trennen, egal in welcher Reihenfolge das Spiel meldet
    local qxp = tonumber(a2) or 0
    if qxp > 0 and lastGainMin and math.abs(lastGainAmt - qxp) <= 2 and GetTime() - lastGain < 3 then
      lastGainMin.quest = (lastGainMin.quest or 0) + math.min(qxp, lastGainAmt)
      lastGainAmt = 0
    else
      lastQuestXP, lastQuestT = qxp, GetTime()
    end
  elseif event == "PLAYER_XP_UPDATE" then
    local xp, max, lvl = ReadXP()
    if not xp then return end
    if not lastXP then lastXP, lastMax, lastLevel = xp, max, lvl return end
    local gain
    if lvl > lastLevel then gain = (lastMax - lastXP) + xp   -- Levelaufstieg dazwischen
    else gain = xp - lastXP end
    lastXP, lastMax, lastLevel = xp, max, lvl
    if gain and gain > 0 and gain < 1000000 then
      local m = Cur()
      m.xp = m.xp + gain
      lastGainAmt, lastGainMin = gain, m
      if lastQuestXP > 0 and GetTime() - lastQuestT < 3 then
        m.quest = m.quest + math.min(gain, lastQuestXP)
        lastQuestXP, lastGainAmt = 0, 0
      end
      lastGain = GetTime()
    end
  end
end)

-- Manche Werte gibt das Spiel als "geheime Zahl" heraus (z. B. die Laufgeschwindigkeit): mit ihnen darf ein
-- Addon nicht rechnen oder vergleichen, sonst gibt es einen Lua-Fehler. Darum alles nur geschützt abfragen.
local function Plain(v) return not (issecretvalue and issecretvalue(v)) end
local function Flag(fn, ...)
  if not fn then return false end
  local ok, v = pcall(fn, ...)
  if not ok or not Plain(v) then return false end
  return v and true or false
end
-- bewegt? über die Position auf der Karte (zwei Prüfungen hintereinander vergleichen)
local lastX, lastY
local function Moving()
  local ok, moved = pcall(function()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not map or not Plain(map) then return false end
    local pos = C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return false end
    local x, y = pos:GetXY()
    if not (x and y and Plain(x) and Plain(y)) then return false end
    local m = lastX and (math.abs(x - lastX) + math.abs(y - lastY) > 0.0005)
    lastX, lastY = x, y
    return m and true or false
  end)
  return ok and moved or false
end

-- aktive Zeit zählen: bewegt, im Kampf oder in den letzten 3 Minuten EP bekommen
local acc = 0
ev:SetScript("OnUpdate", function(_, dt)
  acc = acc + dt
  if acc < TICK then return end
  local step = acc; acc = 0
  if step > TICK * 3 then step = TICK end   -- Ladebildschirm o. Ä.: nicht als Spielzeit zählen
  local recent = GetTime() - lastGain < 180
  if recent or Moving() or Flag(UnitAffectingCombat, "player") or Flag(UnitOnTaxi, "player") then
    local m = Cur()
    m.sec = (m.sec or 0) + step
  end
end)

function DG.XPRate()
  local s = Store()
  local xp, quest, sec = 0, 0, 0
  for _, m in ipairs(s.mins) do
    xp, quest, sec = xp + (m.xp or 0), quest + (m.quest or 0), sec + (m.sec or 0)
  end
  local mins = sec / 60
  if mins < MIN_ACTIVE or xp <= 0 then return nil, nil, nil, mins end
  local perHour = xp / mins * 60
  local cur, max = ReadXP()
  local toLevel = (cur and max > 0 and perHour > 0) and (max - cur) / perHour * 60 or nil
  return perHour, (xp - quest) / xp, toLevel, mins
end

SLASH_DGXPRATE1 = "/eprate"
SlashCmdList.DGXPRATE = function(msg)
  if (msg or ""):lower():find("reset") then
    DungeonGuideCharDB.xpRate = nil
    print("|cff33ff99Alu Guide|r: EP-Rate zurückgesetzt.")
    return
  end
  local r, mob, eta, mins = DG.XPRate()
  if not r then
    print("|cff33ff99Alu Guide|r: Noch zu wenig Daten (" .. math.floor(mins or 0) .. " von " .. MIN_ACTIVE .. " aktiven Minuten).")
  else
    print(string.format("|cff33ff99Alu Guide|r: %d EP/Std (davon Gegner %d %%) über %d aktive Minuten · nächstes Level in ~%d Min.",
      r, mob * 100, mins, eta or 0))
  end
end
