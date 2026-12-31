-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Hinweise im Schritt-Guide: Klassenquests und lohnende Dungeons
-- /klasse      = Klassenquests (annehmen, erledigen, abgeben)   /klasse weg = Wegpunkt zur ersten
-- /dq          = Quests für den passenden Dungeon einsammeln    /dq weg     = Wegpunkt zur ersten
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end
local function HasBit(mask, n) return math.floor(mask / (2 ^ (n - 1))) % 2 == 1 end
local function Turned(id) return DG.IsQuestTurnedIn and DG.IsQuestTurnedIn(id) end

local function QTitle(q)
  local t = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(q.id)
  return (t and t ~= "") and t or q.n
end

local function Place(z, c)
  local zn = z and DG.ZoneNames and DG.ZoneNames[z]
  local s = zn and (" in " .. zn) or ""
  if c and (c[1] or 0) < 0 then return " (im Dungeon)" end  -- Questdatenbank: -1/-1 = in der Instanz
  if c then s = s .. " (" .. c[1] .. ", " .. c[2] .. ")" end
  return s
end

local function ItemCount(id)
  if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) end
  return GetItemCount and GetItemCount(id) or 0
end

-- Ort aus deiner Aufzeichnung (Recorder, stimmt sicher), sonst aus den Daten:
-- Text, Wegpunkt-Ziel und NPC-Name
local function Spot(kind, q, z, c, npc)
  if DG.RecSpot then
    local r = DG.RecSpot(kind, { q.id })
    if r and r.x then
      local area = DG.Travel and DG.Travel.AreaOfMap and DG.Travel.AreaOfMap(r.m)
      return Place(area, { r.x, r.y }) .. C("9d9d9d", " (aufgezeichnet)"), { m = r.m, c = { r.x, r.y }, npc = r.npc or npc },
        r.npc or npc
    end
  end
  local wc = (c and (c[1] or 0) >= 0) and c or nil  -- kein Wegpunkt auf "-1, -1" (im Dungeon)
  return Place(z, c), { z = z, c = wc, npc = npc }, npc
end

-- Was ist bei dieser Quest gerade zu tun? Text und Ziel für den Wegpunkt
local function Task(q, log)
  local e = log[q.id]
  if e then
    if e.complete then
      local where, target, who = Spot("turnin", q, q.ez, q.ec, q.en)
      return "Abgeben: " .. QTitle(q) .. (who and (" bei " .. who) or "") .. where, target
    end
    local obj = (e.open and e.open[1]) or q.obj
    local where, target = Spot("complete", q, q.oz, q.oc, QTitle(q))
    return "Erledigen: " .. QTitle(q) .. (obj and (" - " .. obj) or "") .. where, target
  end
  local where, target, who = Spot("accept", q, q.z, q.c, q.npc)
  return "Annehmen: " .. QTitle(q) .. " [" .. (q.l or "?") .. "]" .. (who and (" bei " .. who) or "") .. where, target
end

-- Darf dein Charakter die Quest annehmen? (Fraktion, Volk, Klasse, Vorquests, Gegenstand)
local function MyFac() return (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "H" or "A" end
local function CanTake(q)
  local _, _, rid = UnitRace("player")
  local _, _, cid = UnitClass("player")
  if q.f and q.f ~= MyFac() then return false end
  if q.ra and rid and not HasBit(q.ra, rid) then return false end
  if q.cl and cid and not HasBit(q.cl, cid) then return false end
  if q.p1 then
    local any = false
    for _, p in ipairs(q.p1) do if Turned(p) then any = true; break end end
    if not any then return false end
  end
  if q.pa then
    for _, p in ipairs(q.pa) do if not Turned(p) then return false end end
  end
  if q.it and ItemCount(q.it) == 0 then return false end
  if q.npc and q.npc:find("%(item%)$") then return false end  -- startet durch einen gefundenen Gegenstand
  return true
end

---------------------------------------------------------------------------
-- Klassenquests
---------------------------------------------------------------------------
-- im Log, jetzt annehmbar, nächste kommende
local function ClassQuests(lvl, log)
  local _, _, cid = UnitClass("player")
  local list = (DG.ClassQuests or {})[cid] or {}
  -- Skyborne: eigene Ketten statt der alten (bis zum höchsten Level, für das es eigene gibt)
  local rname, rfile = UnitRace("player")
  local isSky = ((rfile or "") .. (rname or "")):lower():find("sky") ~= nil
  local skyUpTo = 0
  for _, q in ipairs(list) do if q.sky then skyUpTo = math.max(skyUpTo, q.r or 0) end end
  local active, now, nextQ = {}, {}, nil
  for _, q in ipairs(list) do
    local mine = true
    if isSky then
      if not q.sky and (q.r or 0) <= skyUpTo then mine = false end
    elseif q.sky then
      mine = false
    end
    if mine then
      if log[q.id] then
        active[#active + 1] = q
      elseif not Turned(q.id) and CanTake(q) then
        if (q.r or 1) <= lvl then now[#now + 1] = q
        elseif not nextQ or q.r < nextQ.r then nextQ = q end
      end
    end
  end
  table.sort(now, function(a, b)
    if (a.sky and true or false) ~= (b.sky and true or false) then return a.sky and true or false end
    local ra, rb = (a.l or 0) >= lvl - 5, (b.l or 0) >= lvl - 5
    if ra ~= rb then return ra end
    if (a.l or 0) ~= (b.l or 0) then return (a.l or 0) < (b.l or 0) end
    return a.id < b.id
  end)
  return active, now, nextQ
end

local function ClassLines(lvl, log)
  local active, now, nextQ = ClassQuests(lvl, log)
  local t, shown = {}, 0
  for _, q in ipairs(active) do
    if shown >= 2 then break end
    t[#t + 1] = C("ff80ff", "Klasse ") .. (Task(q, log))
    shown = shown + 1
  end
  for _, q in ipairs(now) do
    if shown >= 2 then break end
    t[#t + 1] = C("ff80ff", "Klasse ") .. (Task(q, log))
    shown = shown + 1
  end
  local rest = #active + #now - shown
  if rest > 0 then t[#t + 1] = C("9d9d9d", "  (+" .. rest .. " weitere: /klasse)") end
  if shown == 0 and nextQ then
    t[#t + 1] = C("9d9d9d", "Nächste Klassenquest ab Level " .. nextQ.r .. ": " .. QTitle(nextQ))
  end
  return t
end

---------------------------------------------------------------------------
-- Dungeon-Hinweis: Quests im Log + Quests, die du noch abholen kannst
---------------------------------------------------------------------------
-- all = true: alle passenden Dungeons mit Quests (für das Fenster), empfohlene mit rec = true zuerst
local function Dungeons(lvl, log, all)
  local fac = UnitFactionGroup and UnitFactionGroup("player")
  local best = {}  -- pro Quest-Liste nur ein Flügel (z. B. Scharlachrotes Kloster)
  for _, d in ipairs(DG.Dungeons or {}) do
    local qs = DG.DungeonQuests and DG.DungeonQuests[d.key]
    if qs and not d.raid and (not d.faction or d.faction == fac) and lvl >= (d.min or 0) and lvl <= (d.max or 99) then
      local inLog, pick, justDone = {}, {}, false
      local seen = {}  -- gleiche Quest in mehreren Varianten (z. B. "Der Funkelmat 5200!") nur einmal
      for _, q in ipairs(qs) do
        if log[q.id] then
          -- fertige Quests brauchen den Dungeon nicht mehr (nur noch abgeben);
          -- "du warst gerade drin" aber nur bei Quests mit Zielen - nicht bei reinen Hinbring-Quests
          local e = log[q.id]
          if e.complete then
            if e.obj == nil or e.obj > 0 then justDone = true end
          else inLog[#inLog + 1] = q end
        elseif not Turned(q.id) and (q.r or 1) <= lvl and CanTake(q) and not seen[q.n or q.id] then
          seen[q.n or q.id] = true
          pick[#pick + 1] = q
        end
      end
      local inOpt = d.opt and lvl >= d.opt[1] - 1 and lvl <= d.opt[2] + 1
      -- fertige Quests für den Dungeon im Log = du warst gerade drin: nicht nochmal vorschlagen
      local rec = not justDone and (#inLog >= 2 or (inOpt and #inLog + #pick >= 2))
      if rec or (all and #inLog + #pick > 0) then
        local sig = qs[1].id .. ":" .. #qs
        local mid = d.opt and (d.opt[1] + d.opt[2]) / 2 or ((d.min + d.max) / 2)
        local score = math.abs(mid - lvl)
        if not best[sig] or score < best[sig].score then
          best[sig] = { d = d, inLog = inLog, pick = pick, score = score, rec = rec }
        end
      end
    end
  end
  local list = {}
  for _, e in pairs(best) do list[#list + 1] = e end
  table.sort(list, function(a, b)
    if (a.rec and true or false) ~= (b.rec and true or false) then return a.rec and true or false end
    if a.rec then
      local na, nb = #a.inLog * 2 + #a.pick, #b.inLog * 2 + #b.pick
      if na ~= nb then return na > nb end
    elseif a.score ~= b.score then return a.score < b.score end
    return a.d.key < b.d.key
  end)
  return list
end

-- Quest-EP für die Dungeon-Quests (im Log + noch abholbar); "~" wenn geschätzt
local function Num(n)
  local s = tostring(math.floor(n))
  return (s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
end
local function QXP(q, lvl)
  if DG.QuestXP then return DG.QuestXP(q, lvl) end
  return q.x or math.floor((q.l or 1) * 75)
end
local function DungeonXP(e, lvl)
  local sum, est = 0, false
  for _, list in ipairs({ e.inLog, e.pick }) do
    for _, q in ipairs(list) do
      sum = sum + QXP(q, lvl)
      if not q.x then est = true end
    end
  end
  return (est and "~" or "") .. Num(sum) .. " EP"
end

-- Dungeon-Name in Farbe: grün = leicht, gelb = passt, rot = schwer (wie "Optimal für Level")
local function DName(d, lvl)
  if DG.DungeonColor and d.opt then return DG.DungeonColor(d, lvl, d.name) end
  return d.name
end

local announced = {}
local function DungeonLines(lvl, log)
  local t = {}
  local e = Dungeons(lvl, log)[1]  -- nur den besten zeigen
  if not e then return t end
  local d = e.d
  if DG.NearShownKey ~= d.key then
  t[#t + 1] = C("40c0ff", "Dungeon: ") .. DName(d, lvl) ..
    C("9d9d9d", " · " .. #e.inLog .. " im Log" .. (#e.pick > 0 and (", " .. #e.pick .. " abholen") or "") ..
      " · " .. DungeonXP(e, lvl) .. " · Level " .. d.min .. "-" .. d.max)
  end
  for i = 1, math.min(2, #e.pick) do
    local q = e.pick[i]
    t[#t + 1] = C("40c0ff", "  Abholen: ") .. QTitle(q) .. C("9d9d9d", (q.npc and (" · " .. q.npc) or "") .. Place(q.z, q.c))
  end
  if #e.pick > 2 then t[#t + 1] = C("9d9d9d", "  (+" .. (#e.pick - 2) .. " weitere: /dq)") end
  if not announced[d.key] then
    announced[d.key] = true
    print(PREFIX .. "Dungeon lohnt sich: " .. DName(d, lvl) .. " - " .. #e.inLog .. " Quest(s) im Log" ..
      (#e.pick > 0 and (", " .. #e.pick .. " kannst du vorher noch abholen (/dq)") or "") ..
      ". Eingang: " .. (d.entrance or d.zone or "?") .. ".")
  end
  return t
end

-- Dungeon "erledigt"? Mindestens eine seiner Quests abgegeben und keine mehr offen
-- (im Log oder jetzt annehmbar). Für die Meldung "Optimal für Level ...".
function DG.DungeonDone(key, lvl)
  local qs = DG.DungeonQuests and DG.DungeonQuests[key]
  if not qs then return false end
  local turned, open = 0, 0
  local inLog = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
  for _, q in ipairs(qs) do
    if Turned(q.id) then turned = turned + 1
    elseif (inLog and (C_QuestLog.GetLogIndexForQuestID(q.id) or 0) > 0) or ((q.r or 1) <= lvl and CanTake(q)) then
      open = open + 1
    end
  end
  return turned > 0 and open == 0
end

-- Ist das eine Klassenquest? (für die Regel "graue Quests weglassen")
local classSet
function DG.IsClassQuest(id)
  if not classSet then
    classSet = {}
    for _, list in pairs(DG.ClassQuests or {}) do for _, q in ipairs(list) do classSet[q.id] = true end end
  end
  return classSet[id] or false
end

-- Gebiete, in denen der Eingang eines Dungeons liegt
local SPECIAL = { ["Schwarzfels"] = { 46, 51 }, ["Hyjal"] = { 616 } }
local function DungeonAreas(d)
  local set = {}
  for part in (d.zone or ""):gmatch("[^/]+") do
    part = part:gsub("%s*%(.-%)", ""):gsub("^%s+", ""):gsub("%s+$", "")
    for _, a in ipairs(SPECIAL[part] or {}) do set[a] = true end
    for a, zn in pairs(DG.ZoneNames or {}) do
      if zn == part then set[a] = true end
    end
  end
  return set
end

-- Lohnender Dungeon hier oder ganz in der Nähe? (vor einem Gebietswechsel oben anzeigen)
local nearAnnounced = {}
function DG.NearDungeon(lvl, log)
  local curMap = DG.CurrentZoneMap and DG.CurrentZoneMap()
  local cur = curMap and DG.Travel and DG.Travel.AreaOfMap(curMap)
  if not cur then return nil end
  local found, where
  local list = Dungeons(lvl, log)
  for _, e in ipairs(list) do
    if DungeonAreas(e.d)[cur] then found, where = e, "hier in " .. (DG.ZoneNames[cur] or "diesem Gebiet"); break end
  end
  if not found and DG.Travel.Route then
    for _, e in ipairs(list) do
      for a in pairs(DungeonAreas(e.d)) do
        local m = DG.ZoneMaps and DG.ZoneMaps[a]
        local ok, r = pcall(DG.Travel.Route, curMap, m)
        if ok and r and r.total and r.total <= 300 then
          found = e
          where = "ganz in der Nähe (" .. (DG.ZoneNames[a] or "?") .. ", ~" .. math.max(1, math.floor(r.total / 60 + 0.5)) .. " Min.)"
          break
        end
      end
      if found then break end
    end
  end
  if not found then return nil end
  local d = found.d
  DG.NearShownKey = d.key  -- steht oben, unten in den Extras nicht noch einmal
  if not nearAnnounced[d.key] then
    nearAnnounced[d.key] = true
    announced[d.key] = true  -- die allgemeine Dungeon-Meldung nicht noch einmal
    print(PREFIX .. DName(d, lvl) .. " ist " .. where .. " - mit " .. #found.inLog .. " Quest(s) im Log lohnt er sich vor dem Gebietswechsel. Eingang: " ..
      (d.entrance or d.zone or "?") .. (#found.pick > 0 and (". Vorher noch abholen: /dq") or "."))
  end
  return C("40c0ff", "Erst Dungeon: ") .. DName(d, lvl) .. " ist " .. where .. C("9d9d9d", " · " .. #found.inLog .. " im Log" ..
    (#found.pick > 0 and (", " .. #found.pick .. " abholen") or "") .. " · " .. DungeonXP(found, lvl) .. "  /dq")
end

-- für den Schritt-Guide: zusätzliche Zeilen unten
DG.GuideHints = DG.GuideHints or {}
table.insert(DG.GuideHints, function(lvl, log)
  local t = {}
  local ok, a = pcall(ClassLines, lvl, log)
  if ok then for _, l in ipairs(a) do t[#t + 1] = l end end
  local ok2, b = pcall(DungeonLines, lvl, log)
  if ok2 then for _, l in ipairs(b) do t[#t + 1] = l end end
  return t
end)

---------------------------------------------------------------------------
-- Chat-Befehle
---------------------------------------------------------------------------
local function LogSet()
  local t = {}
  if C_QuestLog and C_QuestLog.GetInfo and not GetQuestLogTitle then
    for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
      local info = C_QuestLog.GetInfo(i)
      if info and not info.isHeader and info.questID then
        local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(info.questID)
        t[info.questID] = { complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID) or false, open = {},
                            obj = objs and #objs or nil }
      end
    end
  elseif GetQuestLogTitle then
    for i = 1, (GetNumQuestLogEntries() or 0) do
      local r = { GetQuestLogTitle(i) }
      if r[8] then t[r[8]] = { complete = (r[6] == 1 or r[6] == true), open = {},
                               obj = GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(i) or nil } end
    end
  end
  return t
end

local function GetLog() return DG.WithAllExpanded and DG.WithAllExpanded(LogSet) or LogSet() end

-- Ziel auf einer Weltkarte? (Ziele im Inneren eines Dungeons haben keine)
local function OnMap(target)
  return target and target.c and (target.m or (target.z and DG.ZoneMaps and DG.ZoneMaps[target.z])) and true or false
end

local function Way(target)
  if not target or not target.c then
    print(PREFIX .. "Für diese Quest kenne ich keinen genauen Ort.")
    return
  end
  if not OnMap(target) then
    print(PREFIX .. "Das Ziel liegt im Dungeon - dafür gibt es keinen Kartenpunkt.")
    return
  end
  if DG.Waypoint then DG.Waypoint(target) end
end

SLASH_DGKLASSE1 = "/klasse"
SlashCmdList.DGKLASSE = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local lvl, log = UnitLevel("player"), GetLog()
  local active, now, nextQ = ClassQuests(lvl, log)
  local all = {}
  for _, q in ipairs(active) do all[#all + 1] = q end
  for _, q in ipairs(now) do all[#all + 1] = q end
  if msg == "weg" then
    if #all == 0 then print(PREFIX .. "Gerade keine Klassenquest offen.") return end
    local text, target = Task(all[1], log)
    print(PREFIX .. text)
    Way(target)
    return
  end
  if #all == 0 then
    print(PREFIX .. "Gerade keine Klassenquest offen." ..
      (nextQ and (" Nächste ab Level " .. nextQ.r .. ": " .. QTitle(nextQ) .. (nextQ.npc and (" bei " .. nextQ.npc) or "") .. Place(nextQ.z, nextQ.c)) or ""))
    return
  end
  print(PREFIX .. "Klassenquests (Wegpunkt zur ersten: /klasse weg):")
  for i, q in ipairs(all) do
    if i > 12 then print("  ...") break end
    print("  " .. (Task(q, log)))
  end
end

---------------------------------------------------------------------------
-- Fenster für /dq: Dungeon-Quests übersichtlich (im Log / abholen), Wegpunkt per Klick
---------------------------------------------------------------------------
local dqWin, dqRows, dqIndex = nil, {}, 1
local ROW = 18

local function PlaceShort(q)
  if q.c and (q.c[1] or 0) < 0 then return "im Dungeon" end
  local zn = q.z and DG.ZoneNames and DG.ZoneNames[q.z]
  return zn or "?"
end

local DQRefresh

local function DQRow(i)
  -- Zeile als einfacher Rahmen (kein Knopf), damit sie dem "Ziel"-Knopf keine Klicks wegnimmt
  local r = CreateFrame("Frame", nil, dqWin)
  r:SetSize(420, ROW)
  r:EnableMouse(true)
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints(); r.hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight"); r.hl:SetBlendMode("ADD")
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("LEFT", 4, 0); r.name:SetWidth(200); r.name:SetJustifyH("LEFT")
  r.place = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.place:SetPoint("LEFT", r.name, "RIGHT", 4, 0); r.place:SetWidth(100); r.place:SetJustifyH("LEFT")
  r.xp = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.xp:SetPoint("LEFT", r.place, "RIGHT", 2, 0); r.xp:SetWidth(62); r.xp:SetJustifyH("RIGHT")
  r.go = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
  r.go:SetSize(44, 16); r.go:SetPoint("RIGHT", -2, 0); r.go:SetText("Ziel")
  r.go:SetFrameLevel((r:GetFrameLevel() or 1) + 5)
  r.go:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  -- Wegpunkt: Knopf (Klick oder Loslassen) und ganze Zeile - doppelt abgesichert, aber nur einmal ausführen
  local last = 0
  -- schon beim Drücken auslösen: das Loslassen kommt in diesem Spiel hier nicht zuverlässig an
  local function Go()
    if GetTime() - last < 0.3 then return end
    last = GetTime()
    if r.target then
      Way(r.target)
      DG.DQWayQuest = r.qid  -- ist diese Quest angenommen/abgegeben, übernimmt wieder der Schritt-Guide
    else print(PREFIX .. "Für diese Quest kenne ich keinen genauen Ort.") end
  end
  r.go:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Go() end end)
  r:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Go() end end)
  r:SetScript("OnEnter", function(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.title or "")
    GameTooltip:AddLine(self.tip, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  dqRows[i] = r
  return r
end

local function DQBuild()
  dqWin = CreateFrame("Frame", "DungeonGuideDQ", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  dqWin:SetSize(440, 200); dqWin:SetPoint("CENTER", 0, 80); dqWin:SetFrameStrata("LOW")  -- unter Taschen, Händler und Karte (die sollen immer drüber liegen)
  dqWin:SetMovable(true); dqWin:EnableMouse(true); dqWin:RegisterForDrag("LeftButton")
  dqWin:SetScript("OnDragStart", function(self) if not (DungeonGuideDB and DungeonGuideDB.dqLocked) then self:StartMoving() end end)
  dqWin:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    -- Position merken (bleibt nach /reload)
    local s = self:GetScale()
    DungeonGuideDB.dqPos = { self:GetLeft() * s, self:GetTop() * s }
  end)
  if dqWin.SetBackdrop then
    dqWin:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                        tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    dqWin:SetBackdropColor(0, 0, 0, 0.88); dqWin:SetBackdropBorderColor(1, 0.82, 0, 0.8)
  end
  dqWin.title = dqWin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  dqWin.title:SetPoint("TOPLEFT", 34, -9); dqWin.title:SetPoint("RIGHT", -82, 0); dqWin.title:SetJustifyH("LEFT")
  if dqWin.title.SetWordWrap then dqWin.title:SetWordWrap(false) end
  dqWin.sub = dqWin:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  dqWin.sub:SetPoint("TOPLEFT", 34, -25); dqWin.sub:SetPoint("RIGHT", -10, 0); dqWin.sub:SetJustifyH("LEFT")
  local prev = CreateFrame("Button", nil, dqWin, "UIPanelButtonTemplate")
  prev:SetSize(20, 18); prev:SetPoint("TOPLEFT", 8, -8); prev:SetText("<")
  prev:SetScript("OnClick", function() dqIndex = dqIndex - 1; DQRefresh() end)
  local nxt = CreateFrame("Button", nil, dqWin, "UIPanelButtonTemplate")
  nxt:SetSize(20, 18); nxt:SetPoint("TOPRIGHT", -54, -8); nxt:SetText(">")
  nxt:SetScript("OnClick", function() dqIndex = dqIndex + 1; DQRefresh() end)
  dqWin.prev, dqWin.nxt = prev, nxt
  local close = CreateFrame("Button", nil, dqWin, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 2, 2)
  dqWin.heads = {}
  for k = 1, 2 do
    local h = dqWin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h:SetJustifyH("LEFT"); dqWin.heads[k] = h
  end
  dqWin.empty = dqWin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  dqWin:RegisterEvent("QUEST_LOG_UPDATE")
  -- Questlog geändert: einmal (gebündelt) neu aufbauen. Eigene Auf-/Zuklapp-Ereignisse ignorieren,
  -- sonst entsteht eine Endlosschleife (Aufbau klappt das Log kurz auf -> Ereignis -> Aufbau ...)
  local pending = false
  dqWin:SetScript("OnEvent", function()
    if not dqWin:IsShown() or pending then return end
    if DG.suppressUntil and GetTime() < DG.suppressUntil then return end
    pending = true
    C_Timer.After(0.5, function() pending = false; if dqWin:IsShown() then DQRefresh() end end)
  end)
  tinsert(UISpecialFrames, "DungeonGuideDQ")
  -- Ecke unten rechts: Fenster samt Schrift größer/kleiner ziehen
  DungeonGuideDB = DungeonGuideDB or {}
  dqWin:SetScale(DungeonGuideDB.dqScale or 1)
  local pos = DungeonGuideDB.dqPos
  if pos then
    dqWin:ClearAllPoints()
    dqWin:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos[1] / dqWin:GetScale(), pos[2] / dqWin:GetScale())
  end
  -- Schlüssel oben rechts: Fenster fixieren (nicht verschieben, Größe nicht ändern)
  local lock = CreateFrame("Button", nil, dqWin)
  lock:SetSize(18, 18); lock:SetPoint("TOPRIGHT", -30, -8)
  lock.tex = lock:CreateTexture(nil, "ARTWORK"); lock.tex:SetAllPoints()
  lock.tex:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
  lock:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  lock.on = lock:CreateTexture(nil, "OVERLAY")
  lock.on:SetTexture("Interface\\Buttons\\CheckButtonHilight"); lock.on:SetBlendMode("ADD")
  lock.on:SetPoint("TOPLEFT", -3, 3); lock.on:SetPoint("BOTTOMRIGHT", 3, -3)
  local grip = CreateFrame("Button", nil, dqWin)
  local function ApplyLock()
    if DungeonGuideDB.dqLocked then lock.on:Show(); grip:Hide() else lock.on:Hide(); grip:Show() end
  end
  lock:SetScript("OnClick", function()
    DungeonGuideDB.dqLocked = not DungeonGuideDB.dqLocked
    ApplyLock()
  end)
  lock:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(DungeonGuideDB.dqLocked and "Fenster ist fixiert - klicken zum Lösen" or "Fenster fixieren")
    GameTooltip:Show()
  end)
  lock:SetScript("OnLeave", function() GameTooltip:Hide() end)
  grip:SetSize(14, 14); grip:SetPoint("BOTTOMRIGHT", -3, 3)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function()
    local x = GetCursorPosition()
    local left, top = dqWin:GetLeft(), dqWin:GetTop()
    local s0 = dqWin:GetScale()
    dqWin:ClearAllPoints(); dqWin:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * s0, top * s0)
    grip.drag = { x = x, s = s0, w = dqWin:GetWidth() }
    grip:SetScript("OnUpdate", function()
      local cx = GetCursorPosition()
      local eff = UIParent:GetEffectiveScale()
      local ns = grip.drag.s * (1 + (cx - grip.drag.x) / eff / (grip.drag.w * grip.drag.s))
      ns = math.max(0.7, math.min(1.8, ns))
      dqWin:SetScale(ns)
      dqWin:ClearAllPoints(); dqWin:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * s0 / ns, top * s0 / ns)
    end)
  end)
  grip:SetScript("OnMouseUp", function()
    grip:SetScript("OnUpdate", nil)
    DungeonGuideDB.dqScale = dqWin:GetScale()
    DungeonGuideDB.dqPos = { dqWin:GetLeft() * dqWin:GetScale(), dqWin:GetTop() * dqWin:GetScale() }
  end)
  ApplyLock()
  dqWin:Hide()
end

DQRefresh = function()
  if not dqWin then return end
  local lvl, log = UnitLevel("player"), GetLog()
  local list = Dungeons(lvl, log, true)
  for _, r in ipairs(dqRows) do r:Hide() end
  for _, h in ipairs(dqWin.heads) do h:Hide() end
  dqWin.empty:Hide()
  if #list == 0 then
    dqWin.title:SetText("Dungeon-Quests"); dqWin.sub:SetText("")
    dqWin.empty:ClearAllPoints(); dqWin.empty:SetPoint("TOPLEFT", 14, -46)
    dqWin.empty:SetText("Für dein Level gibt es gerade keinen Dungeon mit offenen Quests."); dqWin.empty:Show()
    dqWin.prev:Hide(); dqWin.nxt:Hide()
    dqWin:SetHeight(80)
    return
  end
  if dqIndex < 1 then dqIndex = #list elseif dqIndex > #list then dqIndex = 1 end
  if #list > 1 then dqWin.prev:Show(); dqWin.nxt:Show() else dqWin.prev:Hide(); dqWin.nxt:Hide() end
  local e = list[dqIndex]
  local d = e.d
  dqWin.title:SetText(DName(d, lvl) .. C("9d9d9d", "  (" .. d.min .. "-" .. d.max .. ") · " .. DungeonXP(e, lvl) ..
                      (#list > 1 and ("  · " .. dqIndex .. "/" .. #list) or "")))
  dqWin.sub:SetText((e.rec and C("40ff40", "empfohlen") .. C("9d9d9d", " · ") or "") .. "Eingang: " .. (d.entrance or d.zone or "?"))
  local y, n = -44, 0
  local function Section(k, label, qs, pick)
    if #qs == 0 then return end
    local h = dqWin.heads[k]
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 12, y); h:SetText(label); h:Show()
    y = y - 16
    -- nach Ort sortiert, damit du pro Stadt alles auf einmal abholst
    table.sort(qs, function(a, b)
      local pa, pb = PlaceShort(a), PlaceShort(b)
      if pa ~= pb then return pa < pb end
      return (a.l or 0) < (b.l or 0)
    end)
    for _, q in ipairs(qs) do
      n = n + 1
      local r = dqRows[n] or DQRow(n)
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 10, y)
      local text, target = Task(q, log)
      r.title, r.tip = QTitle(q), text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      r.name:SetText((pick and C("ffd100", "- ") or "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t ") .. QTitle(q) .. (q.l and C("9d9d9d", " [" .. q.l .. "]") or ""))
      r.place:SetText(C("bbbbbb", PlaceShort(q)))
      r.xp:SetText((q.x and "" or "~") .. Num(QXP(q, lvl)) .. " EP")
      r.target, r.qid = target, q.id
      if OnMap(target) then r.go:Show() else r.go:Hide() end
      if target and target.c and not OnMap(target) then r.place:SetText(C("bbbbbb", "im Dungeon")) end
      r:Show()
      y = y - ROW
    end
    y = y - 4
  end
  Section(1, "Im Log", e.inLog, false)
  Section(2, "Abholen", e.pick, true)
  dqWin:SetHeight(-y + 10)
end

-- Quest aus dem Dungeon-Fenster angenommen/abgegeben: Wegpunkt zurück an den Schritt-Guide
local dqEv = CreateFrame("Frame")
dqEv:RegisterEvent("QUEST_ACCEPTED")
dqEv:RegisterEvent("QUEST_TURNED_IN")
dqEv:SetScript("OnEvent", function(_, event, a1, a2)
  local id = (event == "QUEST_ACCEPTED") and (a2 or a1) or a1  -- je nach Client: (index, id) oder (id)
  if DG.DQWayQuest and id == DG.DQWayQuest then
    DG.DQWayQuest = nil
    C_Timer.After(0.5, function() if DG.ResetGuideWaypoint then DG.ResetGuideWaypoint() end end)
  end
end)

local function DQToggle()
  if not dqWin then DQBuild() end
  if dqWin:IsShown() then dqWin:Hide() else dqIndex = 1; DQRefresh(); dqWin:Show() end
end
DG.ToggleDungeonQuests = DQToggle

SLASH_DGDQ1 = "/dq"
SlashCmdList.DGDQ = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "weg" then
    local lvl, log = UnitLevel("player"), GetLog()
    local e = Dungeons(lvl, log)[1]
    if not e or #e.pick == 0 then print(PREFIX .. "Gerade ist nichts abzuholen.") return end
    local text, target = Task(e.pick[1], log)
    print(PREFIX .. text)
    Way(target)
    return
  end
  DQToggle()
end

---------------------------------------------------------------------------
-- Für das Teilen von Quests: welcher Dungeon steht an, und zu welchem gehört eine Quest?
---------------------------------------------------------------------------
local questDungeons
function DG.QuestDungeons(id)
  if not questDungeons then
    questDungeons = {}
    for key, qs in pairs(DG.DungeonQuests or {}) do
      for _, q in ipairs(qs) do
        questDungeons[q.id] = questDungeons[q.id] or {}
        questDungeons[q.id][key] = true
      end
    end
  end
  return questDungeons[id]
end

-- Instanz-Nummern der Dungeons (vom Spiel, unabhängig von der Sprache)
local INSTANCE_IDS = {
  [389] = "RFC", [43] = "WC", [36] = "DM", [33] = "SFK", [48] = "BFD", [34] = "STOCKS", [90] = "GNOMER",
  [47] = "RFK", [189] = "SMLIB", [129] = "RFD", [70] = "ULDA", [209] = "ZF", [349] = "MARA", [109] = "ST",
  [230] = "BRD", [229] = "LBRS", [429] = "DME", [289] = "SCHOLO", [329] = "STRAT",
}

-- Namen vergleichbar machen: "Das Verlies" ~ "Verlies von Sturmwind"
local function Core(n)
  n = (n or ""):lower():gsub("^das ", ""):gsub("^die ", ""):gsub("^der ", ""):gsub(":.*$", "")
  return n
end

-- Dungeon, in dem du gerade bist, sonst (außer bei instanceOnly) der, der sich gerade am meisten lohnt
function DG.TargetDungeon(instanceOnly)
  if IsInInstance and IsInInstance() and GetInstanceInfo then
    local name, _, _, _, _, _, _, instID = GetInstanceInfo()
    local key = instID and INSTANCE_IDS[instID]
    if key then
      for _, d in ipairs(DG.Dungeons or {}) do
        if d.key == key then return d.key, d.name end
      end
    end
    if name and name ~= "" then
      local cn = Core(name)
      for _, d in ipairs(DG.Dungeons or {}) do
        local cd = Core(d.name)
        if d.name == name or (cd ~= "" and (cn:find(cd, 1, true) or cd:find(cn, 1, true)))
           or (d.en and (name == d.en or name:find(d.en, 1, true))) then
          return d.key, d.name
        end
      end
    end
  end
  if instanceOnly then return nil end
  local e = Dungeons(UnitLevel("player"), GetLog())[1]
  if e then return e.d.key, e.d.name end
  return nil
end
