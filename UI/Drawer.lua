local addonName, KH = ...
local UI = KH.UI
local P = UI.P
local Kit, C, D, V, T = P.Kit, P.C, P.D, P.V, P.T
local Reason, Notice = P.Reason, P.Notice
local SetIcon, BuildingArt, BuildingName, Tip = P.SetIcon, P.BuildingArt, P.BuildingName, P.Tip

-- ----------------------------------------------------------------------------
-- The drawer of the map (2.4, step I3, docs/plano-interface-2.4.md): the Garden, the Mine, the Pond and the Barn open
-- in a panel under the map, without leaving it. The map goes up to the top of the screen while it is open. Each drawer
-- has the button of its full screen; the other buildings open their screen, as before.
-- ----------------------------------------------------------------------------
P.DRAWER = {garden = true, mine = true, pond = true, barn = true}
local VIEW = {garden = "garden", mine = "mine", pond = "pond", barn = "barn"}
local BUTTON_W, BUTTON_H = 150, 26
local SPACES_SHOWN = 8

function P.BuildDrawer(s, mapH)
    local W = s.width
    local H = math.max(140, s.height - mapH + 12)
    local d = CreateFrame("Frame", nil, s.frame)
    d:SetSize(W, H)
    d:SetPoint("BOTTOMLEFT", 0, 0)
    d:SetFrameLevel(s.map:GetFrameLevel() + 30)
    d:EnableMouse(true)
    d.surface, d.outline = Kit.Rounded(d, 14, 0.07, 0.085, 0.095, 0.98, 0.14)
    d.art = d:CreateTexture(nil, "ARTWORK")
    d.art:SetSize(40, 40)
    d.art:SetPoint("TOPLEFT", 14, -8)
    d.title = Kit.Text(d, 14, C.text)
    d.title:SetPoint("TOPLEFT", 62, -12)
    d.title:SetWidth(W - 62 - 2 * (BUTTON_W + 8) - 26 - 30)
    d.title:SetWordWrap(false)
    d.sub = Kit.Text(d, 10, C.textSoft)
    d.sub:SetPoint("TOPLEFT", 62, -31)
    d.sub:SetWidth(W - 62 - 2 * (BUTTON_W + 8) - 26 - 30)
    d.sub:SetWordWrap(false)

    -- the close mark, then up to two buttons on the right of the title
    d.close = Kit.Button(d, 26, 26, "×", function() s:CloseDrawer() end)
    d.close:SetPoint("TOPRIGHT", -12, -12)
    d.close:SetStyle("quiet")
    d.open = Kit.Button(d, BUTTON_W, BUTTON_H, "", function() UI:Show(VIEW[d.id]) end)
    d.open:SetPoint("RIGHT", d.close, "LEFT", -8, 0)
    d.open:SetStyle("quiet")
    d.act = Kit.Button(d, BUTTON_W, BUTTON_H, "", function() s:DrawerAction() end)
    d.act:SetPoint("RIGHT", d.open, "LEFT", -8, 0)

    local bodyY, bodyH = -58, H - 58 - 12
    local innerW = W - 28

    -- the Garden: one tile per plot
    d.plots = {}
    local tw = math.floor((innerW - (D.MAX_PLOTS - 1) * 4) / D.MAX_PLOTS)
    for i = 1, D.MAX_PLOTS do
        local t = CreateFrame("Button", nil, d)
        t:SetSize(tw, bodyH)
        t:SetPoint("TOPLEFT", 14 + (i - 1) * (tw + 4), bodyY)
        t.surface, t.outline = Kit.Rounded(t, 10, 1, 1, 1, 0.045, 0.06)
        t.icon = t:CreateTexture(nil, "ARTWORK")
        t.icon:SetSize(24, 24)
        t.icon:SetPoint("TOP", 0, -7)
        t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        t.name = Kit.Text(t, 9, C.text, "CENTER")         -- a long herb name gets a smaller letter
        t.name:SetPoint("TOP", 0, -34)
        t.name:SetWidth(tw - 2)
        t.name:SetWordWrap(false)
        t.state = Kit.Text(t, 10, C.textSoft, "CENTER")
        t.state:SetPoint("BOTTOM", 0, 11)
        t.state:SetWidth(tw - 8)
        t.state:SetWordWrap(false)
        t.bar = Kit.Bar(t, tw - 20, 3)
        t.bar:SetPoint("BOTTOM", 0, 6)
        t:SetScript("OnClick", function() Kit.ClickSound(); s:DrawerPlot(i) end)
        t:SetScript("OnEnter", function(self) self.surface:SetColor(1, 1, 1, 0.09) end)
        t:SetScript("OnLeave", function(self) self.surface:SetColor(1, 1, 1, 0.045) end)
        d.plots[i] = t
    end

    -- the Mine and the Pond: what is stored, how fast it comes, who works there
    d.stock = Kit.Text(d, 13, C.text)
    d.stock:SetPoint("TOPLEFT", 14, bodyY - 6)
    d.stock:SetWidth(innerW)
    d.stock:SetWordWrap(false)
    d.stockBar = Kit.Bar(d, innerW, 6)
    d.stockBar:SetPoint("TOPLEFT", 14, bodyY - 28)
    d.rate = Kit.Text(d, 11, C.textSoft)
    d.rate:SetPoint("TOPLEFT", 14, bodyY - 44)
    d.rate:SetWidth(innerW)
    d.rate:SetWordWrap(false)

    -- the Barn: each of its spaces
    d.spaces = {}
    local cols = 4
    local sw = math.floor((innerW - (cols - 1) * 16) / cols)
    for k = 1, SPACES_SHOWN do
        local sp = {}
        local x = 14 + ((k - 1) % cols) * (sw + 16)
        local y = bodyY - 4 - math.floor((k - 1) / cols) * 36
        sp.name = Kit.Text(d, 11, C.text)
        sp.name:SetPoint("TOPLEFT", x, y)
        sp.name:SetWidth(sw - 70)
        sp.name:SetWordWrap(false)
        sp.n = Kit.Text(d, 10, C.textSoft, "RIGHT")
        sp.n:SetPoint("TOPRIGHT", d, "TOPLEFT", x + sw, y - 1)
        sp.n:SetWidth(70)
        sp.bar = Kit.Bar(d, sw, 4)
        sp.bar:SetPoint("TOPLEFT", x, y - 18)
        d.spaces[k] = sp
    end

    d:Hide()
    s.drawer = d

    function s:OpenDrawer(id)
        if d.id == id and d:IsShown() then return self:CloseDrawer() end
        d.id = id
        UI.drawer = id
        self:Layout()
        Kit.FadeIn(d, 0.14)
        UI:Refresh()
    end

    function s:CloseDrawer()
        d.id = nil
        UI.drawer = nil
        self:Layout()
        UI:Refresh()
    end

    -- with the drawer open the map goes to the top of the screen; the two sentences and the button wait under it
    function s:Layout()
        local open = d.id ~= nil
        d:SetShown(open)
        self.map:ClearAllPoints()
        self.map:SetPoint("TOPLEFT", 0, open and 0 or -66)
        self.head:SetShown(not open)
        self.sub:SetShown(not open)
        self.primary:SetShown(not open)
        self.detail:SetShown(not open)
    end

    function s:DrawerPlot(i)
        local status = KH.Farm:Status(i)
        if status == "ready" then
            local n, why = KH.Farm:Harvest(i)
            if n > 0 then Kit.Float(d.plots[i].icon, "+" .. n, C.accentBright, 1, 14) end
            if why then Notice(n > 0 and T("harvestedPart", n) or Reason(why)) end
        elseif status == "empty" then
            local ok, why = KH.Farm:Plant(i, KH.db.selected)
            if not ok then Notice(Reason(why)) end
        else
            return
        end
        UI:Refresh()
    end

    function s:DrawerAction()
        if d.action == "harvest" then
            local n, why = KH.Farm:HarvestAll()
            if n > 0 then Notice(T(why and "harvestedPart" or "harvestedN", n)) elseif why then Notice(Reason(why)) end
        elseif d.action == "plant" then
            local n, why = KH.Farm:PlantAll(KH.db.selected)
            if n > 0 then Notice(T("plantedN", n)) elseif why then Notice(Reason(why)) end
        elseif d.action == "barn" then
            UI:Show("barn")
            return
        end
        UI:Refresh()
    end

    local function ShowOnly(kind)
        for _, t in ipairs(d.plots) do t:SetShown(kind == "garden" and t.used) end
        d.stock:SetShown(kind == "make")
        d.stockBar:SetShown(kind == "make")
        d.rate:SetShown(kind == "make")
        for _, sp in ipairs(d.spaces) do
            local on = kind == "barn" and sp.used
            sp.name:SetShown(on); sp.n:SetShown(on); sp.bar:SetShown(on)
        end
    end

    function s:PaintDrawer()
        local id = d.id
        if not id then return end
        if V:Level(id) == 0 then return self:CloseDrawer() end
        local db = KH.db
        local level = V:Level(id)
        d.art:SetTexture(BuildingArt(id))
        Kit.Fit(d.title, T("nameLevelLong", BuildingName(id), level), W - 62 - 2 * (BUTTON_W + 8) - 26 - 30, 11)
        d.open:SetLabel(T("drawerOpen"))
        d.action = nil
        local sub = ""
        if id == "garden" then
            local ready, empty = 0, 0
            for i, t in ipairs(d.plots) do
                t.used = i <= db.nplots
                if t.used then
                    local status, part, left = KH.Farm:Status(i)
                    local plot = db.plots[i]
                    t.bar:SetShown(status == "growing")
                    t.outline:SetColor(status == "ready" and C.accent[1] or 1, status == "ready" and C.accent[2] or 1,
                        status == "ready" and C.accent[3] or 1, status == "ready" and 0.6 or 0.06)
                    if status == "empty" then
                        empty = empty + 1
                        SetIcon(t.icon, db.selected)
                        t.icon:SetAlpha(0.35)
                        t.name:SetText(T("drawerEmpty"))
                        Kit.Paint(t.name, C.textMuted)
                        t.state:SetText(T("drawerPlant"))
                        Kit.Paint(t.state, C.textSoft)
                    else
                        SetIcon(t.icon, plot.plant)
                        t.icon:SetAlpha(1)
                        Kit.Fit(t.name, D.Name(plot.plant), tw - 2, 7)
                        Kit.Paint(t.name, C.text)
                        if status == "ready" then
                            ready = ready + 1
                            t.state:SetText(T("harvest"))
                            Kit.Paint(t.state, C.accentBright)
                        else
                            t.state:SetText(KH.Duration(left))
                            Kit.Paint(t.state, C.textSoft)
                            t.bar:Glide(part)
                        end
                    end
                end
            end
            sub = T("drawerGarden", db.nplots, ready, D.Name(db.selected))
            if ready > 0 then d.action, d.act.label_ = "harvest", T("harvestAll")
            elseif empty > 0 then d.action, d.act.label_ = "plant", T("plantAll") end
            ShowOnly("garden")
        elseif id == "mine" or id == "pond" then
            local good = V.MAKES[id]
            local have, cap = V:Good(good), V:BarnCap()
            d.stock:SetText(T("goodStored", have, cap, T("good_" .. good)))
            d.stockBar:Glide(have / math.max(1, cap), have >= cap and C.gold or C.accent)
            local fid = KH.Inn:Worker(id)
            local rate = KH.Decimal("%.1f", V:Rate(id))
            Kit.Fit(d.rate, fid and T("drawerRateWorker", rate, T("fol_" .. fid)) or T("drawerRate", rate), innerW, 9)
            sub = have >= cap and T("drawerFull") or T("drawerFillsIn", KH.Duration(math.ceil((cap - have) / math.max(0.01, V:Rate(id)) * 3600)))
            d.action, d.act.label_ = "barn", T("openBarn")
            ShowOnly("make")
        elseif id == "barn" then
            local cap = V:BarnCap()
            local k = 0
            for _, space in ipairs(V.SPACES) do
                local up = (space ~= "ore" or V:Level("mine") > 0) and (space ~= "fish" or V:Level("pond") > 0)
                if up and k < SPACES_SHOWN then
                    k = k + 1
                    local sp = d.spaces[k]
                    local n = V:Space(space)
                    sp.used = true
                    sp.name:SetText(T("space_" .. space))
                    sp.n:SetText(T("orderHaveShort", n, cap))
                    sp.bar:Glide(n / math.max(1, cap), n >= cap and C.gold or C.accent)
                end
            end
            for j = k + 1, SPACES_SHOWN do d.spaces[j].used = false end
            sub = T("barnFill", math.floor(V:Fill() * 100 + 0.5))
            ShowOnly("barn")
        end
        Kit.Fit(d.sub, sub, W - 62 - 2 * (BUTTON_W + 8) - 26 - 30, 9)
        d.act:SetShown(d.action ~= nil)
        if d.action then
            d.act:SetLabel(d.act.label_)
            d.act:SetStyle(d.action == "barn" and "quiet" or "primary")
        end
    end
end
