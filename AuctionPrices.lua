-- Alu Guide - Copyright (C) 2026 Alu - Lizenz: GNU GPL v3 (siehe LICENSE.md)
-- Alu Guide - Auktionshaus-Preise
-- * am Auktionshaus: Knopf "Preise scannen" liest alle Angebote ein (günstigster Sofortkauf pro Stück)
-- * im Tooltip: "AH: 1g 20s (vor 2 Tagen)"
-- * der Plunderverkauf fragt DG.AHWorth: lohnt sich das Auktionshaus für diesen Gegenstand?
-- /ahpreise = Stand der Preise
local ADDON, DG = ...

local PREFIX = "|cff33ff99Alu Guide|r: "
local function C(hex, s) return "|cff" .. hex .. s .. "|r" end

local function Money(c)
  c = math.floor(c or 0)
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  if g > 0 then return g .. "g " .. s .. "s" end
  if s > 0 then return s .. "s " .. k .. "k" end
  return k .. "k"
end
DG.MoneyShort = Money

local function Store()
  DungeonGuideDB = DungeonGuideDB or {}
  DungeonGuideDB.ah = DungeonGuideDB.ah or {}
  local realm = (GetRealmName and GetRealmName() or "?") .. "-" .. (UnitFactionGroup and UnitFactionGroup("player") or "?")
  DungeonGuideDB.ah[realm] = DungeonGuideDB.ah[realm] or { t = 0, p = {} }
  return DungeonGuideDB.ah[realm]
end

-- günstigster Stückpreis und Alter in Tagen (nil = unbekannt)
function DG.AHPrice(itemID)
  if not itemID then return nil end
  local st = Store()
  local p = st.p[itemID]
  if not p then return nil end
  return p, (time() - (st.t or 0)) / 86400
end

-- Lohnt das Auktionshaus? Nach 5 % Gebühr mindestens 10 % mehr als beim Händler (und mind. 1 Silber mehr).
-- Ohne Preis: nil (unbekannt -> lieber behalten)
local function Worth(netAH, vendor) return netAH >= vendor * 1.10 and netAH - vendor >= 100 end
DG.AHWorthTotal = Worth
function DG.AHWorth(itemID, vendorPrice)
  local p = DG.AHPrice(itemID)
  if not p then return nil, nil end
  return Worth(p * 0.95, vendorPrice or 0), p
end

---------------------------------------------------------------------------
-- Scannen (ein Komplett-Abruf; das Spiel erlaubt ihn nur alle ~15 Minuten)
---------------------------------------------------------------------------
local scanning, btn = false, nil
local ev = CreateFrame("Frame")
local scanStart, reading, ticker = 0, false, nil

-- Fortschritt auf dem Knopf: erst warten wir auf die Daten vom Server (Dauer schwankt, Schätzung aus dem
-- letzten Scan), dann wird gelesen (in Prozent)
local function ShowProgress(pct)
  if not btn then return end
  if pct then btn:SetText("Lese ... " .. pct .. " %") return end
  local el = math.floor(GetTime() - scanStart)
  local est = DungeonGuideDB and DungeonGuideDB.ahScanSecs
  if est and est > el then btn:SetText("Scan ... noch ~" .. math.max(1, math.floor(est - el + 0.5)) .. " s")
  else btn:SetText("Scan ... " .. el .. " s") end
end

local function Finish(read)
  scanning, reading = false, false
  if ticker then ticker:Cancel(); ticker = nil end
  if btn then btn:Enable(); btn:SetText("Preise scannen") end
  local n = 0
  for _ in pairs(read) do n = n + 1 end
  if n == 0 then print(PREFIX .. "Auktionshaus: keine Angebote gelesen.") return end
  local st = Store()
  st.p, st.t = read, time()
  local secs = math.floor(GetTime() - scanStart + 0.5)
  DungeonGuideDB.ahScanSecs = secs   -- für die Schätzung beim nächsten Mal
  print(PREFIX .. "Auktionshaus: Preise für " .. n .. " Gegenstände gespeichert (" .. secs .. " Sekunden).")
end

-- Einträge lesen (in Häppchen, damit das Spiel nicht hängt)
local function ReadAll(count, info)
  local read, i = {}, 1
  reading = true
  local function Step()
    local stop = math.min(count, i + 499)
    for k = i, stop do
      local r = { info(k) }
      local cnt, buyout, id = r[3] or 1, r[10] or 0, r[17]
      if id and buyout and buyout > 0 and cnt and cnt > 0 then
        local unit = math.floor(buyout / cnt)
        if not read[id] or unit < read[id] then read[id] = unit end
      end
    end
    i = stop + 1
    ShowProgress(math.floor(math.min(i - 1, count) / math.max(count, 1) * 100))
    if i <= count then C_Timer.After(0.01, Step) else Finish(read) end
  end
  Step()
end

ev:SetScript("OnEvent", function(_, event)
  if event == "AUCTION_HOUSE_SHOW" then
    if not btn then
      local parent = AuctionFrame or AuctionHouseFrame
      if not parent then return end
      btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
      btn:SetSize(120, 22)
      btn:SetPoint("TOPRIGHT", parent, "BOTTOMRIGHT", -8, -2)  -- unter dem Fenster, rechts neben den Reitern
      btn:SetText("Preise scannen")
      btn:SetScript("OnClick", function() DG.ScanAH() end)
      btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Auktionshaus-Preise einlesen (Alu Guide)")
        GameTooltip:AddLine("Damit weiß der Plunderverkauf, welche grünen Teile sich im Auktionshaus lohnen.", 1, 1, 1, true)
        local st = Store()
        if st.t and st.t > 0 then
          GameTooltip:AddLine("Letzter Scan: vor " .. math.floor((time() - st.t) / 3600) .. " Std.", 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
      end)
      btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
  elseif event == "AUCTION_ITEM_LIST_UPDATE" and scanning == "legacy" then
    ev:UnregisterEvent("AUCTION_ITEM_LIST_UPDATE")
    local n = GetNumAuctionItems("list") or 0
    ReadAll(n, function(k) return GetAuctionItemInfo("list", k) end)
  elseif event == "REPLICATE_ITEM_LIST_UPDATE" and scanning == "replicate" then
    ev:UnregisterEvent("REPLICATE_ITEM_LIST_UPDATE")
    local n = C_AuctionHouse.GetNumReplicateItems() or 0
    ReadAll(n, function(k) return C_AuctionHouse.GetReplicateItemInfo(k - 1) end)
  end
end)
ev:RegisterEvent("AUCTION_HOUSE_SHOW")

local COOLDOWN = 15 * 60   -- das Spiel erlaubt einen Komplett-Abruf nur etwa alle 15 Minuten
function DG.ScanAH()
  if scanning then return end
  local last = DungeonGuideDB and DungeonGuideDB.ahLastScanReq
  if last and time() - last < COOLDOWN then
    local rest = math.ceil((COOLDOWN - (time() - last)) / 60)
    print(PREFIX .. "Komplett-Scan erst in ~" .. rest .. " Min. wieder möglich - das Spiel erlaubt ihn nur etwa alle 15 Minuten.")
    return
  end
  if C_AuctionHouse and C_AuctionHouse.ReplicateItems then
    scanning = "replicate"
    ev:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
    C_AuctionHouse.ReplicateItems()
  elseif QueryAuctionItems then
    local _, canAll = CanSendAuctionQuery()
    if not canAll then
      print(PREFIX .. "Komplett-Scan gerade nicht möglich - das Spiel erlaubt ihn nur etwa alle 15 Minuten.")
      return
    end
    scanning = "legacy"
    ev:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
    QueryAuctionItems("", nil, nil, 0, false, -1, true)
  else
    print(PREFIX .. "Dieses Auktionshaus kann ich nicht auslesen.")
    return
  end
  scanStart, reading = GetTime(), false
  DungeonGuideDB.ahLastScanReq = time()
  if btn then btn:Disable() end
  ShowProgress()
  if C_Timer.NewTicker then
    ticker = C_Timer.NewTicker(1, function() if scanning and not reading then ShowProgress() end end)
  end
  local est = DungeonGuideDB and DungeonGuideDB.ahScanSecs
  print(PREFIX .. "Auktionshaus wird gescannt" .. (est and (" - dauert etwa " .. est .. " Sekunden") or " - einen Moment") ..
        " (Fortschritt auf dem Knopf) ...")
  C_Timer.After(60, function()
    if scanning and not reading then
      scanning = false
      if ticker then ticker:Cancel(); ticker = nil end
      if btn then btn:Enable(); btn:SetText("Preise scannen") end
      -- nur abmelden, was es in diesem Spiel gibt (unbekannte Ereignisse geben sonst einen Lua-Fehler)
      pcall(ev.UnregisterEvent, ev, "REPLICATE_ITEM_LIST_UPDATE"); pcall(ev.UnregisterEvent, ev, "AUCTION_ITEM_LIST_UPDATE")
      print(PREFIX .. "Der Server hat keine Daten geschickt (meist, weil der letzte Komplett-Scan weniger als 15 Minuten her ist). " ..
            "Deine gespeicherten Preise bleiben erhalten - bitte in etwa 15 Minuten nochmal.")
    end
  end)
end

---------------------------------------------------------------------------
-- Tooltip: AH-Preis anzeigen
---------------------------------------------------------------------------
-- Anzahl im Stapel unter der Maus (Tasche/Bank), sonst 1
local function StackCount(tt)
  local owner = tt.GetOwner and tt:GetOwner()
  if owner and owner.GetBagID and owner.GetID and C_Container and C_Container.GetContainerItemInfo then
    local ok, info = pcall(C_Container.GetContainerItemInfo, owner:GetBagID(), owner:GetID())
    if ok and info and (info.stackCount or 0) > 0 then return info.stackCount end
  end
  if owner and type(owner.count) == "number" and owner.count > 0 then return owner.count end
  return 1  -- z. B. Reagenz im Berufsfenster (Anzahl 0) oder unbekannt: pro Stück rechnen
end

local function AddLine(tt, id)
  local p, age = DG.AHPrice(id)
  if not p then return end
  local a = age < 1 and "heute" or ("vor " .. math.floor(age) .. " Tag" .. (age >= 2 and "en" or ""))
  -- ab 2 Tagen: Altersangabe orange mit Hinweis zum Neu-Scannen
  local ageTxt = (age >= 2) and C("ff9933", " (" .. a .. " - neu scannen)") or C("9d9d9d", " (" .. a .. ")")
  tt:AddLine(C("66ccff", "AH: ") .. Money(p) .. " pro Stück" .. ageTxt)
  -- gleich ausrechnen: ganzer Stapel, Händler im Vergleich, lohnt sich das AH?
  local n = StackCount(tt)
  local vendor = select(11, (C_Item and C_Item.GetItemInfo or GetItemInfo)(id)) or 0
  local ahTotal, vTotal = p * n, vendor * n
  -- den Händlerpreis für den Stapel zeigt das Spiel selbst ("Verkaufspreis") - hier nur pro Stück und AH gesamt
  if n > 1 then
    if vendor > 0 then tt:AddLine(C("bbbbbb", "  Händler: " .. Money(vendor) .. " pro Stück")) end
    tt:AddLine(C("bbbbbb", "  " .. n .. " Stück im AH: " .. Money(ahTotal)))
  end
  local net = ahTotal * 0.95  -- nach 5 % Auktionshaus-Gebühr
  local diff = net - vTotal
  if vendor <= 0 then
    tt:AddLine(C("40ff40", "  -> nur im AH verkäuflich"))
  elseif Worth(net, vTotal) then
    tt:AddLine(C("40ff40", "  -> lohnt im AH: +" .. Money(diff) .. " (+" .. math.floor(diff / vTotal * 100) .. " %, nach Gebühr)"))
  elseif diff > 0 then
    tt:AddLine(C("9d9d9d", "  -> Händler reicht (AH nur +" .. Money(diff) .. ")"))
  else
    tt:AddLine(C("9d9d9d", "  -> Händler reicht (AH bringt weniger)"))
  end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
    if tt == GameTooltip and data and data.id then pcall(AddLine, tt, data.id) end
  end)
elseif GameTooltip and GameTooltip.HookScript then
  GameTooltip:HookScript("OnTooltipSetItem", function(tt)
    local _, link = tt:GetItem()
    local id = link and tonumber(link:match("item:(%d+)"))
    if id then pcall(AddLine, tt, id) end
  end)
end

SLASH_DGAHPRICES1 = "/ahpreise"
SlashCmdList.DGAHPRICES = function()
  local st = Store()
  local n = 0
  for _ in pairs(st.p) do n = n + 1 end
  if n == 0 then print(PREFIX .. "Noch keine Auktionshaus-Preise - am Auktionshaus auf \"Preise scannen\" klicken.") return end
  print(PREFIX .. "Auktionshaus-Preise: " .. n .. " Gegenstände, Stand vor " .. math.floor((time() - st.t) / 3600) .. " Std.")
end

---------------------------------------------------------------------------
-- Erinnerung: Preise älter als 2 Tage (oder noch nie gescannt) -> beim nächsten AH-Besuch scannen
---------------------------------------------------------------------------
local REMIND_DAYS = 2
local function AgeDays()
  local st = Store()
  if not st.t or st.t == 0 then return nil end
  return (time() - st.t) / 86400
end
local function RemindText()
  local age = AgeDays()
  if age and age < REMIND_DAYS then return nil end
  local what = age and ("Preise sind " .. math.floor(age) .. " Tage alt") or "noch keine Preise gescannt"
  return what .. " - beim nächsten Besuch im Auktionshaus \"Preise scannen\" drücken"
end

-- im Schritt-Guide unter Extras
DG.GuideHints = DG.GuideHints or {}
table.insert(DG.GuideHints, function()
  local t = RemindText()
  if not t then return {} end
  return { C("66ccff", "Auktionshaus: ") .. C("ff9933", t) }
end)

-- einmal nach dem Einloggen im Chat, und beim Öffnen des Auktionshauses
local remind = CreateFrame("Frame")
remind:RegisterEvent("PLAYER_LOGIN")
remind:RegisterEvent("AUCTION_HOUSE_SHOW")
remind:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    C_Timer.After(8, function()
      local t = RemindText()
      if t then print(PREFIX .. C("ff9933", "Auktionshaus: " .. t .. ".")) end
    end)
  else
    C_Timer.After(1, function()
      local age = AgeDays()
      if (not age or age >= REMIND_DAYS) and not scanning then
        print(PREFIX .. C("ff9933", "Preise veraltet - bitte jetzt \"Preise scannen\" drücken (Knopf unten rechts am Auktionshaus)."))
      end
    end)
  end
end)
