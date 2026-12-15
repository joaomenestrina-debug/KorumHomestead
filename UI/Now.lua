local addonName, KH = ...
local UI = KH.UI
local P = UI.P
local Kit, C, V, T = P.Kit, P.C, P.V, P.T
local GoodTex, BuildingArt, BuildingName, Tip = P.GoodTex, P.BuildingArt, P.BuildingName, P.Tip

-- ----------------------------------------------------------------------------
-- The "Now" bar (2.4, docs/plano-interface-2.4.md): at the foot of every screen, what is running: the Garden, the next
-- group to come back, the queue of the Workshop, the work in the Hall. A click opens the screen of each.
-- ----------------------------------------------------------------------------
local CHIPS, LABEL_W, CHIP_GAP = 4, 64, 8
UI.NOW_H = 46

local function Chip(parent, x, w, h)
    local chip = CreateFrame("Button", nil, parent)
    chip:SetSize(w, h)
    chip:SetPoint("LEFT", x, 0)
    chip.surface, chip.outline = Kit.Rounded(chip, 10, 1, 1, 1, 0.045, 0.06)
    chip.art = chip:CreateTexture(nil, "ARTWORK")
    chip.art:SetSize(26, 26)
    chip.art:SetPoint("LEFT", 7, 0)
    chip.name = Kit.Text(chip, 11, C.text)
    chip.name:SetPoint("TOPLEFT", 40, -7)
    chip.name:SetWidth(w - 40 - 6)
    chip.name:SetWordWrap(false)
    chip.sub = Kit.Text(chip, 10, C.textSoft)
    chip.sub:SetPoint("TOPLEFT", 40, -21)
    chip.sub:SetWidth(w - 40 - 6)
    chip.sub:SetWordWrap(false)
    chip.bar = Kit.Bar(chip, w - 40 - 10, 3)
    chip.bar:SetPoint("BOTTOMLEFT", 40, 7)
    chip:SetScript("OnEnter", function(self) self.surface:SetColor(1, 1, 1, 0.09) end)
    chip:SetScript("OnLeave", function(self) self.surface:SetColor(1, 1, 1, 0.045) end)
    chip:SetScript("OnClick", function(self)
        if not self.go then return end
        Kit.ClickSound()
        UI:Go(UI:NavItem(self.go))
    end)
    return chip
end

function UI:BuildNow()
    local foot = self.win.footer
    if not foot then return end
    local w = self.win.contentWidth
    local bar = {chips = {}}
    bar.label = Kit.Text(foot, 10, C.textMuted)
    bar.label:SetPoint("LEFT", 0, 0)
    bar.label:SetWidth(LABEL_W - 8)
    bar.label:SetWordWrap(false)
    bar.idle = Kit.Text(foot, 11, C.textMuted)
    bar.idle:SetPoint("LEFT", LABEL_W, 0)
    bar.idle:SetWidth(w - LABEL_W)
    local cw = math.floor((w - LABEL_W - (CHIPS - 1) * CHIP_GAP) / CHIPS)
    for i = 1, CHIPS do
        bar.chips[i] = Chip(foot, LABEL_W + (i - 1) * (cw + CHIP_GAP), cw, UI.NOW_H)
    end
    bar.chipW = cw
    self.now = bar
end

-- what is running now, most wanted first: {go, art, name, sub, frac, hot}
local function Running()
    local out = {}
    local db = KH.db
    if V:Level("garden") > 0 then
        local ready, growing, soonest, total = 0, 0, nil, nil
        for i = 1, db.nplots do
            local st, _, left = KH.Farm:Status(i)
            if st == "ready" then ready = ready + 1
            elseif st == "growing" then
                growing = growing + 1
                if not soonest or left < soonest then soonest = left end
            end
        end
        if ready > 0 or growing > 0 then
            out[#out + 1] = {go = "garden", art = BuildingArt("garden"), name = BuildingName("garden"),
                sub = ready > 0 and T(ready == 1 and "nowReadyOne" or "nowReadyMany", ready) or T("nowNext", KH.Duration(soonest or 0)),
                frac = ready / math.max(1, db.nplots), hot = ready > 0}
        end
    end
    local trips = P.Trips()
    if trips[1] then
        local t = trips[1]
        local trip = t.trip
        out[#out + 1] = {go = "inn", art = P.FollowerPortrait(trip.party[1]), name = P.TripName(trip), round = true,
            sub = t.back and T("nowBack") or KH.Duration(t.left),
            frac = math.min(1, math.max(0, (KH.Now() - trip.at) / math.max(1, trip.time))), hot = t.back}
    end
    local jobs = V:Level("workshop") > 0 and KH.Workshop:Jobs() or {}
    if jobs[1] then
        out[#out + 1] = {go = "workshop", art = GoodTex(jobs[1].recipe), icon = true,
            name = T("nowShop", #jobs), sub = KH.Duration(jobs[1].left), frac = jobs[1].progress}
    end
    local work, left, frac = V:Work()
    if work then
        out[#out + 1] = {go = "hall", art = BuildingArt(work.id), name = T("nowWork", BuildingName(work.id), V:Level(work.id) + 1),
            sub = KH.Duration(left), frac = frac}
    end
    return out
end

function UI:PaintNow()
    local bar = self.now
    if not bar or not KH.db then return end
    bar.label:SetText(T("nowH"))
    local list = Running()
    bar.idle:SetText(#list == 0 and T("nowIdle") or "")
    for i, chip in ipairs(bar.chips) do
        local spec = list[i]
        chip:SetShown(spec ~= nil)
        chip.go = spec and spec.go
        if spec then
            chip.art:SetTexture(spec.art)
            chip.art:SetTexCoord(spec.icon and 0.08 or 0, spec.icon and 0.92 or 1, spec.icon and 0.08 or 0, spec.icon and 0.92 or 1)
            Kit.Fit(chip.name, spec.name, bar.chipW - 46, 9)
            chip.sub:SetText(spec.sub)
            Kit.Paint(chip.sub, spec.hot and C.accentBright or C.textSoft)
            chip.bar:Glide(spec.frac or 0, spec.hot and C.accentBright or C.accent)
            chip.outline:SetColor(spec.hot and C.accent[1] or 1, spec.hot and C.accent[2] or 1, spec.hot and C.accent[3] or 1, spec.hot and 0.4 or 0.06)
        end
    end
end
