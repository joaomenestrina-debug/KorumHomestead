local addonName, KH = ...
local UI = KH.UI
local P = UI.P
local Kit, C, D, V, T = P.Kit, P.C, P.D, P.V, P.T
local VDIR = P.VDIR
local Reason, Notice = P.Reason, P.Notice
local GoodTex, SetIcon = P.GoodTex, P.SetIcon
local BuildingArt, BuildingName = P.BuildingArt, P.BuildingName

-- ----------------------------------------------------------------------------
-- The compact window (2.4, step I5, model 3 of docs/propostas/interface-app): a narrow window to keep in a corner of
-- the screen while playing. Five tabs at the bottom (Today, Garden, Market, Followers, More), lists instead of grids,
-- one button per line. It is its own window: the big one stays as it is, and "More" opens it on any of its screens.
-- On when the Settings say so (db.compact); the icon, the bubble and /kh then open this one.
-- ----------------------------------------------------------------------------
local W, H = 360, 600
local HEAD_H, TABS_H = 56, 60
local ROW_H, PITCH, ROWS = 50, 56, 8
local RW = W - 24                                   -- the width of a line
local BTN_W = 100
local TEXT_W = RW - 54 - BTN_W - 20
local TABS = {
    {id = "today", icon = "today", label = "navToday"},
    {id = "garden", icon = "garden", label = "b_garden"},
    {id = "orders", icon = "market", label = "b_market"},
    {id = "inn", icon = "dungeons", label = "innTabFollowers"},
    {id = "more", icon = "settings", label = "compactMore"},
}
-- what "More" opens in the big window
local MORE = {"big", "village", "hall", "mine", "pond", "workshop", "barn", "inn", "book", "achievements", "settings"}
UI.compactTab = "today"
UI.compactPage = 1

local function Hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

-- one line: an icon (square, or round for a face), two texts, a bar and a button
local function Row(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetSize(RW, ROW_H)
    r.surface, r.outline = Kit.Rounded(r, 12, 1, 1, 1, 0.045, 0.06)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(34, 34)
    r.icon:SetPoint("LEFT", 10, 0)
    r.disc = r:CreateTexture(nil, "ARTWORK")
    r.disc:SetSize(36, 36)
    r.disc:SetPoint("LEFT", 9, 0)
    Kit.RoundMask(r, r.disc)
    r.title = Kit.Text(r, 12, C.text)
    r.title:SetPoint("TOPLEFT", 54, -9)
    r.title:SetWidth(TEXT_W)
    r.title:SetWordWrap(false)
    r.sub = Kit.Text(r, 10, C.textSoft)
    r.sub:SetPoint("TOPLEFT", 54, -27)
    r.sub:SetWidth(TEXT_W)
    r.sub:SetWordWrap(false)
    r.bar = Kit.Bar(r, TEXT_W, 3)
    r.bar:SetPoint("BOTTOMLEFT", 54, 6)
    r.button = Kit.Button(r, BTN_W, 26, "", function()
        if r.spec and r.spec.act then r.spec.act(r) end
    end)
    r.button:SetPoint("RIGHT", -10, 0)
    r:SetScript("OnClick", function()
        if r.spec and r.spec.go then Kit.ClickSound(); r.spec.go() end
    end)
    function r:Paint(spec)
        self.spec = spec
        self:SetShown(spec ~= nil)
        if not spec then return end
        local hot = spec.hot
        self.surface:SetColor(hot and C.accent[1] or 1, hot and C.accent[2] or 1, hot and C.accent[3] or 1, hot and 0.09 or 0.045)
        self.outline:SetColor(hot and C.accent[1] or 1, hot and C.accent[2] or 1, hot and C.accent[3] or 1, hot and 0.25 or 0.06)
        self.icon:SetShown(not spec.round)
        self.disc:SetShown(spec.round and true or false)
        local tex = spec.round and self.disc or self.icon
        if spec.plant then SetIcon(tex, spec.plant) else tex:SetTexture(spec.icon) end
        if spec.square then tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) else tex:SetTexCoord(0, 1, 0, 1) end
        tex:SetAlpha(spec.faded and 0.4 or 1)
        local tw = spec.act and TEXT_W or (RW - 54 - 14)
        self.title:SetWidth(tw)
        self.sub:SetWidth(tw)
        Kit.Fit(self.title, spec.title or "", tw, 9)
        Kit.Fit(self.sub, spec.sub or "", tw, 7)
        Kit.Paint(self.sub, spec.subColor or C.textSoft)
        self.bar:SetShown(spec.bar ~= nil)
        if spec.bar then self.bar:Set(spec.bar, spec.barColor) end
        self.button:SetShown(spec.act ~= nil)
        if spec.act then
            self.button:SetLabel(spec.label or "")
            self.button:SetStyle(spec.primary and "primary" or "quiet")
        end
    end
    return r
end

-- ----------------------------------------------------------------------------
-- What each tab lists
-- ----------------------------------------------------------------------------
local function Open(view) return function() UI:CompactOpen(view) end end

local function Harvest(r)
    local n, why = KH.Farm:HarvestAll()
    if n > 0 then
        Kit.Float(r.button, "+" .. n, C.accentBright, 1, 14)
        Notice(T(why and "harvestedPart" or "harvestedN", n))
    elseif why then
        Notice(Reason(why))
    end
    UI:Refresh()
end

local function CollectGroups()
    local coins = KH.Dungeons:CollectAll()
    if #KH.Dungeons.results > 0 then UI:CompactOpen("inn") return end           -- what they found has its cards there
    if coins > 0 then Notice(KH.Say("collected", KH.Number(coins))) end
    UI:Refresh()
end

local function GardenLine()
    if V:Level("garden") == 0 then
        return {icon = BuildingArt("garden"), faded = true, title = BuildingName("garden"), sub = T("todayLocked"), go = Open("hall")}
    end
    local ready, soonest = 0, nil
    for i = 1, KH.db.nplots do
        local st, _, left = KH.Farm:Status(i)
        if st == "ready" then ready = ready + 1
        elseif st == "growing" and (not soonest or left < soonest) then soonest = left end
    end
    local sub = T("todayGardenReady", ready, KH.db.nplots)
    if ready == 0 and soonest then sub = T("todayGardenNext", KH.Duration(soonest)) end
    return {icon = BuildingArt("garden"), title = BuildingName("garden"), sub = sub, bar = ready / math.max(1, KH.db.nplots),
        act = ready > 0 and Harvest or nil, label = T("harvest"), primary = true, go = function() UI:CompactTab("garden") end}
end

local function StockLine(id)
    if V:Level(id) == 0 then
        return {icon = BuildingArt(id), faded = true, title = BuildingName(id), sub = T("todayLocked"), go = Open("hall")}
    end
    local good, cap = V.MAKES[id], V:BarnCap()
    local have = V:Good(good)
    local full = have >= cap
    return {icon = BuildingArt(id), title = BuildingName(id), sub = T("todayStock", KH.Number(have), KH.Number(cap), T("good_" .. good)),
        subColor = full and C.gold or nil, bar = have / math.max(1, cap), barColor = full and C.gold or nil,
        act = full and Open("barn") or nil, label = T("openBarn"), go = Open(id)}
end

local LIST = {}

function LIST.today()
    local out = {}
    local away = UI.awaySummary
    local ready, back = KH.Farm:ReadyCount(), KH.Inn:BackCount()
    local lines = away and P.AwayLines(away) or P.NowLines()
    local can = ready > 0 or back > 0
    out[1] = {icon = BuildingArt("hall"), hot = true, title = away and T("awayH") or T("todayH"), sub = lines[1] and lines[1].text or "",
        act = can and function() UI:CollectToday() end or nil, label = T("awayCollect"), primary = true}
    out[#out + 1] = GardenLine()
    out[#out + 1] = StockLine("mine")
    out[#out + 1] = StockLine("pond")
    if V:Level("inn") > 0 then
        for i, t in ipairs(P.Trips()) do
            if i > 3 then break end
            out[#out + 1] = {icon = P.FollowerPortrait(t.trip.party[1]), round = true, title = P.TripName(t.trip),
                sub = t.back and T("todayBack") or T("todayReturns", KH.Duration(t.left)), subColor = t.back and C.accentBright or nil,
                go = function() UI:CompactTab("inn") end}
        end
    end
    local e = KH.Events:Open()[1]
    if e then
        local art = P.VISITOR_PORTRAIT and P.VISITOR_PORTRAIT[e.kind]
        if e.kind == "call" then art = "visitor_messenger" end
        out[#out + 1] = {icon = art and (VDIR .. art) or BuildingArt(e.kind == "fish" and "pond" or "mine"), round = art ~= nil,
            title = e.kind == "call" and KH.Dungeons.Name(e.def) or T("evTitle_" .. e.kind), sub = T("evLeft", KH.Duration(KH.Events:Left(e))),
            act = Open("visitors"), label = T("todayOpen")}
    end
    return out
end

function LIST.garden()
    if V:Level("garden") == 0 then return {GardenLine()} end
    local db = KH.Farm and KH.db
    local out = {}
    local ready, empty = 0, 0
    local plots = {}
    for i = 1, db.nplots do
        local status, part, left = KH.Farm:Status(i)
        local plot = db.plots[i]
        if status == "ready" then
            ready = ready + 1
            plots[#plots + 1] = {plant = plot.plant, title = D.Name(plot.plant), sub = T("compactReady"), subColor = C.accentBright,
                act = function(r)
                    local n, why = KH.Farm:Harvest(i)
                    if n > 0 then Kit.Float(r.button, "+" .. n, C.accentBright, 1, 14) end
                    if why then Notice(n > 0 and T("harvestedPart", n) or Reason(why)) end
                    UI:Refresh()
                end, label = T("harvest"), primary = true}
        elseif status == "empty" then
            empty = empty + 1
            plots[#plots + 1] = {plant = db.selected, faded = true, title = T("compactEmptyPlot"), sub = D.Name(db.selected),
                act = function()
                    local ok, why = KH.Farm:Plant(i, db.selected)
                    if not ok then Notice(Reason(why)) end
                    UI:Refresh()
                end, label = T("drawerPlant")}
        else
            plots[#plots + 1] = {plant = plot.plant, title = D.Name(plot.plant), sub = KH.Duration(left), bar = part}
        end
    end
    local head = {icon = BuildingArt("garden"), hot = ready > 0, title = T("todayGardenReady", ready, db.nplots),
        sub = T("compactSeed", D.Name(db.selected)), go = Open("garden")}
    if ready > 0 then
        head.act, head.label, head.primary = Harvest, T("harvestAll"), true
    elseif empty > 0 then
        head.act, head.label = function()
            local n, why = KH.Farm:PlantAll(db.selected)
            if n > 0 then Notice(T("plantedN", n)) elseif why then Notice(Reason(why)) end
            UI:Refresh()
        end, T("plantAll")
    end
    out[1] = head
    for _, p in ipairs(plots) do out[#out + 1] = p end
    return out
end

function LIST.orders()
    if V:Level("market") == 0 then
        return {{icon = BuildingArt("market"), faded = true, title = BuildingName("market"), sub = T("todayNoMarket"), go = Open("hall")}}
    end
    local list = {}
    if not KH.Daily:Done() then list[#list + 1] = {daily = true, o = KH.Daily:Order(), can = KH.Daily:CanDeliver(), at = 0} end
    for i = 1, D.ORDER_SLOTS do
        local order = KH.db.orders[i]
        if order then list[#list + 1] = {slot = i, o = order, can = KH.Orders:CanDeliver(i), at = i} end
    end
    table.sort(list, function(a, b)
        if a.can ~= b.can then return a.can end
        return a.at < b.at
    end)
    local out = {}
    for _, spec in ipairs(list) do
        local order = spec.o
        local who = spec.daily and T("dailyTag") or T("npc" .. order.npc)
        local name = order.good and T("good_" .. order.good) or D.Name(order.plant)
        local have = KH.Orders.Have(order)
        local line = {icon = order.good and GoodTex(order.good) or nil, plant = not order.good and order.plant or nil, square = true,
            hot = spec.can, title = T("orderWants", order.qty, name),
            sub = who .. " · " .. T("orderHaveShort", math.min(have, order.qty), order.qty), subColor = spec.can and C.accentBright or nil,
            go = Open("orders")}
        if spec.can then
            line.act, line.label, line.primary = function()
                if spec.daily then
                    local ok, r = KH.Daily:Deliver()
                    if ok then Notice(KH.Say("dailyDelivered", KH.Number(r.pay))) else Notice(Reason(r)) end
                else
                    local ok, result = KH.Orders:Deliver(spec.slot)
                    if ok then Notice(KH.Say("delivered", KH.Number(result.paid or result.coins))) else Notice(Reason(result)) end
                end
                UI:Refresh()
            end, T("deliver"), true
        end
        out[#out + 1] = line
    end
    if #out == 0 then out[1] = {icon = BuildingArt("market"), title = BuildingName("market"), sub = T("compactNoOrders"), go = Open("orders")} end
    return out
end

function LIST.inn()
    if V:Level("inn") == 0 then
        return {{icon = BuildingArt("inn"), faded = true, title = BuildingName("inn"), sub = T("todayNoInn"), go = Open("hall")}}
    end
    local In = KH.Inn
    local out = {}
    local back = In:BackCount()
    local rooms = In:RoomList()
    out[1] = {icon = BuildingArt("inn"), hot = back > 0, title = back > 0 and T(back == 1 and "innBackOneH" or "innBackManyH", back) or BuildingName("inn"),
        sub = T("compactRooms", #rooms, In:Total()), act = back > 0 and CollectGroups or nil, label = T("collectAll"), primary = true,
        go = Open("inn")}
    for _, fid in ipairs(rooms) do
        local f = In:Get(fid)
        local q = P.QUALITY[f.quality] or C.text
        out[#out + 1] = {icon = P.FollowerPortrait(fid), round = true,
            title = Hex(q) .. T("fol_" .. fid) .. "|r  |cffa8adb8" .. T("q_" .. f.quality) .. " · " .. f.level .. "|r",
            sub = P.CardState(fid), go = function() UI.innPick = fid; UI.innFollower = fid; UI.innTab = "followers"; UI:CompactOpen("inn") end}
    end
    return out
end

-- ----------------------------------------------------------------------------
-- The window
-- ----------------------------------------------------------------------------
function UI:CreateCompact()
    if self.compact then return self.compact end
    local c = {}
    local screenH = UIParent.GetHeight and tonumber(UIParent:GetHeight()) or 768
    local h = math.floor(math.min(H, screenH - 40))
    local f = CreateFrame("Frame", "KorumHomesteadCompact", UIParent)
    f:SetSize(W, h)
    f:SetPoint("RIGHT", UIParent, "RIGHT", -60, 0)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(90)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f:SetScript("OnShow", function(self) Kit.FadeIn(self, 0.16) end)
    f:SetScript("OnHide", function() UI.awaySummary = nil; if KH.db then KH.Away:Mark() end end)
    f:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "KorumHomesteadCompact") end
    Kit.Rounded(f, 14, C.bg[1], C.bg[2], C.bg[3], 1, 0.09)
    c.frame = f

    -- the head: the logo, the tab's name, the coins and the close button
    c.logo = f:CreateTexture(nil, "ARTWORK")
    c.logo:SetSize(22, 22)
    c.logo:SetPoint("TOPLEFT", 14, -16)
    c.logo:SetTexture(Kit.LOGO)
    c.title = Kit.Text(f, 14, C.text)
    c.title:SetPoint("LEFT", c.logo, "RIGHT", 8, 0)
    c.title:SetWidth(150)
    c.title:SetWordWrap(false)
    c.close = Kit.Button(f, 26, 26, "x", function() f:Hide() end)
    c.close:SetPoint("TOPRIGHT", -12, -14)
    c.close:SetStyle("quiet")
    c.coins = Kit.Text(f, 13, C.gold, "RIGHT")
    c.coins:SetPoint("RIGHT", c.close, "LEFT", -10, 0)
    c.notice = Kit.Text(f, 10, C.textSoft)
    c.notice:SetPoint("TOPLEFT", 14, -42)
    c.notice:SetWidth(W - 28)
    c.notice:SetWordWrap(false)
    c.notice:SetAlpha(0)

    -- the list
    local list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", 12, -HEAD_H - 4)
    list:SetPoint("BOTTOMRIGHT", -12, TABS_H + 4)
    c.list = list
    c.rows = {}
    for i = 1, ROWS do
        local r = Row(list)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * PITCH)
        c.rows[i] = r
    end
    c.prev = Kit.Button(list, 30, 24, "<", function() UI.compactPage = UI.compactPage - 1; UI:PaintCompact() end)
    c.prev:SetPoint("BOTTOMLEFT", 0, 0)
    c.prev:SetStyle("quiet")
    c.next = Kit.Button(list, 30, 24, ">", function() UI.compactPage = UI.compactPage + 1; UI:PaintCompact() end)
    c.next:SetPoint("LEFT", c.prev, "RIGHT", 6, 0)
    c.next:SetStyle("quiet")
    c.page = Kit.Text(list, 11, C.textSoft)
    c.page:SetPoint("LEFT", c.next, "RIGHT", 10, 0)

    -- "More": the other screens, in tiles that open the big window
    c.tiles = {}
    local TW = math.floor((RW - 2 * 8) / 3)
    for i, id in ipairs(MORE) do
        local t = CreateFrame("Button", nil, list)
        t:SetSize(TW, 84)
        t:SetPoint("TOPLEFT", ((i - 1) % 3) * (TW + 8), -math.floor((i - 1) / 3) * 92)
        t.surface, t.outline = Kit.Rounded(t, 12, 1, 1, 1, 0.045, 0.06)
        t.icon = t:CreateTexture(nil, "ARTWORK")
        t.icon:SetSize(36, 36)
        t.icon:SetPoint("TOP", 0, -12)
        t.label = Kit.Text(t, 11, C.text, "CENTER")
        t.label:SetPoint("TOP", 0, -56)
        t.label:SetWidth(TW - 8)
        t.label:SetWordWrap(false)
        t.id = id
        t:SetScript("OnClick", function()
            Kit.ClickSound()
            if id == "big" then UI:CompactOpen(nil) else UI:CompactOpen(id) end
        end)
        c.tiles[i] = t
    end

    -- the tabs at the bottom
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("BOTTOMLEFT", 8, 8)
    bar:SetPoint("BOTTOMRIGHT", -8, 8)
    bar:SetHeight(TABS_H - 8)
    Kit.Rounded(bar, 10, 1, 1, 1, 0.035)
    c.tabs = {}
    local tabW = (W - 16) / #TABS
    for i, tab in ipairs(TABS) do
        local b = CreateFrame("Button", nil, bar)
        b:SetSize(tabW, TABS_H - 8)
        b:SetPoint("LEFT", (i - 1) * tabW, 0)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(22, 22)
        b.icon:SetPoint("TOP", 0, -6)
        b.label = Kit.Text(b, 10, C.textSoft, "CENTER")
        b.label:SetPoint("TOP", 0, -32)
        b.label:SetWidth(tabW - 4)
        b.label:SetWordWrap(false)
        b.badge = CreateFrame("Frame", nil, b)
        b.badge:SetSize(18, 14)
        b.badge:SetPoint("CENTER", b.icon, "TOPRIGHT", 2, -2)
        b.badge.bg = b.badge:CreateTexture(nil, "OVERLAY")
        b.badge.bg:SetAllPoints()
        b.badge.bg:SetTexture(Kit.Icon("dot"))
        b.badge.bg:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
        b.badge.text = Kit.Text(b.badge, 9, C.onAccent, "CENTER", "OVERLAY")
        b.badge.text:SetPoint("CENTER", 0, 0)
        b.badge:Hide()
        b.tab = tab
        b:SetScript("OnClick", function() Kit.ClickSound(); UI:CompactTab(tab.id) end)
        c.tabs[tab.id] = b
    end
    self.compact = c
    return c
end

-- the quiet line under the head: what just happened (P.Notice sends it here too while this window is open)
function UI:CompactNotice(text)
    local c = self.compact
    if not (c and c.frame:IsShown()) then return end
    if c.noticeAnim then c.noticeAnim.cancelled = true; c.noticeAnim = nil end
    if not text or text == "" then c.notice:SetText(""); return end
    Kit.Fit(c.notice, text, W - 28, 8)
    c.noticeAnim = Kit.Animate(3.4, function(p)
        if p < 0.06 then c.notice:SetAlpha(p / 0.06)
        elseif p > 0.8 then c.notice:SetAlpha(1 - (p - 0.8) / 0.2)
        else c.notice:SetAlpha(1) end
    end, function() c.notice:SetAlpha(0); c.noticeAnim = nil end, true)
end

function UI:CompactTab(id)
    if id ~= UI.compactTab then UI.compactPage = 1 end
    UI.compactTab = id
    self:PaintCompact()
end

-- a screen of the big window: this one closes, that one opens
function UI:CompactOpen(view)
    if self.compact then self.compact.frame:Hide() end
    if view then self:Go(self:NavItem(view)) else self:Show() end
end

function UI:ShowCompact(tab)
    local c = self:CreateCompact()
    if self.frame and self.frame:IsShown() then self.frame:Hide() end
    if not c.frame:IsShown() then
        local away = KH.db and KH.Away:Summary()
        if KH.db then KH.Away:Mark() end
        c.frame:Show()
        self.awaySummary = away
        if away and not tab then tab = "today" end
    end
    if tab then UI.compactTab, UI.compactPage = tab, 1 end
    self:PaintCompact()
end

-- a place asked for by the alert of the icon or the reminder: its tab, when the compact window is the one in use
local TAB_OF = {today = "today", village = "today", garden = "garden", orders = "orders", inn = "inn"}
function UI:OpenPlace(view)
    if KH.db and KH.db.compact and TAB_OF[view or "today"] then return self:ShowCompact(TAB_OF[view or "today"]) end
    if self.compact then self.compact.frame:Hide() end
    self:Show(view)
end

function UI:ToggleCompact()
    if self.compact and self.compact.frame:IsShown() then self.compact.frame:Hide() else self:ShowCompact() end
end

function UI:PaintCompact()
    local c = self.compact
    if not (c and c.frame:IsShown() and KH.db) then return end
    local tab = UI.compactTab
    -- the tabs and what waits in each
    local orders = 0
    if V:Level("market") > 0 then
        for i = 1, D.ORDER_SLOTS do if KH.Orders:CanDeliver(i) then orders = orders + 1 end end
        if KH.Daily:CanDeliver() then orders = orders + 1 end
    end
    local ready, back = V:Level("garden") > 0 and KH.Farm:ReadyCount() or 0, KH.Inn:BackCount()
    local badges = {today = ready + back, garden = ready, orders = orders, inn = back, more = 0}
    for id, b in pairs(c.tabs) do
        local on = id == tab
        b.icon:SetTexture(VDIR .. "nav_" .. b.tab.icon .. (on and "" or "_off"))
        Kit.Fit(b.label, T(b.tab.label), b:GetWidth() - 4, 8)
        Kit.Paint(b.label, on and C.accentBright or C.textMuted)
        local n = badges[id]
        b.badge:SetShown(n > 0)
        if n > 0 then b.badge.text:SetText(n > 9 and "9+" or tostring(n)) end
    end
    local current = c.tabs[tab]
    Kit.Fit(c.title, T(current.tab.label), 150, 10)
    c.coins:SetText(UI.ShortCoins(KH.db.coins))
    -- the list, or the tiles of "More"
    local more = tab == "more"
    for _, t in ipairs(c.tiles) do
        t:SetShown(more)
        if more then
            local id = t.id
            local n = UI:NavItem(id)
            local locked = n.building and V:Level(n.building) == 0
            if id == "big" then t.icon:SetTexture(Kit.LOGO)
            elseif id == "hall" then t.icon:SetTexture(BuildingArt("hall"))
            else t.icon:SetTexture(VDIR .. "nav_" .. n.icon) end
            t.icon:SetAlpha(locked and 0.4 or 1)
            Kit.Fit(t.label, id == "big" and T("compactBig") or T(n.label), t:GetWidth() - 8, 8)
            Kit.Paint(t.label, locked and C.textMuted or C.text)
        end
    end
    local items = more and {} or LIST[tab]()
    local pages = math.max(1, math.ceil(#items / ROWS))
    UI.compactPage = math.max(1, math.min(UI.compactPage, pages))
    local first = (UI.compactPage - 1) * ROWS
    for i, r in ipairs(c.rows) do r:Paint(items[first + i]) end
    c.prev:SetShown(pages > 1)
    c.next:SetShown(pages > 1)
    c.page:SetShown(pages > 1)
    c.prev:SetEnabledState(UI.compactPage > 1)
    c.next:SetEnabledState(UI.compactPage < pages)
    c.page:SetText(UI.compactPage .. " / " .. pages)
end
