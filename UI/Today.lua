local addonName, KH = ...
local UI = KH.UI
local P = UI.P
local Kit, C, D, V, T = P.Kit, P.C, P.D, P.V, P.T
local VDIR = P.VDIR
local Reason, Notice, Screen = P.Reason, P.Notice, P.Screen
local GoodTex, SetIcon = P.GoodTex, P.SetIcon
local BuildingArt, BuildingName = P.BuildingArt, P.BuildingName

-- ----------------------------------------------------------------------------
-- "Today" (2.4, docs/plano-interface-2.4.md): the day on one screen, from the menu. On top, what happened while the window was
-- closed (Away.lua has the numbers) or what waits now, with "Collect all" (harvest the Garden, bring the groups in: the
-- owner's decision, 14/12). Under it the Garden, the Mine and the Pond, the orders of the Market; on the right the
-- groups, the visitor and a line of one of the people of the village. Delivering stays one button per order.
-- ----------------------------------------------------------------------------
local LEFT_W, GAP = 468, 16
local HERO_H, PLACE_H = 176, 136
local LINES, ROWS, GROUPS = 3, 3, 3
local PLACES = {"garden", "mine", "pond"}

local function Card(parent, x, y, w, h, button)
    local card = CreateFrame(button and "Button" or "Frame", nil, parent)
    card:SetSize(w, h)
    card:SetPoint("TOPLEFT", x, y)
    card.surface, card.outline = Kit.Rounded(card, 12, 1, 1, 1, 0.045, 0.06)
    return card
end

local function Title(card, key)
    local fs = Kit.Text(card, 13, C.text)
    fs:SetPoint("TOPLEFT", 16, -14)
    fs.key = key
    return fs
end

local function Portrait(fid) return VDIR .. "follower" .. KH.Inn.Def(fid).portrait end

local function TripName(trip)
    if not (trip.call or trip.quest or trip.dungeon) then return T("todayOldTrip") end     -- a mission of a save of 1.x
    return KH.Dungeons.Name(trip.call and {call = trip.call.kind, place = trip.call.place}
        or (trip.quest and {quest = trip.quest, place = trip.place}) or trip.dungeon)
end
P.TripName, P.FollowerPortrait = TripName, Portrait

-- the groups out, those back first, then the next to come back
local function Trips()
    local list = {}
    for _, trip in ipairs(KH.Dungeons:Trips()) do
        local state, left = KH.Dungeons:TripState(trip)
        list[#list + 1] = {trip = trip, back = state == "back", left = left}
    end
    table.sort(list, function(a, b)
        if a.back ~= b.back then return a.back end
        return a.left < b.left
    end)
    return list
end
P.Trips = Trips

-- the lines on top: what happened while away ({icon, text}), or what waits now
local function AwayLines(s)
    local out = {}
    if s.ready > 0 then out[#out + 1] = {icon = BuildingArt("garden"), text = T(s.ready == 1 and "awayReadyOne" or "awayReadyMany", s.ready)} end
    if s.back > 0 then out[#out + 1] = {icon = BuildingArt("inn"), text = T(s.back == 1 and "awayBackOne" or "awayBackMany", s.back)} end
    if (s.visitors or 0) > 0 then
        out[#out + 1] = {icon = VDIR .. "cart", text = T(s.visitors == 1 and "awayVisitorOne" or "awayVisitorMany", s.visitors)}
    end
    for _, b in ipairs(s.built) do
        out[#out + 1] = {icon = BuildingArt(b.id, b.level), text = T("awayBuilt", BuildingName(b.id), b.level)}
    end
    if #s.goods > 0 then
        local parts = {}
        for _, good in ipairs(s.goods) do parts[#parts + 1] = "+" .. KH.Number(good.n) .. " " .. T("good_" .. good.id) end
        out[#out + 1] = {icon = GoodTex(s.goods[1].id), text = T("awayMade") .. " " .. table.concat(parts, ", ")}
    end
    for _, kind in ipairs(s.missed or {}) do                -- the ones that went away: their chance went with them
        out[#out + 1] = {icon = VDIR .. "cart", text = T("awayMissed_" .. kind), faded = true}
    end
    return out
end

P.AwayLines = AwayLines

local function NowLines()
    local out = {}
    local ready, back = KH.Farm:ReadyCount(), KH.Inn:BackCount()
    if ready > 0 then out[#out + 1] = {icon = BuildingArt("garden"), text = T(ready == 1 and "awayReadyOne" or "awayReadyMany", ready)} end
    if back > 0 then out[#out + 1] = {icon = BuildingArt("inn"), text = T(back == 1 and "awayBackOne" or "awayBackMany", back)} end
    local visitors = #KH.Events:Open()
    if visitors > 0 then
        out[#out + 1] = {icon = VDIR .. "cart", text = T(visitors == 1 and "awayVisitorOne" or "awayVisitorMany", visitors)}
    end
    if V:Level("market") > 0 and not KH.Daily:Done() then
        local streak = KH.Daily:Streak()
        out[#out + 1] = {icon = BuildingArt("market"), text = streak > 0 and T("awayDailyStreak", streak) or T("awayDaily")}
    end
    if #out == 0 then out[1] = {icon = BuildingArt("hall"), text = T("todayNothing")} end
    return out
end

P.NowLines = NowLines

-- the line of one of the people of the village: about what matters most now. Picked again only when that changes.
local function Voice()
    local fill, ready, back = V:Fill(), KH.Farm:ReadyCount(), KH.Inn:BackCount()
    if fill >= KH.Balance.BARN_WARN then return fill >= 1 and "alertBarnFull" or "barnAlmost", math.floor(fill * 100) end
    if ready > 0 then return ready == 1 and "headReadyOne" or "headReadyMany", ready end
    if back > 0 then return back == 1 and "innBackOne" or "innBackMany", back end
    return "hello"
end

local function BuildToday(win)
    local s = Screen(win)
    local W, H = s.width, s.height
    local R = W - LEFT_W - GAP
    local RX = LEFT_W + GAP

    -- on top: the hero card
    local hero = Card(s.frame, 0, 0, LEFT_W, HERO_H)
    hero.surface:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.08)
    hero.outline:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.22)
    hero.art = hero:CreateTexture(nil, "ARTWORK")
    hero.art:SetSize(92, 92)
    hero.art:SetPoint("TOPRIGHT", -14, -14)
    local textW = LEFT_W - 20 - 92 - 18
    hero.tag = Kit.Text(hero, 10, C.accent)
    hero.tag:SetPoint("TOPLEFT", 20, -16)
    s.head:SetParent(hero)
    s.head:ClearAllPoints()
    s.head:SetPoint("TOPLEFT", hero, "TOPLEFT", 20, -32)
    s.head:SetWidth(textW)
    s.sub:SetParent(hero)
    s.sub:ClearAllPoints()
    s.sub:SetPoint("TOPLEFT", hero, "TOPLEFT", 20, -60)
    s.sub:SetWidth(textW)
    s.lines = {}
    for i = 1, LINES do
        local line = {}
        line.icon = hero:CreateTexture(nil, "ARTWORK")
        line.icon:SetSize(16, 16)
        line.icon:SetPoint("TOPLEFT", 20, -80 - (i - 1) * 17)
        line.text = Kit.Text(hero, 12, C.text)
        line.text:SetPoint("LEFT", line.icon, "RIGHT", 8, 0)
        line.text:SetWidth(textW - 24)
        line.text:SetWordWrap(false)
        s.lines[i] = line
    end
    s.collect = Kit.Button(hero, 150, 30, "", function() UI:CollectToday() end)
    s.collect:SetPoint("BOTTOMLEFT", 20, 14)
    s.map = Kit.Button(hero, 130, 30, "", function() UI:Show("village") end)
    s.map:SetPoint("LEFT", s.collect, "RIGHT", 10, 0)
    s.map:SetStyle("quiet")
    s.hero = hero

    -- the Garden, the Mine and the Pond
    s.places = {}
    local pw = math.floor((LEFT_W - 2 * 12) / 3)
    for i, id in ipairs(PLACES) do
        local card = Card(s.frame, (i - 1) * (pw + 12), -(HERO_H + 14), pw, PLACE_H)
        card.art = card:CreateTexture(nil, "ARTWORK")
        card.art:SetSize(44, 44)
        card.art:SetPoint("TOPLEFT", 12, -10)
        card.name = Kit.Text(card, 13, C.text)
        card.name:SetPoint("TOPLEFT", 64, -24)
        card.name:SetWidth(pw - 64 - 10)
        card.name:SetWordWrap(false)
        card.status = Kit.Text(card, 11, C.textSoft)
        card.status:SetPoint("TOPLEFT", 12, -62)
        card.status:SetWidth(pw - 24)
        card.status:SetWordWrap(false)
        card.bar = Kit.Bar(card, pw - 24, 4)
        card.bar:SetPoint("TOPLEFT", 12, -82)
        card.button = Kit.Button(card, pw - 24, 26, "", function() s:Place(id) end)
        card.button:SetPoint("BOTTOMLEFT", 12, 12)
        card.id = id
        s.places[id] = card
    end

    -- the orders of the Market
    local oy = -(HERO_H + 14 + PLACE_H + 14)
    local orders = Card(s.frame, 0, oy, LEFT_W, H + oy)
    orders.title = Title(orders, "todayOrdersH")
    orders.tag = Kit.Text(orders, 10, C.accent, "RIGHT")
    orders.tag:SetPoint("TOPRIGHT", -16, -16)
    orders.empty = Kit.Text(orders, 11, C.textMuted)
    orders.empty:SetPoint("TOPLEFT", 16, -44)
    orders.empty:SetWidth(LEFT_W - 32)
    orders.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, orders)
        row:SetSize(LEFT_W - 32, 30)
        row:SetPoint("TOPLEFT", 16, -40 - (i - 1) * 34)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(24, 24)
        row.icon:SetPoint("LEFT", 0, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        Kit.RoundMask(row, row.icon)
        row.button = Kit.Button(row, 104, 26, "", function() s:Order(row.spec) end)
        row.button:SetPoint("RIGHT", 0, 0)
        row.have = Kit.Text(row, 11, C.textSoft, "RIGHT")
        row.have:SetPoint("RIGHT", row.button, "LEFT", -12, 0)
        row.text = Kit.Text(row, 12, C.text)
        row.text:SetPoint("LEFT", 34, 0)
        row.text:SetWidth(LEFT_W - 32 - 34 - 104 - 12 - 56)
        row.text:SetWordWrap(false)
        orders.rows[i] = row
    end
    s.orders = orders

    -- on the right: the groups
    local groups = Card(s.frame, RX, 0, R, HERO_H, true)
    groups:SetScript("OnClick", function() Kit.ClickSound(); UI:Go(UI:NavItem("inn")) end)
    groups.title = Title(groups, "todayGroupsH")
    groups.empty = Kit.Text(groups, 11, C.textMuted)
    groups.empty:SetPoint("TOPLEFT", 16, -44)
    groups.empty:SetWidth(R - 32)
    groups.rows = {}
    for i = 1, GROUPS do
        local row = {}
        local y = -40 - (i - 1) * 42
        row.disc = groups:CreateTexture(nil, "ARTWORK")
        row.disc:SetSize(32, 32)
        row.disc:SetPoint("TOPLEFT", 16, y)
        Kit.RoundMask(groups, row.disc)
        row.name = Kit.Text(groups, 12, C.text)
        row.name:SetPoint("TOPLEFT", 58, y - 2)
        row.name:SetWidth(R - 58 - 14)
        row.name:SetWordWrap(false)
        row.state = Kit.Text(groups, 10, C.textSoft)
        row.state:SetPoint("TOPLEFT", 58, y - 19)
        row.state:SetWidth(R - 58 - 14)
        row.state:SetWordWrap(false)
        groups.rows[i] = row
    end
    s.groups = groups

    -- the visitor
    local visitor = Card(s.frame, RX, -(HERO_H + 14), R, PLACE_H, true)
    visitor:SetScript("OnClick", function() Kit.ClickSound(); UI:Show(#KH.Events:Open() > 0 and "visitors" or "village") end)
    visitor.title = Title(visitor, "todayVisitorH")
    visitor.portrait = visitor:CreateTexture(nil, "ARTWORK")
    visitor.portrait:SetSize(44, 44)
    visitor.portrait:SetPoint("TOPLEFT", 16, -42)
    Kit.RoundMask(visitor, visitor.portrait)
    visitor.name = Kit.Text(visitor, 12, C.text)
    visitor.name:SetPoint("TOPLEFT", 70, -46)
    visitor.name:SetWidth(R - 70 - 14)
    visitor.name:SetWordWrap(false)
    visitor.left = Kit.Text(visitor, 10, C.textSoft)
    visitor.left:SetPoint("TOPLEFT", 70, -64)
    visitor.left:SetWidth(R - 70 - 14)
    visitor.left:SetWordWrap(false)
    visitor.more = Kit.Text(visitor, 10, C.accent)
    visitor.more:SetPoint("TOPLEFT", 16, -100)
    visitor.more:SetWidth(R - 32)
    visitor.more:SetWordWrap(false)
    visitor.empty = Kit.Text(visitor, 11, C.textMuted)
    visitor.empty:SetPoint("TOPLEFT", 16, -44)
    visitor.empty:SetWidth(R - 32)
    s.visitor = visitor

    -- the line of someone of the village
    local voice = Card(s.frame, RX, oy, R, H + oy)
    voice.surface:SetColor(C.gold[1], C.gold[2], C.gold[3], 0.05)
    voice.portrait = voice:CreateTexture(nil, "ARTWORK")
    voice.portrait:SetSize(40, 40)
    voice.portrait:SetPoint("TOPLEFT", 16, -14)
    Kit.RoundMask(voice, voice.portrait)
    voice.who = Kit.Text(voice, 11, C.textSoft)
    voice.who:SetPoint("LEFT", voice.portrait, "RIGHT", 10, 0)
    voice.who:SetWidth(R - 16 - 40 - 10 - 12)
    voice.who:SetWordWrap(false)
    voice.quote = Kit.Text(voice, 12, C.text)
    voice.quote:SetPoint("TOPLEFT", 16, -64)
    voice.quote:SetWidth(R - 32)
    voice.quote:SetWordWrap(true)
    s.voice = voice

    -- a building card was clicked: what it says it does
    function s:Place(id)
        local card = self.places[id]
        if card.action == "harvest" then
            local n, why = KH.Farm:HarvestAll()
            if n > 0 then
                Kit.Float(card.art, "+" .. n, C.accentBright, 1, 16)
                Notice(T(why and "harvestedPart" or "harvestedN", n))
            elseif why then
                Notice(Reason(why))
            end
            UI:Refresh()
        elseif card.action == "plant" then
            local n, why = KH.Farm:PlantAll(KH.db.selected)
            if n > 0 then Notice(T("plantedN", n)) elseif why then Notice(Reason(why)) end
            UI:Refresh()
        else
            UI:Go(UI:NavItem(card.action))
        end
    end

    -- an order was clicked: delivered when it can be, else its screen
    function s:Order(spec)
        if not spec then return end
        if not spec.can then UI:Show("orders") return end
        if spec.daily then
            local ok, r = KH.Daily:Deliver()
            UI:Refresh()
            if not ok then Notice(Reason(r))
            elseif r.rare > 0 then
                Notice(KH.Say("streakRare", r.streak, KH.Number(r.pay), KH.Number(r.bonus), r.rare, D.Name(KH.Balance.DAILY.rareItem)))
            elseif r.bonus > 0 then Notice(KH.Say("streakPrize", r.streak, KH.Number(r.pay), KH.Number(r.bonus)))
            else Notice(KH.Say("dailyDelivered", KH.Number(r.pay))) end
        else
            local ok, result = KH.Orders:Deliver(spec.slot)
            if ok then Notice(KH.Say("delivered", KH.Number(result.paid or result.coins))) else Notice(Reason(result)) end
            UI:Refresh()
        end
    end

    function s:PaintHero()
        local away = UI.awaySummary
        local lines
        if away then
            self.hero.tag:SetText(T("todayAwayTag", KH.Duration(away.seconds)))
            Kit.Fit(self.head, T("awayH"), textW, 14)
            Kit.Fit(self.sub, T("todayAwayS"), textW, 9)
            lines = AwayLines(away)
        else
            self.hero.tag:SetText(T("todayTag"))
            Kit.Fit(self.head, T("todayH"), textW, 14)
            local work, left = V:Work()
            Kit.Fit(self.sub, work and T("workLine", BuildingName(work.id), V:Level(work.id) + 1, KH.Duration(left)) or T("todayS"), textW, 9)
            lines = NowLines()
        end
        for i, line in ipairs(self.lines) do
            local spec = lines[i]
            line.icon:SetShown(spec ~= nil)
            line.text:SetShown(spec ~= nil)
            if spec then
                line.icon:SetTexture(spec.icon)
                line.icon:SetAlpha(spec.faded and 0.45 or 1)
                Kit.Fit(line.text, spec.text, textW - 24, 10)
                Kit.Paint(line.text, spec.faded and C.textMuted or C.text)
            end
        end
        self.hero.art:SetTexture(BuildingArt("hall"))
        local can = KH.Farm:ReadyCount() > 0 or KH.Inn:BackCount() > 0
        self.collect:SetLabel(T("awayCollect"))
        self.collect:SetStyle(can and "primary" or "quiet")
        self.collect:SetEnabledState(can)
        self.map:SetLabel(T("todayMap"))
    end

    function s:PaintPlaces()
        local cap = V:BarnCap()
        for _, id in ipairs(PLACES) do
            local card = self.places[id]
            local level = V:Level(id)
            card.art:SetTexture(BuildingArt(id))
            card.art:SetAlpha(level > 0 and 1 or 0.45)
            Kit.Fit(card.name, BuildingName(id), pw - 74, 10)
            local status, frac, color, label, action, hot = "", 0, C.accent, T("todayOpen"), id, false
            if level == 0 then
                status, label, action = T("todayLocked"), T("openHall"), "hall"
            elseif id == "garden" then
                local ready, empty, soonest = 0, 0, nil
                for i = 1, KH.db.nplots do
                    local st, _, left = KH.Farm:Status(i)
                    if st == "ready" then ready = ready + 1
                    elseif st == "empty" then empty = empty + 1
                    elseif st == "growing" and (not soonest or left < soonest) then soonest = left end
                end
                frac = ready / math.max(1, KH.db.nplots)
                status = T("todayGardenReady", ready, KH.db.nplots)
                if ready == 0 and soonest then status = T("todayGardenNext", KH.Duration(soonest)) end
                if ready > 0 then label, action, hot = T("harvestAll"), "harvest", true
                elseif empty > 0 and KH.Farm:CanPlant(KH.db.selected) then label, action, hot = T("plantAll"), "plant", true end
            else
                local good = V.MAKES[id]
                local have = V:Good(good)
                frac = have / math.max(1, cap)
                status = T("todayStock", KH.Number(have), KH.Number(cap), T("good_" .. good))
                if have >= cap then
                    color, label, action, hot = C.gold, T("openBarn"), "barn", true
                end
            end
            Kit.Fit(card.status, status, pw - 24, 9)
            card.bar:SetShown(level > 0)
            card.bar:Glide(frac, color)
            card.button:SetLabel(label)
            card.button:SetStyle(hot and "primary" or "quiet")
            card.action = action
        end
    end

    function s:PaintOrders()
        local o = self.orders
        o.title:SetText(T(o.title.key))
        local list = {}
        local open = V:Level("market") > 0
        if open then
            if not KH.Daily:Done() then
                list[#list + 1] = {daily = true, o = KH.Daily:Order(), can = KH.Daily:CanDeliver(), at = 0}
            end
            for i = 1, D.ORDER_SLOTS do
                local order = KH.db.orders[i]
                if order then list[#list + 1] = {slot = i, o = order, can = KH.Orders:CanDeliver(i), at = i} end
            end
        end
        local ready = 0
        for _, spec in ipairs(list) do if spec.can then ready = ready + 1 end end
        table.sort(list, function(a, b)
            if a.can ~= b.can then return a.can end
            return a.at < b.at
        end)
        o.tag:SetText(ready > 0 and T(ready == 1 and "todayReadyOne" or "todayReadyMany", ready) or "")
        o.empty:SetText(open and "" or T("todayNoMarket"))
        local textW = LEFT_W - 32 - 34 - 104 - 12 - 56
        for i, row in ipairs(o.rows) do
            local spec = list[i]
            row.spec = spec
            row:SetShown(spec ~= nil)
            if spec then
                local order = spec.o
                local who = spec.daily and T("dailyTag") or T("npc" .. order.npc)
                if order.good then
                    row.icon:SetTexture(GoodTex(order.good))
                    Kit.Fit(row.text, who .. " · " .. T("orderWants", order.qty, T("good_" .. order.good)), textW, 9)
                else
                    SetIcon(row.icon, order.plant)
                    Kit.Fit(row.text, who .. " · " .. T("orderWants", order.qty, D.Name(order.plant)), textW, 9)
                end
                local have = KH.Orders.Have(order)
                row.have:SetText(T("orderHaveShort", math.min(have, order.qty), order.qty))
                Kit.Paint(row.have, spec.can and C.accentBright or C.textSoft)
                row.button:SetLabel(spec.can and T("deliver") or T("todayOpen"))
                row.button:SetStyle(spec.can and "primary" or "quiet")
            end
        end
    end

    function s:PaintGroups()
        local g = self.groups
        g.title:SetText(T(g.title.key))
        local list = V:Level("inn") > 0 and Trips() or {}
        if V:Level("inn") == 0 then g.empty:SetText(T("todayNoInn"))
        elseif #list == 0 then g.empty:SetText(T("todayNoGroup"))
        else g.empty:SetText("") end
        for i, row in ipairs(g.rows) do
            local t = list[i]
            row.disc:SetShown(t ~= nil)
            row.name:SetShown(t ~= nil)
            row.state:SetShown(t ~= nil)
            if t then
                row.disc:SetTexture(Portrait(t.trip.party[1]))
                Kit.Fit(row.name, TripName(t.trip), R - 72, 9)
                row.state:SetText(t.back and T("todayBack") or T("todayReturns", KH.Duration(t.left)))
                Kit.Paint(row.state, t.back and C.accentBright or C.textSoft)
            end
        end
    end

    function s:PaintVisitor()
        local v = self.visitor
        v.title:SetText(T(v.title.key))
        local open = KH.Events:Open()
        local e = open[1]
        v.portrait:SetShown(e ~= nil)
        v.name:SetShown(e ~= nil)
        v.left:SetShown(e ~= nil)
        v.empty:SetText(e and "" or T("todayNoVisitor"))
        v.more:SetText(#open > 1 and T("todayMoreVisitors", #open - 1) or "")
        if e then
            local kind = e.kind
            local art = P.VISITOR_PORTRAIT and P.VISITOR_PORTRAIT[kind]
            if kind == "call" then art = "visitor_messenger" end
            v.portrait:SetTexture(art and (VDIR .. art) or BuildingArt(kind == "fish" and "pond" or "mine"))
            Kit.Fit(v.name, kind == "call" and KH.Dungeons.Name(e.def) or T("evTitle_" .. kind), R - 84, 9)
            v.left:SetText(T("evLeft", KH.Duration(KH.Events:Left(e))))
        end
    end

    function s:PaintVoice()
        local v = self.voice
        local key, arg = Voice()
        local id = key .. ":" .. tostring(arg) .. ":" .. tostring(KH.VoicesOn()) .. ":" .. tostring(KH.db.lang)
        if id ~= v.said then                 -- the clock refreshes every second: the line stays until the moment changes
            v.said = id
            local who = KH.Speaker(key)
            local line = KH.SayLine(key, arg)
            v.portrait:SetTexture(line and KH.Portrait(who) or Kit.LOGO)
            v.who:SetText(line and T("who_" .. who) or "")
            Kit.Fit(v.quote, line and ("\226\128\156" .. line .. "\226\128\157") or (key == "hello" and T("todayNothing") or T(key, arg)), (R - 32) * 5 - 40, 9)
        end
    end

    function s:Refresh()
        self:PaintHero()
        self:PaintPlaces()
        self:PaintOrders()
        self:PaintGroups()
        self:PaintVisitor()
        self:PaintVoice()
    end
    return s
end

P.builders.today = BuildToday

-- "Collect all": the Garden harvested, the groups brought in; what the groups found opens at the Inn
function UI:CollectToday()
    local got = KH.Away:CollectAll()
    local text = (got.harvested > 0 or got.coins > 0) and T("awayCollected", got.harvested, KH.Number(got.coins)) or ""
    if got.why then text = (text ~= "" and text .. " " or "") .. Reason(got.why) end    -- the Barn filled up halfway
    if text ~= "" then Notice(text) end
    self.awaySummary = nil
    KH.Away:Mark()
    if #KH.Dungeons.results > 0 then self:Show("inn") else self:Refresh() end     -- what the groups brought
end
