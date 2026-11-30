-- Gatherline: "What's new", shown once after an update that brings something
-- worth knowing (not every version: only the ones in GP.NEWS).
--
-- db.newsSeen is the newest NEWS version already shown. A fresh install sees
-- nothing (there's nothing it had before); it's noted as seen. The window
-- waits a few seconds after logging in, and for combat to end. /gl news shows
-- it again.

local ADDON, ns = ...
local L, T = ns.L, ns.Theme
local GP = ns.GP
local C = T.C
local min, max = math.min, math.max

-- Newest first. text: English, translated through L like everything else.
GP.NEWS = {
    {
        version = "1.11.0",
        title = "Change your routes by hand",
        text = "Every route now has a |cff3fd0a0map icon|r on its row: |cffffd100Change on the map|r. It opens the world map with a bar over it:\n\n"
            .. "|cffffd100Ways|r  click the line to put a waypoint in it and drag it where the way should go, round a slope, a river or a camp.\n"
            .. "|cffffd100Stops|r  drag a stop, right-click it to take it out, click the map to add one.\n"
            .. "|cffffd100Order|r  click the stops in the order you want to ride them.\n"
            .. "|cffffd100Draw|r  hold the left mouse button and draw the whole loop yourself.\n\n"
            .. "|cffffd100Draw it yourself|r on New route makes a new route that way. Rebuild keeps what you changed.",
    },
}

GP.NEWS_DELAY = 6   -- seconds after logging in

-- "1.10.6" < "1.11.0"
local function Newer(a, b)
    local function Parts(v)
        local t = {}
        for n in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end
        return t
    end
    local x, y = Parts(a), Parts(b)
    for i = 1, max(#x, #y) do
        local p, q = x[i] or 0, y[i] or 0
        if p ~= q then return p > q end
    end
    return false
end
GP.VersionNewer = Newer

-- The NEWS entries not shown yet (newest first)
function GP:UnseenNews()
    local list = {}
    local seen = self.db and self.db.newsSeen
    for _, e in ipairs(self.NEWS) do
        if not seen or Newer(e.version, seen) then list[#list + 1] = e end
    end
    return list
end

local function MarkSeen()
    if GP.NEWS[1] then GP.db.newsSeen = GP.NEWS[1].version end
end

function GP:ShowNews(entries)
    entries = entries or { self.NEWS[1] }
    if not entries[1] then return nil end
    local f = self.newsWindow
    if not f then
        f = CreateFrame("Frame", "GatherlineNews", UIParent)
        f:SetSize(460, 330)
        f:SetPoint("CENTER", 0, 120)
        f:SetFrameStrata("DIALOG")
        f:SetToplevel(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:Hide()
        table.insert(UISpecialFrames, "GatherlineNews")   -- Escape closes it
        T.Fill(f, C.win)
        T.Border(f, C.edge)
        f.logo = f:CreateTexture(nil, "ARTWORK")
        f.logo:SetSize(28, 28)
        f.logo:SetPoint("TOPLEFT", 14, -12)
        f.logo:SetTexture(GP.ICON)
        f.head = T.Text(f, "", "GameFontNormalLarge", C.gold)
        f.head:SetPoint("LEFT", f.logo, "RIGHT", 8, 0)
        f.sub = T.Text(f, "", "GameFontHighlightSmall", C.muted)
        f.sub:SetPoint("TOPLEFT", 16, -48)
        f.title = T.Text(f, "", "GameFontNormal", C.text)
        f.title:SetPoint("TOPLEFT", 16, -70)
        f.body = T.Text(f, "", "GameFontHighlight")
        f.body:SetPoint("TOPLEFT", 16, -92)
        f.body:SetWidth(428)
        f.body:SetWordWrap(true)
        f.body:SetJustifyV("TOP")
        f.close = T.FlatButton(f, "Close", 110, 24)
        f.close:SetPoint("BOTTOMRIGHT", -16, 14)
        f.close:SetScript("OnClick", function() f:Hide() end)
        f.try = T.FlatButton(f, "Show me", 130, 24)
        f.try:SetPoint("RIGHT", f.close, "LEFT", -8, 0)
        f.try:SetPrimary(true)
        f.try:SetScript("OnClick", function()
            f:Hide()
            GP:OpenConfig("routes")
        end)
        self.newsWindow = f
    end
    local e = entries[1]
    f.head:SetText(L["Gatherline: what's new"])
    f.sub:SetText(L["Version %s"]:format(e.version))
    f.title:SetText(L[e.title])
    local parts = { L[e.text] }
    for k = 2, #entries do parts[#parts + 1] = "|cffb8bcc4" .. L["Also new in %s:"]:format(entries[k].version) .. "|r " .. L[entries[k].title] end
    f.body:SetText(table.concat(parts, "\n\n"))
    local h = f.body.GetStringHeight and f.body:GetStringHeight() or 0
    f:SetHeight(max(260, min(560, 92 + h + 56)))
    f:Show()
    MarkSeen()
    return f
end

-- After logging in: what's new since last time, once
function GP:CheckNews()
    if not self.db then return end
    if self.freshInstall then MarkSeen() return end
    local list = self:UnseenNews()
    if #list == 0 then return end
    self:ShowNews(list)
end

local waiter = CreateFrame("Frame")
local wait
waiter:RegisterEvent("PLAYER_LOGIN")
waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
waiter:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        wait = GP.NEWS_DELAY
        self:SetScript("OnUpdate", function(s, elapsed)
            wait = wait - (elapsed or 0)
            if wait > 0 then return end
            if InCombatLockdown and InCombatLockdown() then return end   -- PLAYER_REGEN_ENABLED goes on
            s:SetScript("OnUpdate", nil)
            wait = nil
            GP:CheckNews()
        end)
    elseif event == "PLAYER_REGEN_ENABLED" and wait and wait <= 0 then
        self:SetScript("OnUpdate", nil)
        wait = nil
        GP:CheckNews()
    end
end)
