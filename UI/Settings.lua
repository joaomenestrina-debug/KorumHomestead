local addonName, KH = ...
local UI = KH.UI
local P = UI.P
local Kit, C, D, V, T = P.Kit, P.C, P.D, P.V, P.T
local WIDTH, HEIGHT, WHITE, VDIR = P.WIDTH, P.HEIGHT, P.WHITE, P.VDIR
local Reason, Notice, Screen = P.Reason, P.Notice, P.Screen
local GoodTex, SetIcon = P.GoodTex, P.SetIcon
local Tier, BuildingArt, BuildingName, Tip = P.Tier, P.BuildingArt, P.BuildingName, P.Tip

local function BuildSettings(win)
    local s = Screen(win)
    local W = s.width
    s.langLabel = Kit.Text(s.frame, 11, C.textMuted)
    s.langLabel:SetPoint("TOPLEFT", 0, -72)
    s.lang = Kit.Segmented(s.frame, 380, {
        {value = "auto", label = T("langAuto")}, {value = "enUS", label = "English"}, {value = "ptBR", label = "Português"},
    }, function() return KH.db.lang end, function(v) KH.db.lang = v; UI:Relabel() end)
    s.lang:SetPoint("TOPLEFT", 0, -92)
    -- the screen the window opens on (2.4): the map or "Today"
    s.startLabel = Kit.Text(s.frame, 11, C.textMuted)
    s.startLabel:SetPoint("TOPLEFT", 400, -72)
    s.start = Kit.Segmented(s.frame, 300, {
        {value = "village", label = T("navMap")}, {value = "today", label = T("navToday")},
    }, function() return KH.db.startToday and "today" or "village" end, function(v) KH.db.startToday = v == "today" or nil end)
    s.start:SetPoint("TOPLEFT", 400, -92)
    local y = -132
    local PITCH = 34                     -- nine options and the foot of the screen fit
    s.alerts, y = Kit.Toggle(s.frame, y, W, function() return KH.db.alerts end, function(v) KH.db.alerts = v end, PITCH)
    s.welcome, y = Kit.Toggle(s.frame, y, W, function() return KH.db.welcome end, function(v) KH.db.welcome = v end, PITCH)
    s.minimap, y = Kit.Toggle(s.frame, y, W, function() return not KH.db.minimap.hide end,
        function(v) KH.db.minimap.hide = not v; UI:ApplyMinimap() end, PITCH)
    s.bubble, y = Kit.Toggle(s.frame, y, W, function() return KH.db.bubble.show end,
        function(v) KH.db.bubble.show = v; UI:ApplyBubble() end, PITCH)
    s.label, y = Kit.Toggle(s.frame, y, W, function() return KH.db.bubble.label ~= false end,
        function(v) KH.db.bubble.label = v; UI:UpdateAlert() end, PITCH)
    s.adventure, y = Kit.Toggle(s.frame, y, W, function() return KH.Adventure:On() end,
        function(v) KH.db.adventure = KH.db.adventure or {}; KH.db.adventure.on = v and true or false end, PITCH)
    s.remind, y = Kit.Toggle(s.frame, y, W, function() return (KH.db.adventure or {}).remind ~= false end,
        function(v) KH.db.adventure = KH.db.adventure or {}; KH.db.adventure.remind = v and true or false end, PITCH)
    s.mayor, y = Kit.Toggle(s.frame, y, W, function() return KH.db.mayor ~= false end, function(v) KH.db.mayor = v and true or false end, PITCH)
    -- the compact window (2.4): turned on, it takes the place of this one at once
    s.compact, y = Kit.Toggle(s.frame, y, W, function() return KH.db.compact and true or false end, function(v)
        KH.db.compact = v or nil
        if v then UI:ShowCompact("more") end
    end, PITCH)
    s.about = Kit.Text(s.frame, 10, C.textMuted)
    s.about:SetPoint("BOTTOMLEFT", 0, 12)
    s.news = Kit.Button(s.frame, 170, 30, "", function() UI:ShowNews(false) end)
    s.news:SetPoint("BOTTOMRIGHT", 0, 6)

    function s:Refresh()
        self.head:SetText(T("settingsH"))
        self.sub:SetText(T("settingsS"))
        self.langLabel:SetText(T("language"))
        for _, spec in ipairs({{self.alerts, "optAlerts"}, {self.welcome, "optWelcome"}, {self.minimap, "optMinimap"}, {self.bubble, "optBubble"}, {self.label, "optLabel"}, {self.adventure, "optAdventure"}, {self.remind, "optRemind"}, {self.mayor, "optMayor"}, {self.compact, "optCompact"}}) do
            spec[1].label:SetText(T(spec[2]))
            spec[1].desc:SetText(T(spec[2] .. "D"))
            spec[1]:Sync()
        end
        self.lang.buttons[1].label:SetText(T("langAuto"))
        self.lang:Sync()
        self.startLabel:SetText(T("optStart"))
        self.start.buttons[1].label:SetText(T("navMap"))
        self.start.buttons[2].label:SetText(T("navToday"))
        self.start:Sync()
        self.about:SetText(T("about", KH.version))
        self.news:SetLabel(T("newsOpen"))
    end
    return s
end

-- ----------------------------------------------------------------------------
-- The window
-- ----------------------------------------------------------------------------
-- ----------------------------------------------------------------------------
-- The village: the map the window opens on. Every building is a place to click.
-- ----------------------------------------------------------------------------

P.builders.settings = BuildSettings
