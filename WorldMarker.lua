-- Gatherline: the stop ahead, marked in the world (prototype, branch world-marker).
--
-- WoW Forever has the game's own marker in the world (Blizzard_QuestNavigation/SuperTrackedFrame):
-- it stands over the map waypoint being followed, with its distance, wherever it is on screen.
-- While you ride a route, Shortest Path Forever owns that waypoint and paints its own pin over the
-- marker's icon, and writes the stop's name under it (Gatherline's own "13/55: Iron Deposit").
-- When the waypoint is the stop you head for (not a bend of the way there), Gatherline puts the
-- node's icon beside that pin (GatherMate2's, else the search spell's), grey if the smart laps
-- think it's been picked. Not while the marker sits at the screen's edge (the stop is off screen).
--
-- Only one marker: the game keeps one waypoint, and only its place on screen is known (there's no
-- way to put something over any other spot in the world). Gatherline never moves the waypoint or
-- touches Shortest Path's pin; the badge is a frame of its own, a child of the marker, so it fades
-- and moves with it. /gl marker turns it on and off (db.worldMarker).

local ADDON, ns = ...
local L, T = ns.L, ns.Theme
local GP = ns.GP
local sqrt = math.sqrt

GP.MARKER_NEAR = 12          -- yards: the waypoint this close to the stop is the stop
GP.MARKER_EVERY = 0.15       -- seconds between looks

-- The game's waypoint, as map position on the route's map, if one is being followed
local function Waypoint(mapID)
    if not (C_Map and C_Map.HasUserWaypoint and C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint) then return nil end
    local ok, has = pcall(C_Map.HasUserWaypoint)
    if not (ok and has) then return nil end
    local ok2, tracking = pcall(C_SuperTrack.IsSuperTrackingUserWaypoint)
    if not (ok2 and tracking) then return nil end
    local ok3, wp = pcall(C_Map.GetUserWaypoint)
    if not (ok3 and wp and wp.uiMapID == mapID and wp.position) then return nil end
    local x, y = wp.position.x, wp.position.y
    if wp.position.GetXY then x, y = wp.position:GetXY() end
    return x, y
end

-- At the screen's edge: the marker only points the way
local function Clamped()
    if not (C_Navigation and C_Navigation.WasClampedToScreen) then return false end
    local ok, clamped = pcall(C_Navigation.WasClampedToScreen)
    return ok and clamped or false
end

-- What the badge shows now: icon, text (for the tooltip and tests), faded (or nil: no badge)
function GP:WorldMarkerState()
    if not (self.db and self.db.worldMarker) then return nil end
    local route = self.NavRoute and self:NavRoute()
    if not route then return nil end
    local s = self:HudState()
    if not s then return nil end
    local cur
    for _, a in ipairs(s.ahead or {}) do if a.current then cur = a break end end
    if not cur then return nil end
    if Clamped() then return nil end
    local wx, wy = Waypoint(route.mapID)
    if not wx then return nil end
    local w, h = self:MapYards(route.mapID)
    if not w then return nil end
    local dx, dy = (wx - cur.x) * w, (wy - cur.y) * h
    if sqrt(dx * dx + dy * dy) > self.MARKER_NEAR then return nil end   -- heading for a bend on the way
    local icon = self:NodeIcon(cur.kind, cur.name)
    return icon, cur.what or L["Stop %d/%d"]:format(cur.num, s.n), cur.empty
end

local badge, badgeParent
local function Badge(parent)
    if badge and badgeParent == parent then return badge end
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(1, 1)
    local anchor = parent.Icon or parent
    f:SetPoint("RIGHT", anchor, "LEFT", -4, 0)   -- beside Shortest Path's pin, clear of its writing
    f.icon = f:CreateTexture(nil, "OVERLAY")
    f.icon:SetSize(20, 20)
    f.icon:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    f:Hide()
    badge, badgeParent = f, parent
    return f
end

function GP:UpdateWorldMarker()
    local frame = SuperTrackedFrame
    local icon, text, faded
    if frame then icon, text, faded = self:WorldMarkerState() end
    if not (text and icon) then
        if badge then badge:Hide() end
        return false
    end
    local b = Badge(frame)
    b.icon:SetTexture(icon)
    if b.icon.SetDesaturated then b.icon:SetDesaturated(faded and true or false) end
    b.icon:SetAlpha(faded and 0.6 or 1)
    b:Show()
    return true
end

local f = CreateFrame("Frame")
local wait = 0
f:SetScript("OnUpdate", function(_, elapsed)
    wait = wait - (elapsed or 0)
    if wait > 0 then return end
    wait = GP.MARKER_EVERY
    if GP.db then GP:UpdateWorldMarker() end
end)
