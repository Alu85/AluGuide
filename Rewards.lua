-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Questbelohnung automatisch wählen
-- * Klasse und Skillung (nach Talentpunkten, auch Dualspec) bestimmen, welche Werte zählen
-- * verglichen wird mit dem angelegten Gegenstand (Zweitskillung: bester passender in den Taschen)
-- * klare Verbesserung = automatisch; unsicher (Spezialeffekte, Zweitskillung) = nur markieren
-- * nichts Brauchbares = höchster Verkaufswert
-- /belohnung = Rollen anzeigen   /belohnung rolle tank|heiler|nahkampf|zauber|auto   /belohnung test
-- /belohnung zweit tank|heiler|nahkampf|zauber|aus|auto = Zweitrolle ohne Dualspec (z. B. Druide heilt in Dungeons)
-- ohne Einstellung lernt das Addon die Zweitrolle selbst: aus der Rolle in der Gruppensuche
-- oder daraus, dass du im Dungeon hauptsächlich die Gruppe heilst
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

---------------------------------------------------------------------------
-- Rollen und Gewichte
---------------------------------------------------------------------------
local ROLE_NAME = { agi = "Nahkampf (Beweglichkeit)", str = "Nahkampf (Stärke)", hunter = "Jäger", feral = "Wilder Kampf",
                    tank = "Tank", caster = "Zauberschaden", heal = "Heiler" }

local S = {  -- Kurznamen der Werte aus GetItemStats
  STR = "ITEM_MOD_STRENGTH_SHORT", AGI = "ITEM_MOD_AGILITY_SHORT", STA = "ITEM_MOD_STAMINA_SHORT",
  INT = "ITEM_MOD_INTELLECT_SHORT", SPI = "ITEM_MOD_SPIRIT_SHORT", ARM = "RESISTANCE0_NAME",
  DPS = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", AP = "ITEM_MOD_ATTACK_POWER_SHORT", RAP = "ITEM_MOD_RANGED_ATTACK_POWER_SHORT",
  SP = "ITEM_MOD_SPELL_POWER_SHORT", HEAL = "ITEM_MOD_SPELL_HEALING_DONE_SHORT", MP5 = "ITEM_MOD_POWER_REGEN0_SHORT",
  HIT = "ITEM_MOD_HIT_RATING_SHORT", CRIT = "ITEM_MOD_CRIT_RATING_SHORT", DEF = "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",
}

-- Gewichte fürs Leveln (DPS = Waffenschaden pro Sekunde)
local W = {
  agi    = { STR = 0.5, AGI = 1.0, STA = 0.4, AP = 0.45, ARM = 0.02, DPS = 4, HIT = 1, CRIT = 1 },
  str    = { STR = 1.0, AGI = 0.6, STA = 0.5, AP = 0.5, ARM = 0.02, DPS = 5, HIT = 1, CRIT = 1 },
  hunter = { AGI = 1.0, STA = 0.4, INT = 0.3, STR = 0.1, AP = 0.3, RAP = 0.45, ARM = 0.02, DPS = 1, RDPS = 5, HIT = 1, CRIT = 1 },
  feral  = { AGI = 1.0, STR = 0.9, STA = 0.6, AP = 0.45, ARM = 0.05, DPS = 0, HIT = 1, CRIT = 1 },
  tank   = { STA = 1.0, ARM = 0.08, AGI = 0.6, STR = 0.6, DEF = 1.5, DPS = 2, AP = 0.2 },
  caster = { INT = 0.8, STA = 0.5, SPI = 0.4, SP = 1.0, CRIT = 0.8, HIT = 0.8, MP5 = 1.0 },
  heal   = { INT = 1.0, SPI = 0.7, STA = 0.4, HEAL = 0.8, SP = 0.9, MP5 = 1.5 },
}

-- Rolle je Talentbaum (Reihenfolge wie im Talentfenster)
local TREES = {
  WARRIOR = { "str", "str", "tank" },     PALADIN = { "heal", "tank", "str" },
  HUNTER  = { "hunter", "hunter", "hunter" }, ROGUE = { "agi", "agi", "agi" },
  PRIEST  = { "heal", "heal", "caster" }, SHAMAN = { "caster", "str", "heal" },
  MAGE    = { "caster", "caster", "caster" }, WARLOCK = { "caster", "caster", "caster" },
  DRUID   = { "caster", "feral", "heal" },
}
local DEFAULT = { WARRIOR = "str", PALADIN = "str", HUNTER = "hunter", ROGUE = "agi", PRIEST = "caster",
                  SHAMAN = "str", MAGE = "caster", WARLOCK = "caster", DRUID = "feral" }

local function Class() local _, c = UnitClass("player"); return c end

-- Talentpunkte je Baum für eine Talentgruppe
local function Points(group)
  local pts = {}
  for tab = 1, (GetNumTalentTabs and GetNumTalentTabs() or 0) do
    local r = { pcall(GetTalentTabInfo, tab, false, false, group) }
    local p = 0
    if r[1] then
      if type(r[2]) == "number" and type(r[3]) == "string" then p = r[6] or 0   -- id, name, beschr., icon, punkte
      else p = r[4] or 0 end                                                 -- name, icon, punkte
    end
    pts[tab] = tonumber(p) or 0
  end
  return pts
end

local function RoleOf(group)
  local cls = Class()
  local pts, best, bp = Points(group), nil, 0
  for tab, p in ipairs(pts) do if p > bp then best, bp = tab, p end end
  if not best then return DEFAULT[cls] or "str" end
  return (TREES[cls] and TREES[cls][best]) or DEFAULT[cls] or "str"
end

local OVERRIDE = { tank = "tank", heiler = "heal", zauber = "caster" }
local function CharDB() DungeonGuideCharDB = DungeonGuideCharDB or {}; return DungeonGuideCharDB end

-- aktive Rolle und (bei Dualspec) die der Zweitskillung
local function Roles()
  local num = (GetNumTalentGroups and GetNumTalentGroups()) or 1
  local active = (GetActiveTalentGroup and GetActiveTalentGroup()) or 1
  local a = RoleOf(active)
  local o = (num >= 2) and RoleOf(active == 1 and 2 or 1) or nil
  local ov = CharDB().rewardRole
  if ov == "nahkampf" then a = (Class() == "DRUID" and "feral") or (TREES[Class()] and DEFAULT[Class()]) or "str"
  elseif ov and OVERRIDE[ov] then a = OVERRIDE[ov] end
  -- Zweitrolle von Hand oder gelernt (gilt, solange keine Zweitskillung mit anderer Rolle da ist)
  local ov2, manual = CharDB().rewardRole2, false
  if not o and ov2 and ov2 ~= "none" then
    o = (ov2 == "nahkampf") and ((Class() == "DRUID" and "feral") or DEFAULT[Class()] or "str") or OVERRIDE[ov2]
    manual = "hand"
  elseif not o and not ov2 and CharDB().rewardRole2Auto then
    o, manual = CharDB().rewardRole2Auto, "gelernt"
  end
  if o == a then o = nil end
  return a, o, manual
end
DG.RewardRoles = Roles

---------------------------------------------------------------------------
-- Gegenstände bewerten
---------------------------------------------------------------------------
local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local GetStats = (C_Item and C_Item.GetItemStats) or GetItemStats

-- bevorzugte Rüstungsart (1 Stoff, 2 Leder, 3 Kette, 4 Platte)
local function ArmorPref()
  local cls, lvl = Class(), UnitLevel("player")
  if cls == "WARRIOR" or cls == "PALADIN" then return lvl >= 40 and 4 or 3 end
  if cls == "HUNTER" or cls == "SHAMAN" then return lvl >= 40 and 3 or 2 end
  if cls == "ROGUE" or cls == "DRUID" then return 2 end
  return 1
end

-- Spezialeffekte ("Anlegen:", "Benutzen:", "Chance bei Treffer") lassen sich nicht sicher bewerten
local scan
local function Special(link)
  local lines = {}
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    for _, l in ipairs(ok and data and data.lines or {}) do lines[#lines + 1] = l.leftText or "" end
  else
    if not scan then
      scan = CreateFrame("GameTooltip", "DungeonGuideScanTip", nil, "GameTooltipTemplate")
      scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    end
    scan:ClearLines(); scan:SetHyperlink(link)
    for i = 1, scan:NumLines() do
      local fs = _G["DungeonGuideScanTipTextLeft" .. i]
      lines[#lines + 1] = fs and fs:GetText() or ""
    end
  end
  for _, t in ipairs(lines) do
    if t:find("^Anlegen:") or t:find("^Benutzen:") or t:find("Chance bei Treffer") or t:find("^Set:") then return true end
  end
  return false
end

local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

local function Score(link, role)
  if not link then return 0 end
  local info = { GetInfo(link) }
  if not info[1] then return nil end
  local stats = GetStats and GetStats(link) or {}
  local w, sc = W[role] or W.str, 0
  for k, key in pairs(S) do
    local v = stats[key]
    if v and k ~= "DPS" then sc = sc + v * (w[k] or 0) end
  end
  local dps = stats[S.DPS]
  if dps then sc = sc + dps * ((RANGED[info[9]] and (w.RDPS or 1)) or w.DPS or 0) end
  -- falsche (leichtere) Rüstungsart zählt deutlich weniger
  local classID, subID = info[12], info[13]
  if classID == 4 and subID and subID >= 1 and subID <= 4 and info[9] ~= "INVTYPE_CLOAK" and subID < ArmorPref() then
    sc = sc * 0.6
  end
  return sc
end

-- Plätze je Gegenstandsart
local SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
  INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
  INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 },
  INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
local GROUP = { INVTYPE_ROBE = "INVTYPE_CHEST", INVTYPE_RANGEDRIGHT = "INVTYPE_RANGED", INVTYPE_THROWN = "INVTYPE_RANGED" }

-- Wert des Angelegten, mit dem verglichen wird
local function EquippedScore(loc, role)
  local slots = SLOTS[loc]
  if not slots then return nil end
  if loc == "INVTYPE_2HWEAPON" then
    return (Score(GetInventoryItemLink("player", 16), role) or 0) + (Score(GetInventoryItemLink("player", 17), role) or 0)
  end
  local worst
  for _, s in ipairs(slots) do
    local l = GetInventoryItemLink("player", s)
    -- Einhandwaffe: Nebenhand nur, wenn dort schon eine Waffe steckt
    if not (loc == "INVTYPE_WEAPON" and s == 17 and l and select(9, GetInfo(l)) ~= "INVTYPE_WEAPON") then
      local v = Score(l, role) or 0
      if not worst or v < worst then worst = v end
    end
  end
  return worst or 0
end

-- Zweitskillung: bester passender Gegenstand (angelegt oder in den Taschen; skipBag/skipSlot = diesen nicht zählen)
local function BestOwned(loc, role, skipBag, skipSlot)
  local best = EquippedScore(loc, role) or 0
  local g = GROUP[loc] or loc
  local CC = C_Container
  for bag = 0, 4 do
    local n = (CC and CC.GetContainerNumSlots and CC.GetContainerNumSlots(bag)) or (GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
    for slot = 1, n do
      local l = not (bag == skipBag and slot == skipSlot) and
                ((CC and CC.GetContainerItemLink and CC.GetContainerItemLink(bag, slot)) or (GetContainerItemLink and GetContainerItemLink(bag, slot)))
      if l then
        local il = select(9, GetInfo(l))
        if il and (GROUP[il] or il) == g then
          local v = Score(l, role)
          if v and v > best then best = v end
        end
      end
    end
  end
  return best
end

-- In einem Ausrüstungsset? (dann nie verkaufen)
local function InSet(link)
  local id = tonumber(link:match("item:(%d+)"))
  if not (id and C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then return false end
  for _, sid in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
    for _, iid in pairs(C_EquipmentSet.GetItemIDs(sid) or {}) do if iid == id then return true end end
  end
  return false
end

-- Alte Ausrüstung in der Tasche: für deine Rolle nicht besser als das Angelegte und
-- für die Zweitrolle nicht besser als etwas anderes, das du schon hast
function DG.GearWorthless(link, bag, slot)
  local info = { GetInfo(link) }
  if not info[1] then return false end
  local loc, q, minLvl, classID, subID = info[9], info[3], info[5], info[12], info[13]
  if not SLOTS[loc] or (q or 0) >= 4 then return false end         -- episch und besser: nie
  if classID == 2 and subID == 20 then return false end            -- Angelrute
  if (minLvl or 0) > UnitLevel("player") then return false end     -- für später
  if Special(link) or InSet(link) then return false end
  local active, other = Roles()
  if (Score(link, active) or 0) > (EquippedScore(loc, active) or 0) then return false end
  if other then
    local mine = Score(link, other) or 0
    if mine > 0 and mine > BestOwned(loc, other, bag, slot) then return false end
  end
  return true
end

---------------------------------------------------------------------------
-- Entscheidung
---------------------------------------------------------------------------
-- Ergebnis: { pick = i } automatisch, { mark = i, why = "..." } nur markieren, { wait = true } Daten fehlen noch
function DG.ChooseReward()
  local n = GetNumQuestChoices and GetNumQuestChoices() or 0
  if n <= 1 then return nil end
  local active, other, manual = Roles()
  local items, missing = {}, false
  for i = 1, n do
    local name, _, _, _, usable = GetQuestItemInfo("choice", i)
    local link = GetQuestItemLink and GetQuestItemLink("choice", i)
    local info = link and { GetInfo(link) }
    if not (info and info[1]) then
      missing = true
    else
      local it = { i = i, name = name or info[1], link = link, usable = usable and true or false, loc = info[9], sell = info[11] or 0,
                   classID = info[12] }
      if it.usable and SLOTS[it.loc] then
        it.gA = (Score(link, active) or 0) - (EquippedScore(it.loc, active) or 0)
        if other then it.gO = (Score(link, other) or 0) - BestOwned(it.loc, other) end
        it.special = Special(link)
      end
      items[#items + 1] = it
    end
  end
  if missing then return { wait = true } end

  local bestA, bestO, bestSell
  for _, it in ipairs(items) do
    if it.gA and it.gA > 0.5 and (not bestA or it.gA > bestA.gA) then bestA = it end
    if it.gO and it.gO > 0.5 and (not bestO or it.gO > bestO.gO) then bestO = it end
    if not bestSell or it.sell > bestSell.sell then bestSell = it end
  end
  local aName, oName = ROLE_NAME[active] or active, other and (ROLE_NAME[other] or other)

  -- aktive Skillung bringt kaum etwas, die Zweitskillung deutlich mehr: selbst entscheiden
  if bestO and bestO.gO >= 4 and (not bestA or bestA.gA < 2) and bestO ~= bestA then
    return { mark = bestO.i, name = bestO.name, why = "gut für deine " .. (manual and "Zweitrolle" or "Zweitskillung") .. " (" .. oName .. ")" ..
             (bestA and (" - für " .. aName .. " nur knapp besser: " .. bestA.name) or "") }
  end
  if bestA then
    if bestA.special then
      return { mark = bestA.i, name = bestA.name, why = "für " .. aName .. " besser, hat aber Spezialeffekte - bitte selbst prüfen" }
    end
    return { pick = bestA.i, name = bestA.name, why = "Verbesserung für " .. aName .. (other and " (aktiv)" or "") }
  end
  if bestSell then
    return { pick = bestSell.i, name = bestSell.name, why = "keine Verbesserung dabei - höchster Verkaufswert", sell = true }
  end
  return nil
end

-- Vorschlag im Belohnungsfenster auswählen (wie ein Klick darauf, ohne abzugeben)
function DG.MarkReward(i)
  local btn = (QuestInfo_GetRewardButton and QuestInfoFrame and QuestInfoFrame.rewardsFrame
               and QuestInfo_GetRewardButton(QuestInfoFrame.rewardsFrame, i))
              or _G["QuestInfoRewardsFrameQuestInfoItem" .. i]
  if btn and QuestInfoItem_OnClick then pcall(QuestInfoItem_OnClick, btn) end
end

---------------------------------------------------------------------------
-- /belohnung
---------------------------------------------------------------------------
SLASH_DGREWARD1 = "/belohnung"
SlashCmdList.DGREWARD = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local r = msg:match("^rolle%s+(%S+)")
  if r then
    if r == "auto" then CharDB().rewardRole = nil
    elseif r == "nahkampf" or OVERRIDE[r] then CharDB().rewardRole = r
    else print(PREFIX .. "Rollen: tank, heiler, nahkampf, zauber, auto") return end
  end
  local r2 = msg:match("^zweit%s+(%S+)")
  if r2 then
    if r2 == "aus" then CharDB().rewardRole2, CharDB().rewardRole2Auto = "none", nil   -- auch nicht mehr lernen
    elseif r2 == "auto" then CharDB().rewardRole2, CharDB().rewardRole2Auto = nil, nil -- neu lernen lassen
    elseif r2 == "nahkampf" or OVERRIDE[r2] then CharDB().rewardRole2 = r2
    else print(PREFIX .. "Zweitrollen: tank, heiler, nahkampf, zauber, aus, auto") return end
  end
  if msg == "test" then
    local res = DG.ChooseReward()
    if not res then print(PREFIX .. "Kein Belohnungsfenster mit Auswahl offen.") return end
    if res.wait then print(PREFIX .. "Gegenstandsdaten noch nicht geladen - gleich nochmal.") return end
    print(PREFIX .. (res.pick and "Würde wählen: " or "Vorschlag: ") .. (res.name or "?") .. " - " .. res.why)
    return
  end
  local a, o, manual = Roles()
  print(PREFIX .. "Belohnungen werden gewählt für: " .. C("40ff40", ROLE_NAME[a] or a) ..
        (o and (" · " .. (manual and "Zweitrolle" or "Zweitskillung") .. ": " .. (ROLE_NAME[o] or o) ..
          (manual == "gelernt" and " (gelernt)" or "")) or "") ..
        (CharDB().rewardRole and C("9d9d9d", " (von Hand festgelegt, zurück mit /belohnung rolle auto)") or C("9d9d9d", " (nach Talenten)")))
end

---------------------------------------------------------------------------
-- Zweitrolle selbst lernen
---------------------------------------------------------------------------
local CAN_TANK = { WARRIOR = true, PALADIN = true, DRUID = true }
local CAN_HEAL = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }

local function Learn(role, why)
  local db = CharDB()
  if db.rewardRole2 or db.rewardRole2Auto == role then return end  -- von Hand festgelegt / schon gelernt
  local a = Roles()
  if role == a then return end
  db.rewardRole2Auto = role
  print(PREFIX .. why .. " - Belohnungen berücksichtigen jetzt " .. C("40ff40", ROLE_NAME[role]) ..
        " als Zweitrolle.  (/belohnung zweit aus = nicht mehr)")
end

-- 1) Rolle in der Gruppe / Gruppensuche
local function CheckGroupRole()
  local r = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")
  if (not r or r == "NONE") and GetLFGRoles then
    local _, tank, heal = GetLFGRoles()
    r = heal and "HEALER" or (tank and "TANK") or nil
  end
  local cls = Class()
  if r == "HEALER" and CAN_HEAL[cls] then Learn("heal", "Du bist in der Gruppe als Heiler eingetragen")
  elseif r == "TANK" and CAN_TANK[cls] then Learn("tank", "Du bist in der Gruppe als Tank eingetragen") end
end

-- 2) im Dungeon mitlesen: geheilt (ohne Überheilung, nur andere) gegen verursachten Schaden
local healed, dealt = 0, 0
local log = CreateFrame("Frame")
log:SetScript("OnEvent", function()
  local _, sub, _, src, _, _, _, dst, _, _, _, a12, _, _, a15, a16 = CombatLogGetCurrentEventInfo()
  if src ~= UnitGUID("player") then return end
  if sub == "SPELL_HEAL" or sub == "SPELL_PERIODIC_HEAL" then
    if dst ~= src then healed = healed + math.max(0, (a15 or 0) - (a16 or 0)) end
  elseif sub == "SWING_DAMAGE" then dealt = dealt + (a12 or 0)
  elseif sub == "SPELL_DAMAGE" or sub == "RANGE_DAMAGE" or sub == "SPELL_PERIODIC_DAMAGE" then dealt = dealt + (a15 or 0) end
end)

local function Judge()
  -- genug Daten und deutlich mehr geheilt als Schaden gemacht
  if CAN_HEAL[Class()] and healed > 60 * UnitLevel("player") and healed > 1.5 * dealt then
    Learn("heal", "Du heilst in Dungeons")
  end
  healed, dealt = 0, 0
end

local inDungeon = false
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("PLAYER_ROLES_ASSIGNED")
ev:SetScript("OnEvent", function()
  local _, itype = IsInInstance()
  local now = (itype == "party" or itype == "raid") and IsInGroup and IsInGroup()
  if now and not inDungeon then
    healed, dealt = 0, 0
    log:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
  elseif not now and inDungeon then
    log:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    pcall(Judge)
  end
  inDungeon = now and true or false
  if IsInGroup and IsInGroup() then pcall(CheckGroupRole) end
end)
