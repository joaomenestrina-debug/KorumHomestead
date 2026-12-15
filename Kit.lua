--[[
    Korum Homestead - visual kit

    The addon's own copy of the Korum look, pared down to what a quiet window needs: dark translucent surfaces with
    rounded corners, one accent colour (the Korum turquoise), text in three greys, pill buttons, thin progress bars,
    a dotted progress ring, and short animations (fades, bars that fill, numbers that float away).

    The textures (Media\Icons\*.tga) are white on transparent and take their colour here.
    Everything is drawn with plain frames and textures; the animations run from one OnUpdate, no AnimationGroup.
]]

local addonName, KH = ...
local Kit = {}
KH.Kit = Kit

Kit.COLORS = {
    accent = {0.25, 0.85, 0.80},
    accentBright = {0.45, 0.96, 0.91},
    onAccent = {0.02, 0.12, 0.12},      -- text over a filled accent button
    bg = {0.040, 0.052, 0.062},
    text = {0.96, 0.96, 0.98},
    textSoft = {0.66, 0.68, 0.72},
    textMuted = {0.58, 0.60, 0.65},     -- 4.5:1 or more over the cards (WCAG 1.4.3): it says why something waits
    textFaint = {0.42, 0.44, 0.48},     -- locked and decorative only
    gold = {1.00, 0.82, 0.30},
}
local C = Kit.COLORS

Kit.ICON_DIR = "Interface\\AddOns\\KorumHomestead\\Media\\Icons\\"
Kit.LOGO = "Interface\\AddOns\\KorumHomestead\\Media\\logo"
local function Icon(name) return Kit.ICON_DIR .. name end
Kit.Icon = Icon

local function Clamp(v, lo, hi)
    v = tonumber(v) or lo
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function Kit.Font()
    if not Kit.font then
        local f = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
        Kit.font = f or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    end
    return Kit.font
end

function Kit.Text(parent, size, color, justify, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(Kit.Font(), size or 11, "")
    local c = color or C.text
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetJustifyH(justify or "LEFT")
    fs.size = size or 11
    return fs
end

function Kit.Paint(fs, color)
    fs:SetTextColor(color[1], color[2], color[3])
end

-- the width of a text on screen; a guess by the letters when the client does not tell
function Kit.TextWidth(fs, text)
    local w = fs.GetStringWidth and fs:GetStringWidth()
    if type(w) ~= "number" or w <= 0 then w = #(text or "") * (fs.size or 11) * 0.56 end
    return math.ceil(w)
end

-- A text in a place of a known width: when it does not fit, the letter gets smaller (down to `min`) instead of the text
-- being cut or leaving its place. The width is measured on a ruler without a width, which every client answers.
local ruler
function Kit.Fit(fs, text, width, min)
    width = width or fs.fit
    local size = fs.size or 11
    if width and text and text ~= "" then
        if not ruler then
            ruler = UIParent:CreateFontString(nil, "BACKGROUND")
            ruler:Hide()
        end
        while size > (min or 8) do
            ruler:SetFont(Kit.Font(), size, "")
            ruler:SetText(text)
            if Kit.TextWidth(ruler, text) <= width then break end
            size = size - 1
        end
    end
    if fs.shown ~= size then
        fs:SetFont(Kit.Font(), size, "")
        fs.shown = size
    end
    fs:SetText(text or "")
end

local function ClickSound()
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
        pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
end
Kit.ClickSound = ClickSound

-- ----------------------------------------------------------------------------
-- Animations: Kit.Animate(seconds, step(0..1), done). One hidden frame drives them all.
-- ----------------------------------------------------------------------------
local anims = {}
local driver = CreateFrame("Frame")
driver:Hide()

local function Ease(p) return 1 - (1 - p) * (1 - p) end

function Kit.Step(elapsed)
    elapsed = tonumber(elapsed) or 0
    for i = #anims, 1, -1 do
        local a = anims[i]
        if a.cancelled then
            table.remove(anims, i)
        else
            a.t = a.t + elapsed
            local p = a.d > 0 and math.min(1, a.t / a.d) or 1
            local ok = pcall(a.step, a.linear and p or Ease(p))
            if p >= 1 or not ok then
                table.remove(anims, i)
                if a.done then pcall(a.done) end
            end
        end
    end
    if #anims == 0 then driver:Hide() end
end
driver:SetScript("OnUpdate", function(_, elapsed) Kit.Step(elapsed) end)

function Kit.Animate(duration, step, done, linear)
    local a = {t = 0, d = duration or 0.2, step = step, done = done, linear = linear}
    anims[#anims + 1] = a
    pcall(step, 0)
    driver:Show()
    return a
end

function Kit.FadeIn(frame, duration)
    frame:SetAlpha(0)
    return Kit.Animate(duration or 0.18, function(p) frame:SetAlpha(p) end, function() frame:SetAlpha(1) end)
end

-- ----------------------------------------------------------------------------
-- Slices: a rounded frame from a 64x64 texture, a pill from a 64x32 one
-- ----------------------------------------------------------------------------
function Kit.NineSlice(parent, path, corner, layer, sublevel)
    local slice = {parts = {}, corner = corner or 8}
    local t = 0.25
    local coords = {
        {0, t, 0, t}, {t, 1 - t, 0, t}, {1 - t, 1, 0, t},
        {0, t, t, 1 - t}, {t, 1 - t, t, 1 - t}, {1 - t, 1, t, 1 - t},
        {0, t, 1 - t, 1}, {t, 1 - t, 1 - t, 1}, {1 - t, 1, 1 - t, 1},
    }
    for i = 1, 9 do
        local tex = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
        tex:SetTexture(path)
        tex:SetTexCoord(coords[i][1], coords[i][2], coords[i][3], coords[i][4])
        slice.parts[i] = tex
    end
    local p = slice.parts
    p[1]:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    p[3]:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    p[7]:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    p[9]:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
    p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
    p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
    p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT"); p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
    p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")
    for _, i in ipairs({1, 3, 7, 9}) do p[i]:SetSize(slice.corner, slice.corner) end

    function slice:SetColor(r, g, b, a)
        for _, tex in ipairs(self.parts) do tex:SetVertexColor(r, g, b, a or 1) end
    end
    function slice:SetShown(shown)
        for _, tex in ipairs(self.parts) do tex:SetShown(shown and true or false) end
    end
    return slice
end

function Kit.ThreeSlice(owner, path, layer, sublevel)
    local slice = {}
    local function Part(l, r)
        local tex = owner:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
        tex:SetTexture(path)
        tex:SetTexCoord(l, r, 0, 1)
        return tex
    end
    slice.left, slice.mid, slice.right = Part(0, 0.25), Part(0.25, 0.75), Part(0.75, 1)
    slice.parts = {slice.left, slice.mid, slice.right}
    slice.left:SetPoint("TOPRIGHT", slice.mid, "TOPLEFT")
    slice.left:SetPoint("BOTTOMRIGHT", slice.mid, "BOTTOMLEFT")
    slice.right:SetPoint("TOPLEFT", slice.mid, "TOPRIGHT")
    slice.right:SetPoint("BOTTOMLEFT", slice.mid, "BOTTOMRIGHT")
    function slice:SetCapWidth(w)
        self.left:SetWidth(w)
        self.right:SetWidth(w)
    end
    function slice:SetColor(r, g, b, a)
        for _, tex in ipairs(self.parts) do tex:SetVertexColor(r, g, b, a or 1) end
    end
    function slice:SetShown(shown)
        for _, tex in ipairs(self.parts) do tex:SetShown(shown and true or false) end
    end
    return slice
end

-- a rounded surface, with an optional hairline outline
function Kit.Rounded(frame, corner, r, g, b, a, outlineAlpha, sublevel)
    local surface = Kit.NineSlice(frame, Icon("card"), corner or 10, "BACKGROUND", sublevel or 0)
    surface:SetColor(r, g, b, a)
    local outline
    if outlineAlpha then
        outline = Kit.NineSlice(frame, Icon("border"), corner or 10, "BORDER", sublevel or 0)
        outline:SetColor(1, 1, 1, outlineAlpha)
    end
    return surface, outline
end

local function PillIn(frame, height, layer, sublevel, inset)
    local pill = Kit.ThreeSlice(frame, Icon("pill"), layer or "BACKGROUND", sublevel or 0)
    inset = inset or 0
    local cap = (height - inset * 2) / 2
    pill.mid:SetPoint("TOPLEFT", frame, "TOPLEFT", cap + inset, -inset)
    pill.mid:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -cap - inset, inset)
    pill:SetCapWidth(cap)
    return pill
end
Kit.PillIn = PillIn

function Kit.Hairline(parent, alpha)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetColorTexture(1, 1, 1, alpha or 0.06)
    return line
end

-- a square icon shown as a circle, when the client has masks
function Kit.RoundMask(owner, texture)
    if not owner.CreateMaskTexture or not texture.AddMaskTexture then return end
    pcall(function()
        local mask = owner:CreateMaskTexture()
        if not mask then return end
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(texture)
        texture:AddMaskTexture(mask)
    end)
end

-- ----------------------------------------------------------------------------
-- Controls
-- ----------------------------------------------------------------------------

-- A pill button. style "primary" is the filled accent one (one per screen); the others are quiet.
function Kit.Button(parent, width, height, text, onClick)
    height = height or 28
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height)
    btn.pill = PillIn(btn, height, "BACKGROUND")
    btn.label = Kit.Text(btn, height >= 32 and 12 or 11, C.text, "CENTER")
    btn.label:SetPoint("CENTER")
    btn.label:SetText(text or "")
    btn.enabledState = true
    btn.style = "quiet"
    local function Paint()
        local hover = btn.hover
        if not btn.enabledState then
            btn.pill:SetColor(1, 1, 1, 0.04)
            Kit.Paint(btn.label, C.textMuted)            -- off, but its reason ("3 missing") still reads
        elseif btn.style == "primary" then
            local c = hover and C.accentBright or C.accent
            btn.pill:SetColor(c[1], c[2], c[3], 1)
            Kit.Paint(btn.label, C.onAccent)
        else
            btn.pill:SetColor(1, 1, 1, hover and 0.16 or 0.08)
            Kit.Paint(btn.label, C.text)
        end
    end
    function btn:SetLabel(t) Kit.Fit(self.label, t, width - 14) end        -- a label never leaves its button
    function btn:SetStyle(style) self.style = style; Paint() end
    function btn:SetEnabledState(on)
        self.enabledState = on and true or false
        Paint()
    end
    function btn:SetOnClick(fn) onClick = fn end
    btn:SetScript("OnEnter", function() btn.hover = true; Paint() end)
    btn:SetScript("OnLeave", function() btn.hover = false; Paint() end)
    btn:SetScript("OnClick", function()
        if not btn.enabledState then return end
        ClickSound()
        if onClick then onClick() end
    end)
    Paint()
    return btn
end

-- A switch with its sentence and a quieter line of explanation
function Kit.Toggle(parent, y, width, getValue, setValue, pitch)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 44)
    row:SetPoint("TOPLEFT", 0, y)
    row.label = Kit.Text(row, 12, C.text)
    row.label:SetPoint("TOPLEFT", 0, -6)
    row.label:SetWidth(width - 70)
    row.desc = Kit.Text(row, 10, C.textMuted)
    row.desc:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -4)
    row.desc:SetWidth(width - 70)

    local track = CreateFrame("Frame", nil, row)
    track:SetSize(42, 24)
    track:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    track.pill = PillIn(track, 24, "BACKGROUND")
    local knob = track:CreateTexture(nil, "ARTWORK")
    knob:SetTexture(Icon("dot"))
    knob:SetSize(24, 24)
    local at

    local function Place(x)
        at = x
        knob:ClearAllPoints()
        knob:SetPoint("CENTER", track, "LEFT", 12 + 18 * x, 0)
    end
    function row:Sync(animated)
        local on = getValue() and true or false
        self.on = on
        if on then
            track.pill:SetColor(C.accent[1], C.accent[2], C.accent[3], self.hover and 1 or 0.9)
        else
            track.pill:SetColor(1, 1, 1, self.hover and 0.2 or 0.12)
        end
        local target = on and 1 or 0
        if self.anim then self.anim.cancelled = true; self.anim = nil end
        if animated and at and at ~= target then
            local from = at
            self.anim = Kit.Animate(0.14, function(p) Place(from + (target - from) * p) end, function() Place(target) end)
        else
            Place(target)
        end
    end
    row:SetScript("OnEnter", function() row.hover = true; row:Sync() end)
    row:SetScript("OnLeave", function() row.hover = false; row:Sync() end)
    row:SetScript("OnClick", function()
        setValue(not getValue())
        row:Sync(true)
        ClickSound()
    end)
    row:Sync()
    return row, y - (pitch or 56)
end

-- A choice among a few, side by side in one track
function Kit.Segmented(parent, width, options, getValue, setValue)
    local seg = CreateFrame("Frame", nil, parent)
    seg:SetSize(width, 30)
    seg.track = PillIn(seg, 30, "BACKGROUND")
    seg.track:SetColor(1, 1, 1, 0.06)
    seg.buttons = {}
    local w = math.floor(width / #options)
    for i, opt in ipairs(options) do
        local b = CreateFrame("Button", nil, seg)
        b:SetSize(w, 30)
        b:SetPoint("LEFT", (i - 1) * w, 0)
        b.pill = PillIn(b, 30, "BORDER", 0, 3)
        b.label = Kit.Text(b, 11, C.textSoft, "CENTER")
        b.label:SetPoint("CENTER")
        b.label:SetText(opt.label)
        b.value = opt.value
        b:SetScript("OnEnter", function() b.hover = true; seg:Sync() end)
        b:SetScript("OnLeave", function() b.hover = false; seg:Sync() end)
        b:SetScript("OnClick", function()
            setValue(opt.value)
            seg:Sync()
            ClickSound()
        end)
        seg.buttons[i] = b
    end
    function seg:Sync()
        local cur = getValue()
        for _, b in ipairs(self.buttons) do
            local chosen = b.value == cur
            b.pill:SetColor(1, 1, 1, chosen and 0.16 or (b.hover and 0.05 or 0))
            Kit.Paint(b.label, chosen and C.text or C.textSoft)
        end
    end
    seg:Sync()
    return seg
end

-- ----------------------------------------------------------------------------
-- Progress
-- ----------------------------------------------------------------------------

-- A thin bar. bar:Set(fraction) at once, bar:Glide(fraction) filling smoothly.
function Kit.Bar(parent, width, height)
    height = height or 4
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, height)
    bar.track = PillIn(bar, height, "BACKGROUND")
    bar.track:SetColor(1, 1, 1, 0.09)
    bar.fill = CreateFrame("Frame", nil, bar)
    bar.fill:SetHeight(height)
    bar.fill:SetPoint("LEFT", bar, "LEFT", 0, 0)
    bar.fill.pill = PillIn(bar.fill, height, "ARTWORK")
    bar.color = C.accent
    local function Apply(frac)
        bar.value = frac
        if frac <= 0 then bar.fill:Hide() return end
        bar.fill:Show()
        bar.fill:SetWidth(math.max(height, width * frac))
        bar.fill.pill:SetColor(bar.color[1], bar.color[2], bar.color[3], 1)
    end
    function bar:Set(frac, color)
        if self.anim then self.anim.cancelled = true; self.anim = nil end
        self.color = color or self.color
        self.target = Clamp(frac, 0, 1)
        Apply(self.target)
    end
    function bar:Glide(frac, color)
        frac = Clamp(frac, 0, 1)
        if self.value == nil then return self:Set(frac, color) end
        self.color = color or self.color
        if math.abs(frac - (self.target or self.value)) < 0.0005 then return end
        local from = self.value
        if frac < from then from = 0 end       -- a new level: it fills again from the start
        self.target = frac
        if self.anim then self.anim.cancelled = true end
        self.anim = Kit.Animate(0.4, function(p) Apply(from + (frac - from) * p) end, function() self.anim = nil; Apply(frac) end)
    end
    return bar
end

-- A ring of small dots that light up clockwise from the top: ring:Set(fraction)
function Kit.Ring(parent, radius, count, dotSize)
    local ring = CreateFrame("Frame", nil, parent)
    ring:SetSize(radius * 2, radius * 2)
    ring.dots = {}
    for i = 1, count do
        local angle = math.pi / 2 - 2 * math.pi * (i - 1) / count
        local dot = ring:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(Icon("dot"))
        dot:SetSize(dotSize or 4, dotSize or 4)
        dot:SetPoint("CENTER", ring, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
        ring.dots[i] = dot
    end
    function ring:Set(frac, color, trackAlpha)
        frac = Clamp(frac, 0, 1)
        color = color or C.accent
        local lit = math.floor(frac * count + 0.5)
        if frac > 0 and lit < 1 then lit = 1 end
        if frac < 1 and lit >= count then lit = count - 1 end
        self.lit = lit
        for i, dot in ipairs(self.dots) do
            if i <= lit then
                dot:SetVertexColor(color[1], color[2], color[3], 1)
            else
                dot:SetVertexColor(1, 1, 1, trackAlpha or 0.10)
            end
        end
    end
    ring:Set(0)
    return ring
end

-- ----------------------------------------------------------------------------
-- A number that floats away from where something happened: Kit.Float(anchor, "+3")
-- direction 1 rises above the anchor, -1 sinks below it
-- ----------------------------------------------------------------------------
local floatHost, floatPool
function Kit.Float(anchor, text, color, direction, size)
    if not anchor then return end
    if not floatHost then
        floatHost = CreateFrame("Frame", nil, UIParent)
        floatHost:SetFrameStrata("TOOLTIP")
        floatHost:SetSize(1, 1)
        floatHost:SetPoint("CENTER")
        floatPool = {}
    end
    local fs = table.remove(floatPool)
    if not fs then
        fs = floatHost:CreateFontString(nil, "OVERLAY")
        fs:SetJustifyH("CENTER")
    end
    fs:SetFont(Kit.Font(), size or 14, "OUTLINE")
    color = color or C.accentBright
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetText(text)
    fs:Show()
    direction = direction or 1
    Kit.Animate(1.0, function(p)
        fs:ClearAllPoints()
        if direction > 0 then
            fs:SetPoint("BOTTOM", anchor, "TOP", 0, -6 + 26 * p)
        else
            fs:SetPoint("TOP", anchor, "BOTTOM", 0, -2 - 20 * p)
        end
        fs:SetAlpha(p < 0.6 and 1 or (1 - (p - 0.6) / 0.4))
    end, function()
        fs:Hide()
        floatPool[#floatPool + 1] = fs
    end)
    return fs
end

-- ----------------------------------------------------------------------------
-- The window (2.4): the side menu on the left, a quiet header and one content area on the right (no scrolling)
-- spec: name, width, height, title, logo, rail (its width), onSelect(id), closeTip()
-- Whoever builds the window fills the menu (win.rail, Kit.RailItem) and hangs what it wants on the header (win.header,
-- win.close). win:Select(id) opens a screen.
-- ----------------------------------------------------------------------------
Kit.PAD = 28
Kit.HEADER_H = 56
Kit.RAIL_INSET = 8                      -- the menu is a panel of its own, inside the window
Kit.RAIL_ITEM_H = 30

-- One line of the menu: the icon of the place, its name and, on the right, a count or a dot (what waits there)
-- item:SetIcon(on, off), item:SetLabel(text), item:SetBadge(n | true | nil), item:SetActive(bool), item:SetLocked(bool)
function Kit.RailItem(parent, width, onClick)
    local item = CreateFrame("Button", nil, parent)
    item:SetSize(width, Kit.RAIL_ITEM_H)
    item.pill = PillIn(item, Kit.RAIL_ITEM_H, "BACKGROUND")
    item.icon = item:CreateTexture(nil, "ARTWORK")
    item.icon:SetSize(22, 22)
    item.icon:SetPoint("LEFT", 8, 0)
    item.label = Kit.Text(item, 13, C.textSoft)
    item.label:SetPoint("LEFT", item.icon, "RIGHT", 9, 0)
    item.badge = CreateFrame("Frame", nil, item)
    item.badge:SetSize(22, 16)
    item.badge:SetPoint("RIGHT", -8, 0)
    item.badge.pill = PillIn(item.badge, 16, "ARTWORK")
    item.badge.text = Kit.Text(item.badge, 10, C.onAccent, "CENTER", "OVERLAY")
    item.badge.text:SetPoint("CENTER", 0, 0)
    item.badge:Hide()
    local function Paint()
        local on = item.active
        if on then item.pill:SetColor(C.accent[1], C.accent[2], C.accent[3], 0.16)
        else item.pill:SetColor(1, 1, 1, item.hover and 0.06 or 0) end
        Kit.Paint(item.label, on and C.text or (item.locked and C.textFaint or ((item.hover and C.text) or C.textSoft)))
        item.icon:SetTexture((on or item.hover) and item.iconOn or item.iconOff)
        item.icon:SetAlpha(item.locked and 0.45 or 1)
    end
    function item:SetIcon(on, off) self.iconOn, self.iconOff = on, off or on; Paint() end
    function item:SetLabel(text) Kit.Fit(self.label, text, width - 8 - 22 - 9 - 34) end
    function item:SetActive(on) self.active = on and true or false; Paint() end
    function item:SetLocked(on) self.locked = on and true or false; Paint() end
    function item:SetBadge(n)
        if not n or n == 0 or n == false then self.badge:Hide(); return end
        local text = n == true and "" or (n > 99 and "99+" or tostring(n))
        self.badge.text:SetText(text)
        local w = n == true and 8 or math.max(20, Kit.TextWidth(self.badge.text, text) + 12)
        self.badge:SetSize(w, n == true and 8 or 16)
        self.badge.pill:SetCapWidth((n == true and 8 or 16) / 2)
        self.badge.pill.mid:SetPoint("TOPLEFT", self.badge, "TOPLEFT", (n == true and 8 or 16) / 2, 0)
        self.badge.pill.mid:SetPoint("BOTTOMRIGHT", self.badge, "BOTTOMRIGHT", -(n == true and 8 or 16) / 2, 0)
        self.badge.pill:SetColor(C.accent[1], C.accent[2], C.accent[3], 1)
        self.badge:Show()
    end
    item:SetScript("OnEnter", function(self) self.hover = true; Paint(); if self.onEnter then self.onEnter(self) end end)
    item:SetScript("OnLeave", function(self) self.hover = false; Paint(); if GameTooltip then GameTooltip:Hide() end end)
    item:SetScript("OnClick", function() ClickSound(); if onClick then onClick() end end)
    Paint()
    return item
end

-- the small title of a group of the menu ("Production", "Trade")
function Kit.RailHeading(parent, width)
    local fs = Kit.Text(parent, 10, C.textMuted)
    fs:SetWidth(width - 16)
    fs:SetWordWrap(false)
    return fs
end

function Kit.Window(spec)
    local win = {spec = spec}
    local screenH = UIParent.GetHeight and UIParent:GetHeight()
    local height = math.floor(math.min(spec.height, (tonumber(screenH) or 768) - 40))
    local f = CreateFrame("Frame", spec.name, UIParent)
    f:SetSize(spec.width, height)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(100)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f:SetScript("OnShow", function(self) Kit.FadeIn(self, 0.16) end)
    f:Hide()
    win.frame = f
    win.height = height

    Kit.Rounded(f, 14, C.bg[1], C.bg[2], C.bg[3], 1, 0.09)          -- opaque: the alert of the icon behind it does not show through
    local shadow = CreateFrame("Frame", nil, f)
    shadow:SetPoint("TOPLEFT", f, "TOPLEFT", -20, 20)
    shadow:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 20, -20)
    shadow:SetFrameLevel(math.max(0, (f:GetFrameLevel() or 1) - 1))
    shadow:EnableMouse(false)
    Kit.NineSlice(shadow, Icon("shadow"), 34, "BACKGROUND", -8):SetColor(0, 0, 0, 0.55)
    if UISpecialFrames and spec.name then table.insert(UISpecialFrames, spec.name) end

    -- the menu: a panel down the left side, the name of the addon at its top
    local railW = spec.rail
    local rail = CreateFrame("Frame", nil, f)
    rail:SetPoint("TOPLEFT", Kit.RAIL_INSET, -Kit.RAIL_INSET)
    rail:SetPoint("BOTTOMLEFT", Kit.RAIL_INSET, Kit.RAIL_INSET)
    rail:SetWidth(railW)
    Kit.Rounded(rail, 10, 1, 1, 1, 0.035)
    win.rail = rail
    win.railWidth = railW
    local logo = rail:CreateTexture(nil, "ARTWORK")
    logo:SetSize(24, 24)
    logo:SetPoint("TOPLEFT", 14, -18)
    logo:SetTexture(spec.logo)
    local title = Kit.Text(rail, 14, C.text)
    title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
    title:SetWidth(railW - 14 - 24 - 8 - 8)
    title:SetWordWrap(false)
    Kit.Fit(title, spec.title or "", railW - 14 - 24 - 8 - 8, 11)      -- the name never leaves its panel
    win.title = title
    local left = Kit.RAIL_INSET + railW

    -- header: whoever builds the window hangs what it wants on it (win.header, win.close)
    local header = CreateFrame("Frame", nil, f)
    header:SetHeight(Kit.HEADER_H)
    header:SetPoint("TOPLEFT", left + 24, 0)
    header:SetPoint("TOPRIGHT", -Kit.PAD, 0)
    win.header = header

    local close = CreateFrame("Button", nil, header)
    close:SetSize(26, 26)
    close:SetPoint("RIGHT", 6, -4)
    close.bg = close:CreateTexture(nil, "BACKGROUND")
    close.bg:SetAllPoints()
    close.bg:SetTexture(Icon("dot"))
    close.bg:SetVertexColor(1, 1, 1, 0.06)
    close.lines = {}
    for i, rot in ipairs({45, -45}) do
        local l = close:CreateTexture(nil, "ARTWORK")
        l:SetSize(11, 1.5)
        l:SetPoint("CENTER")
        l:SetColorTexture(1, 1, 1, 1)
        l:SetVertexColor(C.textSoft[1], C.textSoft[2], C.textSoft[3])
        if l.SetRotation then l:SetRotation(math.rad(rot)) end
        close.lines[i] = l
    end
    close:SetScript("OnEnter", function(self)
        self.bg:SetVertexColor(1, 1, 1, 0.16)
        for _, l in ipairs(self.lines) do l:SetVertexColor(1, 1, 1) end
        if spec.closeTip and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
            GameTooltip:AddLine(spec.closeTip(), 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    close:SetScript("OnLeave", function(self)
        self.bg:SetVertexColor(1, 1, 1, 0.06)
        for _, l in ipairs(self.lines) do l:SetVertexColor(C.textSoft[1], C.textSoft[2], C.textSoft[3]) end
        if GameTooltip then GameTooltip:Hide() end
    end)
    close:SetScript("OnClick", function() f:Hide() end)
    win.close = close

    -- a quiet line on the left of the header: what just happened, or why something could not be done. It fades by itself.
    local notice = Kit.Text(header, 11, C.textSoft, "LEFT")
    notice:SetPoint("LEFT", 0, -4)
    notice:SetAlpha(0)
    win.notice = notice
    function win:Notice(text)
        if self.noticeAnim then self.noticeAnim.cancelled = true; self.noticeAnim = nil end
        if not text or text == "" then
            notice:SetText("")
            return
        end
        -- the room left of the buttons of the header (the window says it): a long line, like a character's, takes two
        -- lines and a smaller letter before it ever runs under them
        local room = self.noticeRoom and self.noticeRoom()
        if room and room > 40 then
            notice:SetWidth(room)
            notice:SetWordWrap(true)
            Kit.Fit(notice, text, room * 2 - 24, 9)
        else
            notice:SetText(text)
        end
        self.noticeAnim = Kit.Animate(3.4, function(p)
            if p < 0.06 then notice:SetAlpha(p / 0.06)
            elseif p > 0.8 then notice:SetAlpha(1 - (p - 0.8) / 0.2)
            else notice:SetAlpha(1) end
        end, function() notice:SetAlpha(0); self.noticeAnim = nil end, true)
    end

    -- the strip at the foot (spec.footer: its height), under every screen: the "Now" bar of the window
    local bottom = 22
    if spec.footer then
        local footer = CreateFrame("Frame", nil, f)
        footer:SetPoint("BOTTOMLEFT", left + 24, 14)
        footer:SetPoint("BOTTOMRIGHT", -Kit.PAD, 14)
        footer:SetHeight(spec.footer)
        win.footer = footer
        bottom = 14 + spec.footer + 12
    end

    -- content
    local top = Kit.HEADER_H + 12
    local content = CreateFrame("Frame", nil, f)
    content:SetPoint("TOPLEFT", left + 24, -top)
    content:SetPoint("BOTTOMRIGHT", -Kit.PAD, bottom)
    win.content = content
    win.contentWidth = spec.width - (left + 24) - Kit.PAD
    win.contentHeight = height - top - bottom

    function win:Select(id)
        self.current = id
        if spec.onSelect then spec.onSelect(id) end
    end
    return win
end
