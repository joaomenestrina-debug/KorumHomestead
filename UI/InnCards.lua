local addonName, KH = ...
local UI = KH.UI
local P = UI.P
local Kit, C, V, T = P.Kit, P.C, P.V, P.T
local VDIR = P.VDIR
local BuildingName, Tip = P.BuildingName, P.Tip

-- ----------------------------------------------------------------------------
-- The followers in cards (2.4, step I4, docs/plano-interface-2.4.md): the whole roster as a collection, the ones in a room
-- first, then the Lodging, then the ones still to meet in grey. Filters on top (at home, out, working, with a mission);
-- one click on a card opens the sheet. All eighteen fit on one page.
-- ----------------------------------------------------------------------------
local COLS, ROWS = 6, 3
local PER_PAGE = COLS * ROWS
local CARD_GAP = 8
UI.innFilter = "all"
UI.innCards = 1

local FILTERS = {"all", "home", "away", "work", "quest"}

local function Portrait(fid) return VDIR .. "follower" .. KH.Inn.Def(fid).portrait end
local function Hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

-- which filter a follower belongs to (besides "all")
local function Matches(fid, filter)
    local In = KH.Inn
    if filter == "all" then return true end
    local state = In:State(fid)
    if filter == "away" then return state == "away" or state == "back" end
    if filter == "work" then return In:Working(fid) ~= nil end
    if filter == "quest" then return In:Quest(fid) == "open" end
    -- at home: free to go, in a room, not working
    return state == "home" and In:InRoom(fid) and not In:Working(fid)
end
P.InnMatches = Matches

-- what a follower is doing, short enough for a card
local function CardState(fid)
    local In = KH.Inn
    if not In:InRoom(fid) then return "|cff757a87" .. T("rankLodge") .. "|r" end
    local state, left = In:State(fid)
    if state == "away" then return T("todayReturns", KH.Duration(left))
    elseif state == "back" then return "|cff59d973" .. T("cardBack") .. "|r"
    elseif state == "hurt" then return "|cffff7a6b" .. T("cardHurt", KH.Duration(left)) .. "|r"
    elseif state == "training" then return "|cff40d9c4" .. T("cardTraining", KH.Duration(left)) .. "|r" end
    local place = In:Working(fid)
    if place then return "|cffe6c35c" .. BuildingName(place) .. "|r" end
    return "|cff59d973" .. T("cardHome") .. "|r"
end

P.CardState = CardState

-- the order of the collection: the rooms, then the Lodging
local function Roster()
    local In = KH.Inn
    local out, seen = {}, {}
    for _, fid in ipairs(In:RoomList()) do out[#out + 1] = fid; seen[fid] = true end
    for _, fid in ipairs(In:List()) do
        if not seen[fid] then out[#out + 1] = fid end
    end
    return out
end

-- what the mouse over a card tells: who it is, what it wears, and what its golden dot means
local function CardLines(fid)
    local In = KH.Inn
    local f = In:Get(fid)
    local lines = {T("fcl_" .. fid)}
    for _, slot in ipairs({"weapon", "armor"}) do
        local gid = f.gear and f.gear[slot]
        if gid then lines[#lines + 1] = T("good_" .. gid) end
    end
    local promote, ok = In:NextQuality(fid)
    if promote and ok then lines[#lines + 1] = T("folCanPromote", T("q_" .. promote))
    elseif In:Quest(fid) == "open" then lines[#lines + 1] = T("questReady") end
    return lines
end
P.CardLines = CardLines

local function Card(parent, w, h, onClick)
    local c = CreateFrame("Button", nil, parent)
    c:SetSize(w, h)
    c.surface, c.outline = Kit.Rounded(c, 12, 1, 1, 1, 0.045, 0.06)
    c.ring = c:CreateTexture(nil, "BORDER")
    c.ring:SetTexture(Kit.Icon("dot"))
    c.ring:SetSize(46, 46)
    c.ring:SetPoint("TOP", 0, -6)
    c.disc = c:CreateTexture(nil, "ARTWORK")
    c.disc:SetSize(40, 40)
    c.disc:SetPoint("CENTER", c.ring, "CENTER", 0, 0)
    c.lvlBg = c:CreateTexture(nil, "OVERLAY")
    c.lvlBg:SetTexture(Kit.Icon("dot"))
    c.lvlBg:SetSize(20, 20)
    c.lvlBg:SetPoint("CENTER", c.ring, "BOTTOMRIGHT", -6, 6)
    c.lvlBg:SetVertexColor(0.07, 0.085, 0.095, 1)
    c.lvl = Kit.Text(c, 9, C.text, "CENTER", "OVERLAY")
    c.lvl:SetPoint("CENTER", c.lvlBg, "CENTER", 0, 0)
    c.mark = c:CreateTexture(nil, "OVERLAY")
    c.mark:SetTexture(Kit.Icon("dot"))
    c.mark:SetSize(10, 10)
    c.mark:SetPoint("TOPRIGHT", -8, -8)
    c.mark:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    c.name = Kit.Text(c, 12, C.text, "CENTER")
    c.name:SetPoint("TOP", 0, -55)
    c.name:SetWidth(w - 10)
    c.name:SetWordWrap(false)
    c.quality = Kit.Text(c, 9, C.textSoft, "CENTER")
    c.quality:SetPoint("TOP", 0, -69)
    c.quality:SetWidth(w - 10)
    c.quality:SetWordWrap(false)
    c.bar = Kit.Bar(c, w - 24, 3)
    c.bar:SetPoint("TOP", 0, -81)
    c.state = Kit.Text(c, 9, C.textSoft, "CENTER")
    c.state:SetPoint("TOP", 0, -87)
    c.state:SetWidth(w - 8)
    c.state:SetWordWrap(false)
    c:SetScript("OnClick", function(self) Kit.ClickSound(); onClick(self) end)
    c:SetScript("OnEnter", function(self)
        self.surface:SetColor(1, 1, 1, 0.08)
        if not self.fid then return end
        Tip(self, T("fol_" .. self.fid), CardLines(self.fid))
    end)
    c:SetScript("OnLeave", function(self)
        self.surface:SetColor(1, 1, 1, 0.045)
        if GameTooltip then GameTooltip:Hide() end
    end)
    return c
end

-- s: the Inn screen; top: where the cards start; foot: the room kept at the bottom; helpers: from UI/Inn.lua
function P.BuildInnCards(s, parent, top, foot, h)
    local W = s.width
    local GW = W
    local area = CreateFrame("Frame", nil, parent)
    area:SetAllPoints(parent)
    s.cardArea = area

    s.filter = Kit.Segmented(area, 520, {
        {value = "all", label = ""}, {value = "home", label = ""}, {value = "away", label = ""},
        {value = "work", label = ""}, {value = "quest", label = ""},
    }, function() return UI.innFilter end, function(v) UI.innFilter, UI.innCards = v, 1; UI:Refresh() end)
    s.filter:SetPoint("TOPLEFT", 0, -top)

    local cardsTop = top + 36
    local cardH = math.floor((s.height - cardsTop - foot - (ROWS - 1) * CARD_GAP) / ROWS)
    cardH = math.min(118, cardH)
    local cardW = math.floor((GW - (COLS - 1) * CARD_GAP) / COLS)
    s.cards = {}
    for i = 1, PER_PAGE do
        local c = Card(area, cardW, cardH, function(self)
            if self.fid then UI.innFollower = self.fid; UI:Refresh() end
        end)
        c:SetPoint("TOPLEFT", ((i - 1) % COLS) * (cardW + CARD_GAP), -cardsTop - math.floor((i - 1) / COLS) * (cardH + CARD_GAP))
        s.cards[i] = c
    end
    s.cardW = cardW
    s.cprev = Kit.Button(area, 28, 24, "<", function() UI.innCards = math.max(1, UI.innCards - 1); UI:Refresh() end)
    s.cprev:SetPoint("TOPRIGHT", area, "TOPLEFT", GW - 34, -top - 2)
    s.cnext = Kit.Button(area, 28, 24, ">", function() UI.innCards = UI.innCards + 1; UI:Refresh() end)
    s.cnext:SetPoint("TOPRIGHT", area, "TOPLEFT", GW, -top - 2)

    function s:PaintCards(QUALITY, QName)
        local In = KH.Inn
        local all = Roster()
        local counts = {}
        for _, f in ipairs(FILTERS) do counts[f] = 0 end
        for _, fid in ipairs(all) do
            for _, f in ipairs(FILTERS) do if Matches(fid, f) then counts[f] = counts[f] + 1 end end
        end
        for k, f in ipairs(FILTERS) do
            local label = f == "all" and T("innFilter_all", #all) or T("innFilter_" .. f, counts[f])
            self.filter.buttons[k].label:SetText(label)
        end
        self.filter:Sync()
        local list = {}
        for _, fid in ipairs(all) do
            if Matches(fid, UI.innFilter) then list[#list + 1] = fid end
        end
        local missing = UI.innFilter == "all" and (In:Total() - #all) or 0
        local total = #list + missing
        local pages = math.max(1, math.ceil(total / PER_PAGE))
        if UI.innCards > pages then UI.innCards = pages end
        self.cprev:SetShown(pages > 1)
        self.cnext:SetShown(pages > 1)
        self.cprev:SetEnabledState(UI.innCards > 1)
        self.cnext:SetEnabledState(UI.innCards < pages)
        local first = (UI.innCards - 1) * PER_PAGE
        for i, c in ipairs(self.cards) do
            local n = first + i
            local fid = list[n]
            c.fid = fid
            c:SetShown(n <= total)
            if fid then
                local f = In:Get(fid)
                local q = QUALITY[f.quality] or C.text
                c.ring:SetVertexColor(q[1], q[2], q[3], 1)
                c.ring:SetAlpha(1)
                c.disc:SetTexture(Portrait(fid))
                c.disc:SetAlpha(1)
                c.lvlBg:Show(); c.lvl:Show()
                c.lvl:SetText(f.level)
                Kit.Fit(c.name, QName(f.quality, T("fol_" .. fid)), self.cardW - 10, 9)
                c.quality:SetText(T("q_" .. f.quality))
                Kit.Paint(c.quality, q)
                local need = KH.Balance.FollowerXPToNext(f.level)
                c.bar:Show()
                c.bar:Set(f.level >= KH.Balance.FOLLOWER.maxLevel and 1 or f.xp / need, q)
                Kit.Fit(c.state, CardState(fid), self.cardW - 8, 8)
                local promote, ok = In:NextQuality(fid)
                c.mark:SetShown((promote and ok) or In:Quest(fid) == "open")
                local lit = In:State(fid) == "back"
                c.outline:SetColor(lit and C.accent[1] or 1, lit and C.accent[2] or 1, lit and C.accent[3] or 1, lit and 0.45 or 0.06)
                c:SetAlpha(In:InRoom(fid) and 1 or 0.7)
            else
                -- one still to meet: a grey place in the collection
                c.ring:SetVertexColor(1, 1, 1, 1)
                c.ring:SetAlpha(0.06)
                c.disc:SetTexture(Kit.Icon("dot"))
                c.disc:SetAlpha(0.04)
                c.lvlBg:Hide(); c.lvl:Hide(); c.bar:Hide(); c.mark:Hide()
                c.name:SetText("???")
                Kit.Paint(c.name, C.textMuted)
                c.quality:SetText("")
                Kit.Fit(c.state, T("innToMeet"), self.cardW - 8, 8)
                Kit.Paint(c.state, C.textMuted)
                c.outline:SetColor(1, 1, 1, 0.04)
                c:SetAlpha(0.6)
            end
        end
    end
end
