-- Gatherline: a button for the bar addons (Titan Panel, Bazooka, ChocolateBar, ElvUI's data texts…).
--
-- Through LibDataBroker-1.1, which every such bar brings along; without one there's nothing to show
-- it on, and Gatherline adds nothing. Text: while riding "13/55 · 5:10" (the stop, the lap so far),
-- else "Gatherline". Tooltip: the route, its lap, nodes and gold an hour. Left-click opens Gatherline,
-- right-click starts or stops riding the route of the zone you're in (the one ranked best there).

local ADDON, ns = ...
local L = ns.L
local GP = ns.GP

GP.BROKER_EVERY = 1   -- seconds between updates of the text

local function Text()
    local s = GP:IsNavigating() and GP:HudState()
    if not s then return "Gatherline" end
    local text = ("%d/%d"):format(s.k, s.n)
    if s.elapsed then text = text .. "  ·  " .. GP.FormatClock(s.elapsed) end
    return text
end
GP.BrokerText = Text

local function Tooltip(tip)
    tip:AddLine("Gatherline")
    local route = GP:NavRoute()
    if route then
        tip:AddLine(route.name, 1, 1, 1)
        local status = GP:NavStatus()
        if status then tip:AddLine(status, 0.7, 0.7, 0.7) end
        local stats = GP:StatsLine(route)
        if stats then tip:AddLine(stats, 0.25, 0.82, 0.63, true) end
    else
        tip:AddLine(L["Not riding a route."], 0.7, 0.7, 0.7)
    end
    tip:AddLine(" ")
    tip:AddLine(L["Left-click: open Gatherline"], 0.5, 0.5, 0.5)
    tip:AddLine(L["Right-click: start or stop riding the best route here"], 0.5, 0.5, 0.5)
end

local function Click(_, button)
    if button == "RightButton" then
        if GP:IsNavigating() then
            GP:StopNav()
        else
            local mapID = GP:PlayerMap()
            local route = mapID and GP.BestRouteOn and GP:BestRouteOn(mapID)
            if route then GP:StartNav(route) else GP.Print(L["no route here yet."]) end
        end
    else
        GP:OpenConfig("routes")
    end
end

function GP:SetupBroker()
    if self.broker then return self.broker end
    local LibStub = _G.LibStub
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    if not ldb then return nil end
    self.broker = ldb:NewDataObject("Gatherline", {
        type = "data source",
        label = "Gatherline",
        text = "Gatherline",
        icon = GP.ICON,
        OnClick = Click,
        OnTooltipShow = Tooltip,
    })
    local f = CreateFrame("Frame")
    local wait = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - (elapsed or 0)
        if wait > 0 then return end
        wait = GP.BROKER_EVERY
        local t = Text()
        if self.broker.text ~= t then self.broker.text = t end
    end)
    return self.broker
end

-- after everything is loaded (a bar addon may bring the library after Gatherline)
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() GP:SetupBroker() end)
