-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Quests automatisch annehmen und abgeben
-- Umschalttaste gedrückt halten = diesmal nichts automatisch.  An/aus: /autoquest an|aus
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "

local function DB()
  DungeonGuideDB = DungeonGuideDB or {}
  return DungeonGuideDB
end

local function On()
  if DB().autoQuest == false then return false end
  if IsShiftKeyDown and IsShiftKeyDown() then return false end
  return true
end

-- Hardcore: Elite/Gruppe/Dungeon nicht automatisch annehmen
local function Blocked(id)
  if not (DG.IsHC and DG.IsHC()) or not id or id == 0 then return nil end
  return DG.QuestDanger and DG.QuestDanger(id)
end

local function Col(hex, s) return "|cff" .. hex .. s .. "|r" end

-- Graue Quest, die nichts mehr bringt? (gleiche Regel wie beim Aufräumen: Klassenquests,
-- Dungeon-Quests im Levelbereich und Vorquests für lohnende Folgequests bleiben erlaubt)
local function UselessGrey(id, level)
  if DB().autoGrey then return false end            -- /autoquest grau an = graue doch annehmen
  if not (id and id > 0 and DG.IsGreyLog) then return false end
  -- nur Quests aus den Addon-Daten: Unbekannte (z. B. saisonbedingte Quests wie Winterhauch) werden angenommen
  level = DG.QuestLevel and DG.QuestLevel(id)
  if not level or level <= 0 then return false end
  return DG.IsGreyLog(id, { level = level })
end
local greyNoted = {}
local function NoteGrey(id, title)
  if greyNoted[id] then return end
  greyNoted[id] = true
  print(PREFIX .. Col("9d9d9d", "Graue Quest nicht angenommen: " .. (title or ("Quest " .. id))) ..
        " - bringt nichts mehr (selbst auf \"Annehmen\" klicken, wenn du sie trotzdem willst)")
end

local function Later(f) C_Timer.After(0.05, function() pcall(f) end) end  -- erst den Recorder mitschreiben lassen

local function Money(c)
  if GetCoinTextureString then return GetCoinTextureString(c) end
  return string.format("%dg %ds %dk", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end

-- Gesprächsfenster: fertige Quests abgeben, dann neue annehmen
local function Gossip()
  if not (C_GossipInfo and C_GossipInfo.GetActiveQuests) then return end
  for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
    if q.isComplete then C_GossipInfo.SelectActiveQuest(q.questID); return end
  end
  for _, q in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
    if UselessGrey(q.questID, q.questLevel) then NoteGrey(q.questID, q.title)
    elseif not Blocked(q.questID) then C_GossipInfo.SelectAvailableQuest(q.questID); return end
  end
end

local skipTitle = {}  -- gesperrte Quests nicht immer wieder öffnen

-- Begrüßungsfenster (NPC mit mehreren Quests, ohne Gespräch)
local function Greeting()
  for i = 1, (GetNumActiveQuests and GetNumActiveQuests() or 0) do
    local _, complete = GetActiveTitle(i)
    if complete then SelectActiveQuest(i); return end
  end
  -- Quest-ID ist hier oft unbekannt; geprüft wird im Questtext (QUEST_DETAIL)
  for i = 1, (GetNumAvailableQuests and GetNumAvailableQuests() or 0) do
    local title = GetAvailableTitle and GetAvailableTitle(i)
    if not (title and skipTitle[title]) then SelectAvailableQuest(i); return end
  end
end

local function Detail()
  local id = GetQuestID and GetQuestID()
  if UselessGrey(id) then
    local title = GetTitleText and GetTitleText()
    if title then skipTitle[title] = true end
    NoteGrey(id, title)
    return
  end
  local tag = Blocked(id)
  if tag then
    if GetTitleText then skipTitle[GetTitleText() or ""] = true end
    print(PREFIX .. Col("ff4040", tag .. "-Quest") .. " - im Hardcore-Modus nicht automatisch angenommen.")
    return
  end
  if QuestGetAutoAccept and QuestGetAutoAccept() then
    if AcknowledgeAutoAcceptQuest then AcknowledgeAutoAcceptQuest() end
  else
    AcceptQuest()
  end
end

local function Progress()
  if IsQuestCompletable and IsQuestCompletable() then CompleteQuest() end
end

-- Abgeben: bei mehreren Belohnungen wählt Rewards.lua (klare Fälle automatisch, sonst nur markieren)
local function Complete(tries)
  tries = tries or 0
  if GetQuestMoneyToGet and GetQuestMoneyToGet() > 0 then return end  -- Quest kostet Gold: selbst entscheiden
  local n = GetNumQuestChoices and GetNumQuestChoices() or 0
  if n <= 1 then
    GetQuestReward(n)
    return
  end
  local res = DG.ChooseReward and DG.ChooseReward()
  if res and res.wait and tries < 10 then  -- Gegenstandsdaten kommen noch vom Server
    C_Timer.After(0.3, function() pcall(Complete, tries + 1) end)
    return
  end
  if res and res.pick then
    print(PREFIX .. "Belohnung: " .. Col("40ff40", res.name or ("Nr. " .. res.pick)) .. " - " .. res.why)
    if res.sell and DG.SellLater then  -- nur für Gold gewählt: beim nächsten Händler verkaufen
      local link = GetQuestItemLink and GetQuestItemLink("choice", res.pick)
      if link then DG.SellLater(link) end
    end
    GetQuestReward(res.pick)
  elseif res and res.mark then
    if DG.MarkReward then DG.MarkReward(res.mark) end
    print(PREFIX .. "Belohnung bitte selbst wählen. Vorschlag: " .. Col("ffd100", res.name or ("Nr. " .. res.mark)) .. " - " .. res.why)
  else
    print(PREFIX .. "Belohnung bitte selbst wählen.")
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do
  ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", function(_, event)
  if not On() then return end
  if event == "GOSSIP_SHOW" then Later(Gossip)
  elseif event == "QUEST_GREETING" then Later(Greeting)
  elseif event == "QUEST_DETAIL" then Later(Detail)
  elseif event == "QUEST_PROGRESS" then Later(Progress)
  elseif event == "QUEST_COMPLETE" then Later(Complete) end
end)

---------------------------------------------------------------------------
-- NPC mit nur EINER Gesprächsoption: gleich öffnen, wenn es eine harmlose Standard-Option ist
-- (Händler "Lasst mich Eure Waren sehen", Bank, Lehrer, Flugmeister). Nur wenn der NPC keine Quests hat.
-- Andere einzelne Optionen (z. B. "Ich bin bereit" - startet evtl. ein Ereignis) werden NICHT angeklickt.
-- Umschalttaste = diesmal nicht.   /autoquest bank an|aus (Name von früher, gilt für alle diese NPCs)
---------------------------------------------------------------------------
local SAFE_TYPES = { banker = true, vendor = true, trainer = true, taxi = true }
-- Symbole der Gesprächsoptionen (Datei-IDs): Bank, Flugmeister, Lehrer, Händler
local SAFE_ICONS = { [132050] = true, [132057] = true, [132058] = true, [132060] = true }
local SAFE_TEXT = {
  "schließfach", "bank", "vault",                                  -- Bank
  "waren", "kaufen", "handeln", "anzubieten", "anbieten", "angebot", "goods", "browse", "buy",  -- Händler
  "ausbild", "trainier", "lehr", "train",                          -- Lehrer
  "fliegen", "flug", "fly", "flight",                              -- Flugmeister
}
local function BankOption()
  if not (C_GossipInfo and C_GossipInfo.GetOptions) then return nil end
  if #(C_GossipInfo.GetAvailableQuests() or {}) > 0 or #(C_GossipInfo.GetActiveQuests() or {}) > 0 then return nil end
  local opts = C_GossipInfo.GetOptions() or {}
  if #opts ~= 1 then return nil end  -- nur eindeutige Fälle
  local o = opts[1]
  if o.type and SAFE_TYPES[o.type] then return o end
  if o.icon and SAFE_ICONS[o.icon] then return o end
  local txt = (o.name or ""):lower()
  for _, w in ipairs(SAFE_TEXT) do if txt:find(w, 1, true) then return o end end
  return nil
end
local bankEv = CreateFrame("Frame")
bankEv:RegisterEvent("GOSSIP_SHOW")
bankEv:SetScript("OnEvent", function()
  if DB().autoBank == false or (IsShiftKeyDown and IsShiftKeyDown()) then return end
  C_Timer.After(0.05, function()
    pcall(function()
      local o = BankOption()
      if o and o.gossipOptionID and C_GossipInfo.SelectOption then C_GossipInfo.SelectOption(o.gossipOptionID) end
    end)
  end)
end)

SLASH_DGAUTOQUEST1 = "/autoquest"
SlashCmdList.DGAUTOQUEST = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "an" then DB().autoQuest = true
  elseif msg == "aus" then DB().autoQuest = false
  elseif msg == "grau an" then DB().autoGrey = true
  elseif msg == "grau aus" then DB().autoGrey = nil
  elseif msg == "bank an" then DB().autoBank = nil
  elseif msg == "bank aus" then DB().autoBank = false end
  print(PREFIX .. "Quests automatisch annehmen/abgeben: " .. (DB().autoQuest ~= false and "AN" or "aus") ..
    " · graue Quests, die nichts bringen: " .. (DB().autoGrey and "auch annehmen" or "nicht annehmen") ..
    " · Händler/Bank/Lehrer/Flugmeister direkt öffnen: " .. (DB().autoBank == false and "aus" or "an") ..
    "  (/autoquest an|aus, /autoquest grau an|aus, /autoquest bank an|aus - Umschalttaste halten = diesmal nicht)")
end
