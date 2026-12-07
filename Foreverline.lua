-- Gatherline: routes shared on foreverline.de.
--
-- An addon can't reach the internet, so the routes you mark for Foreverline
-- are written to the saved variables (GatherlineDB.foreverline), where the
-- Foreverline app picks them up when the file changes (logging out, /reload)
-- and puts them on the site. Routes found there come back the way shared
-- routes always do: copy the line, Import.
--
-- GatherlineDB.foreverline (format 1) = {
--   format = 1, version = "<addon version>", locale = "deDE",
--   routes = { [uid] = {
--     uid      random id of the route (stays when it's renamed or rebuilt)
--     code     the share line (GL1^...), as Import takes it
--     name     the route's name, map = uiMapID, zone = the zone's name (locale above)
--     kinds    English node names ("Copper Vein", ...), nodes, length (yards)
--     walked   worked out on foot, own = its stops and order set by hand
--     updated  time() the code last changed
--   } },
-- }
-- No character or account names: who shared it is the Foreverline login's business.

local ADDON, ns = ...
local L = ns.L
local GP = ns.GP

GP.FOREVERLINE_FORMAT = 1
GP.FOREVERLINE_URL = "foreverline.de/gatherline"
GP.FOREVERLINE_LIVE = false   -- true once the Foreverline app and the routes page on the site are out

local function NewUID()
    local t = {}
    for i = 1, 12 do t[i] = ("%x"):format(math.random(0, 15)) end
    return table.concat(t)
end

local function EnglishKinds(route)
    local list = {}
    for _, names in pairs(route.kinds or {}) do
        for name, on in pairs(names) do
            if on then list[#list + 1] = (ns.NODE_EN and ns.NODE_EN[name]) or name end
        end
    end
    table.sort(list)
    return list
end

-- Writes the routes marked for Foreverline to the saved variables
function GP:WriteForeverline()
    local db = self.db
    if not db then return nil end
    local old = type(db.foreverline) == "table" and type(db.foreverline.routes) == "table" and db.foreverline.routes or {}
    local out = {}
    for _, route in ipairs(db.routes) do
        if route.foreverline then
            route.uid = type(route.uid) == "string" and route.uid ~= "" and route.uid or NewUID()
            local before = old[route.uid]
            if route.working or self:NodeCount(route) < 2 then
                out[route.uid] = before   -- being worked out: what was there stays
            else
                local code = self:ExportRoute(route)
                out[route.uid] = {
                    uid = route.uid,
                    code = code,
                    name = route.name,
                    map = route.mapID,
                    zone = self:MapName(route.mapID),
                    kinds = EnglishKinds(route),
                    nodes = self:RouteNodes(route),
                    length = math.floor((route.length or 0) + 0.5),
                    walked = route.walked and true or false,
                    own = (route.manual and route.manual.fixed) and true or false,
                    updated = (before and before.code == code and before.updated) or time(),
                }
            end
        end
    end
    if next(out) then
        db.foreverline = {
            format = self.FOREVERLINE_FORMAT,
            version = self:AddonVersion(),
            locale = GetLocale and GetLocale() or "enUS",
            routes = out,
        }
    else
        db.foreverline = nil
    end
    return db.foreverline
end

function GP:AddonVersion()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, v = pcall(get, ADDON, "Version")
    return ok and type(v) == "string" and v or "?"
end

function GP:SetForeverline(route, on)
    if not route then return end
    route.foreverline = on and true or nil
    self:WriteForeverline()
    if on then
        if self.FOREVERLINE_LIVE then
            self.Print(L["|cffffd100%s|r is marked for Foreverline. The Foreverline app puts it on %s when you log out or /reload."]
                :format(route.name, self.FOREVERLINE_URL))
        else
            self.Print(L["|cffffd100%s|r is marked for Foreverline. It goes up once the Foreverline app is out."]:format(route.name))
        end
    end
    self:Changed()
end

function GP:ForeverlineCount()
    local n = 0
    for _, route in ipairs(self.db and self.db.routes or {}) do
        if route.foreverline then n = n + 1 end
    end
    return n
end

-- Kept up to date whenever routes change (GP:Changed), and once more on the way out
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGOUT")
f:SetScript("OnEvent", function() GP:WriteForeverline() end)
