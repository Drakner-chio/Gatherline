-- Gatherline: changing a route by hand on the world map.
--
-- Four ways, one bar over the map:
--   Ways   click the line to put a waypoint in it, drag it where the way should
--          go (round a slope, a camp); right-click a waypoint to take it out
--   Stops  drag a stop, right-click it to take it out, click the map to add one
--          (it goes in where it makes the loop longest by the least)
--   Order  click the stops in the order you want to ride them
--   Draw   hold the left button and draw the loop; the nodes near your line
--          become its stops, in the order you drew past them
--
-- What was changed is kept in route.manual, so Rebuild keeps it:
--   added, removed  stops put in / nodes taken out (flat map positions)
--   vias            waypoints: { a = {x, y}, b = {x, y}, pts = {...} } between
--                   the stops a and b, put back when a and b are neighbours again
--   fixed           order (and stops) set by hand: Rebuild keeps the stops and
--                   only walks the legs again (the drawn ones stay as drawn)
--   exact           [leg] = true: a leg drawn by hand, kept as drawn
--
-- Waypoints are points of the route like the stops (as the bends round no-go
-- areas are): Shortest Path's guidance goes through them too.

local ADDON, ns = ...
local L, T, O = ns.L, ns.Theme, ns.Optimize
local GP = ns.GP
local Print = GP.Print
local floor, sqrt, min, max, abs = math.floor, math.sqrt, math.min, math.max, math.abs

local function Round(v) return floor(v * 10000 + 0.5) / 10000 end
local function Yards(mapID)
    local w, h = GP:MapYards(mapID)
    return w or 1500, h or 1000
end

GP.EDIT_NEAR = 1.5      -- yards: a node this close to one taken out is that node
GP.EDIT_PICK = 12       -- pixels on screen: a click this close to the line is on it
GP.DRAW_STEP = 6        -- pixels on screen between the points of a drawn line
GP.DRAW_REACH = 30      -- yards: nodes this close to a drawn line become stops (or the route's pass distance)
GP.DRAW_KEEP = 18       -- yards: a drawn line bends this much from straight, it gets a waypoint there
GP.EDIT_MODES = { "bend", "stops", "order", "draw" }

---------------------------------------------------------------------------
-- Helpers the route building uses (Core.lua's Build and Retrace)
---------------------------------------------------------------------------

-- The nodes a route is made from, with the stops taken out and put in by hand
function GP.ApplyStops(manual, raw, w, h)
    local removed, added = manual.removed, manual.added
    local out = {}
    local near = GP.EDIT_NEAR
    for _, p in ipairs(raw) do
        local gone = false
        if removed then
            for k = 1, #removed - 1, 2 do
                local dx, dy = (removed[k] - p[1]) * w, (removed[k + 1] - p[2]) * h
                if dx * dx + dy * dy <= near * near then gone = true break end
            end
        end
        if not gone then out[#out + 1] = p end
    end
    for k = 1, #(added or {}) - 1, 2 do out[#out + 1] = { added[k], added[k + 1] } end
    return out
end

-- The route's points (flat map positions) with the waypoints put back between
-- their stops, where those are neighbours (within `near` yards of where they were)
function GP.ApplyVias(vias, flat, w, h, near)
    local function At(i, q)
        local dx, dy = (flat[2 * i - 1] - q[1]) * w, (flat[2 * i] - q[2]) * h
        return dx * dx + dy * dy <= near * near
    end
    for _, v in ipairs(vias) do
        local n = floor(#flat / 2)
        local done = false
        for i = 1, n do
            if done then break end
            if At(i, v.a) then
                local j, back = i % n + 1, (i - 2) % n + 1
                local list, after
                if At(j, v.b) then
                    list, after = v.pts, i
                elseif At(back, v.b) then
                    list = {}
                    for k = #v.pts - 1, 1, -2 do list[#list + 1] = v.pts[k]; list[#list + 1] = v.pts[k + 1] end
                    after = back
                end
                if list then
                    for k = 1, #list do table.insert(flat, 2 * after + k, list[k]) end
                    done = true
                end
            end
        end
    end
    return flat
end

-- route.drawn split into its legs: legs[i] = the line from point i to point i+1
-- (flat map positions, both ends in), or nil if drawn doesn't fit the points
function GP.SplitLegs(points, drawn)
    local n = floor(#points / 2)
    if type(drawn) ~= "table" or n < 2 then return nil end
    local legs, j = {}, 1
    local function Is(k, i) return drawn[2 * k - 1] == points[2 * i - 1] and drawn[2 * k] == points[2 * i] end
    local m = floor(#drawn / 2)
    for i = 1, n do
        if j > m or not Is(j, i) then return nil end
        local nxt = i % n + 1
        local leg = { points[2 * i - 1], points[2 * i] }
        j = j + 1
        while j <= m and not (i < n and Is(j, nxt)) do
            leg[#leg + 1] = drawn[2 * j - 1]
            leg[#leg + 1] = drawn[2 * j]
            j = j + 1
        end
        leg[#leg + 1] = points[2 * nxt - 1]
        leg[#leg + 1] = points[2 * nxt]
        legs[i] = leg
    end
    return legs
end

-- A route's length (and walkFactor) from its lines, when it has them
function GP.FitLength(route)
    local w, h = Yards(route.mapID)
    local function Loop(p)
        local n, total = floor(#p / 2), 0
        for i = 1, n do
            local j = i % n + 1
            local dx, dy = (p[2 * j - 1] - p[2 * i - 1]) * w, (p[2 * j] - p[2 * i]) * h
            total = total + sqrt(dx * dx + dy * dy)
        end
        return total
    end
    if type(route.drawn) == "table" and #route.drawn >= 4 then
        local straight = Loop(route.points)
        if straight > 0 then route.walkFactor = max(1, Loop(route.drawn) / straight) end
    end
    route.length = GP:RouteLength(route)
end

---------------------------------------------------------------------------
-- The draft: the route as it's being changed
---------------------------------------------------------------------------
local E   -- GP.routeEdit

local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end

local function N() return floor(#E.pts / 2) end
local function Prev(i) return (i - 2) % N() + 1 end

local function Snapshot()
    local s = {}
    for _, k in ipairs({ "pts", "kind", "members", "legs", "exact", "changed", "added", "removed", "fixed" }) do
        s[k] = Copy(E[k])
    end
    E.undo[#E.undo + 1] = s
    if #E.undo > 50 then table.remove(E.undo, 1) end
end

function GP:EditUndo()
    if not E or #E.undo == 0 then return false end
    local s = table.remove(E.undo)
    for k, v in pairs(s) do E[k] = v end
    E.order, E.stroke, E.strokes = {}, {}, {}
    self:EditChanged()
    return true
end

-- Puts a point in at position `at` (2..n+1: after point at-1); the leg it
-- splits is walked again
local function Insert(at, x, y, kind, members)
    table.insert(E.pts, 2 * at - 1, Round(x))
    table.insert(E.pts, 2 * at, Round(y))
    table.insert(E.kind, at, kind)
    table.insert(E.members, at, members or {})
    local before = at - 1
    if before >= 1 then
        E.legs[before], E.exact[before], E.changed[before] = false, false, true
    end
    table.insert(E.legs, at, false)
    table.insert(E.exact, at, false)
    table.insert(E.changed, at, true)
end

-- Takes point i out; the legs either side become one, walked again
local function Remove(i)
    local n = N()
    table.remove(E.pts, 2 * i)
    table.remove(E.pts, 2 * i - 1)
    table.remove(E.kind, i)
    table.remove(E.members, i)
    table.remove(E.legs, i)
    table.remove(E.exact, i)
    table.remove(E.changed, i)
    local p = (i == 1) and (n - 1) or (i - 1)
    if p >= 1 then E.legs[p], E.exact[p], E.changed[p] = false, false, true end
end

local function Stale(k) E.legs[k], E.exact[k], E.changed[k] = false, false, true end

-- A node position no longer gathered: out of added if it was put in by hand, else noted removed
local function Drop(x, y)
    local w, h = Yards(E.mapID)
    local near = GP.EDIT_NEAR
    for k = 1, #E.added - 1, 2 do
        local dx, dy = (E.added[k] - x) * w, (E.added[k + 1] - y) * h
        if dx * dx + dy * dy <= near * near then
            table.remove(E.added, k + 1); table.remove(E.added, k)
            return
        end
    end
    E.removed[#E.removed + 1] = x
    E.removed[#E.removed + 1] = y
end

-- The leg nearest a map position: its index and how far (yards)
local function NearestLeg(x, y)
    local w, h = Yards(E.mapID)
    local best, bi = math.huge, nil
    local n = N()
    for i = 1, n do
        if not (n == 2 and i == 2) then
            local line = E.legs[i] or {}
            local seq = { E.pts[2 * i - 1], E.pts[2 * i] }
            for k = 3, #line - 2 do seq[#seq + 1] = line[k] end
            local j = i % n + 1
            seq[#seq + 1] = E.pts[2 * j - 1]
            seq[#seq + 1] = E.pts[2 * j]
            for k = 1, #seq - 3, 2 do
                local d = O.SegDist({ seq[k] * w, seq[k + 1] * h }, { seq[k + 2] * w, seq[k + 3] * h }, { x * w, y * h })
                if d < best then best, bi = d, i end
            end
        end
    end
    return bi, best
end

-- Ways: a waypoint into the leg nearest (x, y)
function GP:EditAddVia(x, y, leg)
    if not E then return nil end
    leg = leg or NearestLeg(x, y)
    if not leg then return nil end
    Snapshot()
    Insert(leg + 1, x, y, "via")
    self:EditChanged()
    return leg + 1
end

-- Stops: a stop at (x, y), where it makes the loop longest by the least
function GP:EditAddStop(x, y)
    if not E then return nil end
    Snapshot()
    local n = N()
    local at = n + 1
    if n >= 2 then
        local w, h = Yards(E.mapID)
        local function D(i)
            local dx, dy = (E.pts[2 * i - 1] - x) * w, (E.pts[2 * i] - y) * h
            return sqrt(dx * dx + dy * dy)
        end
        local best = math.huge
        for i = 1, n do
            local j = i % n + 1
            local ax, ay = (E.pts[2 * j - 1] - E.pts[2 * i - 1]) * w, (E.pts[2 * j] - E.pts[2 * i]) * h
            local cost = D(i) + D(j) - sqrt(ax * ax + ay * ay)
            if cost < best then best, at = cost, i + 1 end
        end
    end
    Insert(at, x, y, "stop", { Round(x), Round(y) })
    E.added[#E.added + 1] = Round(x)
    E.added[#E.added + 1] = Round(y)
    self:EditChanged()
    return at
end

-- Moves point i (a stop takes its nodes along: the old ones out, this place in)
function GP:EditMove(i, x, y, noUndo)
    if not E or not E.kind[i] then return false end
    if not noUndo then Snapshot() end
    x, y = Round(max(0, min(1, x))), Round(max(0, min(1, y)))
    E.pts[2 * i - 1], E.pts[2 * i] = x, y
    if E.kind[i] == "stop" then
        local m = E.members[i]
        for k = 1, #m - 1, 2 do Drop(m[k], m[k + 1]) end
        E.members[i] = { x, y }
        E.added[#E.added + 1] = x
        E.added[#E.added + 1] = y
    elseif E.kind[i] == "bend" then
        E.kind[i] = "via"
    end
    Stale(Prev(i))
    Stale(i)
    self:EditChanged()
    return true
end

-- Takes point i out (a stop's nodes are left out of the route from now on)
function GP:EditRemove(i)
    if not E or not E.kind[i] then return false end
    if N() <= 2 then
        Print(L["a route needs at least 2 points."])
        return false
    end
    Snapshot()
    if E.kind[i] == "stop" then
        local m = E.members[i]
        for k = 1, #m - 1, 2 do Drop(m[k], m[k + 1]) end
    end
    Remove(i)
    self:EditChanged()
    return true
end

-- Order: the stop at point i is next
function GP:EditPick(i)
    if not E or E.kind[i] ~= "stop" then return false end
    for _, k in ipairs(E.order) do if k == i then return false end end
    E.order[#E.order + 1] = i
    local stops = 0
    for _, k in ipairs(E.kind) do if k == "stop" then stops = stops + 1 end end
    if #E.order >= stops then self:EditFinishOrder() else self:EditChanged() end
    return true
end

-- Order: the stops in the order clicked, the rest after them as they were.
-- Waypoints between two stops that stay neighbours stay (and their lines).
function GP:EditFinishOrder()
    if not E or #E.order == 0 then return false end
    local n = N()
    local stopsAt = {}
    for i = 1, n do if E.kind[i] == "stop" then stopsAt[#stopsAt + 1] = i end end
    if #stopsAt < 2 then E.order = {} return false end
    Snapshot()
    -- the old run from each stop to the next stop: its waypoints and legs
    local nextStop, run = {}, {}
    for s = 1, #stopsAt do
        local i, j = stopsAt[s], stopsAt[s % #stopsAt + 1]
        nextStop[i] = j
        local pts, legs = {}, {}
        local k = i
        repeat
            legs[#legs + 1] = { E.legs[k], E.exact[k], E.changed[k] }
            k = k % n + 1
            if k ~= j then pts[#pts + 1] = k end
        until k == j
        run[i] = { pts = pts, legs = legs }
    end
    local seq, taken = {}, {}
    for _, i in ipairs(E.order) do seq[#seq + 1] = i; taken[i] = true end
    for _, i in ipairs(stopsAt) do if not taken[i] then seq[#seq + 1] = i end end
    local old = { pts = E.pts, kind = E.kind, members = E.members }
    E.pts, E.kind, E.members, E.legs, E.exact, E.changed = {}, {}, {}, {}, {}, {}
    local function Put(k)
        E.pts[#E.pts + 1] = old.pts[2 * k - 1]
        E.pts[#E.pts + 1] = old.pts[2 * k]
        E.kind[#E.kind + 1] = old.kind[k]
        E.members[#E.members + 1] = old.members[k]
    end
    local function Rev(line)
        if not line then return false end
        local r = {}
        for k = #line - 1, 1, -2 do r[#r + 1] = line[k]; r[#r + 1] = line[k + 1] end
        return r
    end
    for s = 1, #seq do
        local a, b = seq[s], seq[s % #seq + 1]
        Put(a)
        if nextStop[a] == b then
            for _, k in ipairs(run[a].pts) do Put(k) end
            for _, l in ipairs(run[a].legs) do
                E.legs[#E.legs + 1], E.exact[#E.exact + 1], E.changed[#E.changed + 1] = l[1], l[2], l[3]
            end
        elseif nextStop[b] == a then
            local r = run[b]
            for k = #r.pts, 1, -1 do Put(r.pts[k]) end
            for k = #r.legs, 1, -1 do
                local l = r.legs[k]
                E.legs[#E.legs + 1], E.exact[#E.exact + 1], E.changed[#E.changed + 1] = Rev(l[1]), l[2], l[3]
            end
        else
            E.legs[#E.legs + 1], E.exact[#E.exact + 1], E.changed[#E.changed + 1] = false, false, true
        end
    end
    E.fixed, E.order = true, {}
    self:EditChanged()
    return true
end

-- Draw: a drawn line (flat map positions, a loop) becomes the route: the nodes
-- of its kinds near the line are its stops, in the order the line passes them;
-- where the line bends away from straight between them it gets waypoints; the
-- legs keep the line as drawn
function GP:EditFinishDraw(line)
    if not E then return false end
    line = line or E.stroke
    local m = floor(#line / 2)
    if m < 3 then
        Print(L["draw the loop on the map first: hold the left mouse button and draw."])
        return false
    end
    local w, h = Yards(E.mapID)
    local P = {}
    for k = 1, m do P[k] = { line[2 * k - 1] * w, line[2 * k] * h } end
    P[m + 1] = P[1]   -- closed
    local at = { 0 }   -- yards along the line to each of its points
    for k = 2, m + 1 do
        local dx, dy = P[k][1] - P[k - 1][1], P[k][2] - P[k - 1][2]
        at[k] = at[k - 1] + sqrt(dx * dx + dy * dy)
    end
    -- the nodes near the line, and how far along it each is
    local reach = max(GP.DRAW_REACH, E.route.sight or 0)
    local found = {}
    local raw = self:CollectNodes(E.mapID, E.route.kinds or {})
    if E.route.manual then raw = GP.ApplyStops({ removed = E.removed }, raw, w, h) end
    for _, p in ipairs(raw) do
        local q = { p[1] * w, p[2] * h }
        if not self:InTaboo(E.mapID, p[1], p[2]) then
            local best, along = reach, nil
            for k = 1, m do
                local a, b = P[k], P[k + 1]
                local dx, dy = b[1] - a[1], b[2] - a[2]
                local len2 = dx * dx + dy * dy
                local t = len2 > 0 and max(0, min(1, ((q[1] - a[1]) * dx + (q[2] - a[2]) * dy) / len2)) or 0
                local ex, ey = a[1] + t * dx - q[1], a[2] + t * dy - q[2]
                local d = sqrt(ex * ex + ey * ey)
                if d <= best then best, along = d, at[k] + t * (at[k + 1] - at[k]) end
            end
            if along then found[#found + 1] = { along = along, x = p[1], y = p[2] } end
        end
    end
    -- the line's own bends (Douglas-Peucker), as waypoints
    local keep = { [1] = true, [m + 1] = true }
    local function Simplify(i, j)
        local a, b = P[i], P[j]
        local best, bk = GP.DRAW_KEEP, nil
        for k = i + 1, j - 1 do
            local d = O.SegDist(a, b, P[k])
            if d > best then best, bk = d, k end
        end
        if bk then keep[bk] = true; Simplify(i, bk); Simplify(bk, j) end
    end
    Simplify(1, m + 1)
    local items = {}
    for _, f in ipairs(found) do items[#items + 1] = { along = f.along, x = f.x, y = f.y, kind = "stop" } end
    for k = 1, m do
        if keep[k] then
            -- not where a stop is anyway
            local near = false
            for _, f in ipairs(found) do if abs(f.along - at[k]) < GP.DRAW_KEEP then near = true break end end
            if not near then items[#items + 1] = { along = at[k], x = line[2 * k - 1], y = line[2 * k], kind = "via" } end
        end
    end
    table.sort(items, function(a, b) return a.along < b.along end)
    -- nodes a few yards apart are one stop
    local merged = {}
    for _, it in ipairs(items) do
        local last = merged[#merged]
        if last and it.kind == "stop" and last.kind == "stop" and it.along - last.along < 5 then
            last.members[#last.members + 1] = it.x
            last.members[#last.members + 1] = it.y
        else
            it.members = it.kind == "stop" and { it.x, it.y } or {}
            merged[#merged + 1] = it
        end
    end
    local stopCount = 0
    for _, it in ipairs(merged) do if it.kind == "stop" then stopCount = stopCount + 1 end end
    if stopCount < 2 then
        Print(L["that line passes no nodes of this route's kinds. Draw it closer to them."])
        return false
    end
    Snapshot()
    E.pts, E.kind, E.members, E.legs, E.exact, E.changed = {}, {}, {}, {}, {}, {}
    local total = at[m + 1]
    for s, it in ipairs(merged) do
        E.pts[#E.pts + 1] = Round(it.x)
        E.pts[#E.pts + 1] = Round(it.y)
        E.kind[s], E.members[s] = it.kind, it.members
        -- the drawn line from this item to the next
        local nx = merged[s % #merged + 1]
        local from, to = it.along, nx.along
        if s == #merged then to = to + total end
        local leg = { Round(it.x), Round(it.y) }
        for pass = 0, 1 do
            for k = 1, m do
                local d = at[k] + pass * total
                if d > from and d < to then
                    leg[#leg + 1] = Round(line[2 * k - 1])
                    leg[#leg + 1] = Round(line[2 * k])
                end
            end
        end
        leg[#leg + 1] = Round(nx.x)
        leg[#leg + 1] = Round(nx.y)
        E.legs[s], E.exact[s], E.changed[s] = leg, true, false
    end
    E.fixed, E.stroke, E.strokes = true, {}, {}
    E.mode = "bend"
    self:EditChanged()
    return true
end

-- The draft's lines: points and legs together (flat map positions)
function GP:EditDrawPoints()
    if not E then return nil, 0 end
    local out = {}
    local n = N()
    for i = 1, n do
        out[#out + 1] = E.pts[2 * i - 1]
        out[#out + 1] = E.pts[2 * i]
        local leg = E.legs[i]
        if leg then for k = 3, #leg - 2 do out[#out + 1] = leg[k] end end
    end
    return out, floor(#out / 2)
end

---------------------------------------------------------------------------
-- Starting, saving, leaving
---------------------------------------------------------------------------
local function Open(mapID)
    if OpenWorldMap then
        pcall(OpenWorldMap, mapID)
    else
        if not WorldMapFrame:IsShown() and ShowUIPanel then pcall(ShowUIPanel, WorldMapFrame) end
        if WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(mapID) end
    end
end

local EditClick   -- (below) the map's clicks while editing

local function CanStart()
    if InCombatLockdown and InCombatLockdown() then
        Print(L["can't open the world map to draw while you're in combat."])
        return false
    end
    if not (WorldMapFrame and WorldMapFrame.AddCanvasClickHandler) then
        Print(L["can't draw on this world map."])
        return false
    end
    if GP.job then
        Print(L["still working out the last route. Try again in a moment."])
        return false
    end
    if GP.drawing then GP:CancelTaboo() end
    if E then GP:EditCancel() end
    return true
end

local function Begin(route, isNew, mode)
    E = {
        route = route, mapID = route.mapID, isNew = isNew, mode = mode or "bend",
        pts = {}, kind = {}, members = {}, legs = {}, exact = {}, changed = {},
        added = Copy(route.manual and route.manual.added or {}),
        removed = Copy(route.manual and route.manual.removed or {}),
        fixed = route.manual and route.manual.fixed or false,
        order = {}, stroke = {}, strokes = {}, undo = {},
    }
    GP.routeEdit = E
    local p = route.points or {}
    local n = floor(#p / 2)
    local labels, members = {}, {}
    if n > 0 then labels, members = GP:StopLabels(route) end
    local any = next(members) ~= nil
    local legs = GP.SplitLegs(p, route.drawn) or {}
    local exact = route.manual and route.manual.fixed and route.manual.exact or {}
    for i = 1, n do
        E.pts[2 * i - 1], E.pts[2 * i] = p[2 * i - 1], p[2 * i]
        local m = members[i]
        E.kind[i] = (m and #m > 0 or not any) and "stop" or "bend"
        E.members[i] = m or (not any and { p[2 * i - 1], p[2 * i] }) or {}
        E.legs[i] = legs[i] and #legs[i] > 4 and Copy(legs[i]) or false
        E.exact[i] = exact[i] and true or false
        E.changed[i] = false
    end
    -- stops put in by hand are stops, nodes there or not
    local added = route.manual and route.manual.added or {}
    for k = 1, #added - 1, 2 do
        for i = 1, n do
            if E.kind[i] ~= "stop" and E.pts[2 * i - 1] == added[k] and E.pts[2 * i] == added[k + 1] then
                E.kind[i], E.members[i] = "stop", { added[k], added[k + 1] }
            end
        end
    end
    -- the waypoints put in before are waypoints again
    for _, v in ipairs(route.manual and route.manual.vias or {}) do
        for k = 1, #v.pts - 1, 2 do
            for i = 1, n do
                if E.kind[i] == "bend" and E.pts[2 * i - 1] == v.pts[k] and E.pts[2 * i] == v.pts[k + 1] then E.kind[i] = "via" end
            end
        end
    end
    GP:SetupWorldMap()
    if not GP.editClick then
        GP.editClick = EditClick
        WorldMapFrame:AddCanvasClickHandler(EditClick, 100)
    end
    if GP.config then GP.config:Hide() end
    Open(route.mapID)
    GP:EditChanged()
    return true
end

-- Changes a route on the world map (mode: "bend", "stops", "order" or "draw")
function GP:StartRouteEdit(route, mode)
    if not route or route.working then return false end
    if not CanStart() then return false end
    if self.IsNavigating and self:IsNavigating(route) then self:StopNav(true) end
    return Begin(route, false, mode)
end

-- A new route drawn by hand (opts as for NewRoute: mapID, kinds, sight, name)
function GP:StartRouteDraw(opts)
    if not opts or not opts.mapID then return false end
    if not self:AnyPicked(opts.kinds) then
        Print(L["pick at least one kind of node."])
        return false
    end
    local name = (type(opts.name) == "string" and opts.name:match("^%s*(.-)%s*$")) or ""
    if name == "" then name = self:RouteName(opts.mapID, opts.kinds) .. " (" .. L["drawn"] .. ")" end
    if not CanStart() then return false end
    local route = {
        mapID = opts.mapID, name = name, kinds = opts.kinds, sight = opts.sight or 0,
        shown = true, points = {},
        color = { unpack(self.COLORS[(self.db.nextColor - 1) % #self.COLORS + 1]) },
    }
    return Begin(route, true, "draw")
end

local function Leave()
    E = nil
    GP.routeEdit = nil
    if GP.editClick and WorldMapFrame and WorldMapFrame.RemoveCanvasClickHandler then
        WorldMapFrame:RemoveCanvasClickHandler(GP.editClick, 100)
    end
    GP.editClick = nil
    if GP.editBar then GP.editBar:Hide() end
    GP:EditHandles()
    GP:DrawWorldMap()
end

function GP:EditCancel()
    if not E then return end
    local route, isNew = E.route, E.isNew
    Leave()
    if not isNew and self.RefreshConfig then self:RefreshConfig() end
end

-- Keeps the changes: the route's points, what was changed by hand, and its
-- lines (legs changed are walked again if the route goes on foot)
function GP:EditSave()
    if not E then return false end
    if E.mode == "draw" and #E.stroke >= 6 then
        if not self:EditFinishDraw() then return false end
    end
    if #E.order > 0 then self:EditFinishOrder() end
    local n = N()
    if n < 2 then
        Print(L["a route needs at least 2 points."])
        return false
    end
    if self.job then
        Print(L["still working out the last route. Try again in a moment."])
        return false
    end
    local route = E.route
    if E.isNew and self:RouteNamed(route.mapID, route.name) then
        route.name = route.name .. " " .. (self.db.nextID or "")
    end
    -- the waypoints, by the stops either side
    local vias = {}
    local stopsAt = {}
    for i = 1, n do if E.kind[i] == "stop" then stopsAt[#stopsAt + 1] = i end end
    if #stopsAt >= 1 then
        for s = 1, #stopsAt do
            local i, j = stopsAt[s], stopsAt[s % #stopsAt + 1]
            local pts, k = {}, i % n + 1
            local mine = false
            while k ~= j and k ~= i do
                pts[#pts + 1] = E.pts[2 * k - 1]
                pts[#pts + 1] = E.pts[2 * k]
                if E.kind[k] == "via" then mine = true end
                k = k % n + 1
            end
            if mine then
                vias[#vias + 1] = { a = { E.pts[2 * i - 1], E.pts[2 * i] }, b = { E.pts[2 * j - 1], E.pts[2 * j] }, pts = pts }
            end
        end
    end
    local exact = {}
    for i = 1, n do if E.exact[i] then exact[i] = true end end
    local manual = {
        added = #E.added > 0 and E.added or nil,
        removed = #E.removed > 0 and E.removed or nil,
        vias = #vias > 0 and vias or nil,
        fixed = E.fixed or nil,
        exact = E.fixed and next(exact) and exact or nil,
    }
    route.manual = next(manual) and manual or nil
    route.points = Copy(E.pts)
    local nodes = 0
    for i = 1, n do if E.kind[i] == "stop" then nodes = nodes + max(1, floor(#E.members[i] / 2)) end end
    route.nodes = nodes
    local w, h = Yards(route.mapID)
    local stops, known, stale = {}, {}, false
    for i = 1, n do
        stops[i] = { E.pts[2 * i - 1] * w, E.pts[2 * i] * h }
        if E.legs[i] and not E.changed[i] then known[i] = E.legs[i]
        elseif E.changed[i] then stale = true end
    end
    if E.isNew then
        route.walked = (self.Walk and self.Walk.Ready(route.mapID)) and true or nil
        route.id = self.db.nextID
        self.db.nextID = self.db.nextID + 1
        self.db.nextColor = self.db.nextColor % #self.COLORS + 1
        table.insert(self.db.routes, route)
    end
    local function Done()
        GP.FitLength(route)
        Print(L["changed |cffffd100%s|r in %s: %d nodes, %s round.%s"]:format(route.name, self:MapName(route.mapID),
            self:RouteNodes(route), self.FormatYards(route.length), ""))
        self:Changed()
    end
    Leave()
    if stale and route.walked and self.Walk then
        -- the changed legs walked again, a little each frame
        route.working = true
        self:RunJob(function() route.drawn = self.TraceLines(route, stops, w, h, known) or route.drawn end, function()
            route.working = nil
            Done()
        end)
    else
        -- nothing to walk: the legs there are, the rest straight (no walking outside a job)
        route.drawn = self.TraceLines({ mapID = route.mapID }, stops, w, h, known)
        Done()
    end
    return true
end

---------------------------------------------------------------------------
-- On the world map: the map's clicks, the handles, the drawn line, the bar
---------------------------------------------------------------------------
local function Pin()
    local p = GP.provider and GP.provider.pin
    return p
end

local function PinScale(pin)
    local map = pin:GetMap()
    return pin:GetEffectiveScale() / max(0.01, map and map:GetEffectiveScale() or 1)
end

EditClick = function(map, button, cx, cy)
    if not E or not map or map:GetMapID() ~= E.mapID or not cx then return false end
    if button ~= "LeftButton" then return false end
    if E.mode == "bend" then
        local pin = Pin()
        local leg, yards = NearestLeg(cx, cy)
        if not leg then return false end
        -- close enough on screen?
        local w = Yards(E.mapID)
        local pxPerYard = pin and (pin:GetWidth() * PinScale(pin) / w) or 1
        if yards * pxPerYard > GP.EDIT_PICK then return false end
        GP:EditAddVia(cx, cy, leg)
        return true
    elseif E.mode == "stops" then
        GP:EditAddStop(cx, cy)
        return true
    end
    return false
end
GP.EditClick = EditClick

local function Cursor()
    local map = WorldMapFrame
    if not (map and map.GetNormalizedCursorPosition) then return nil end
    local ok, x, y = pcall(map.GetNormalizedCursorPosition, map)
    if ok and x and y then return max(0, min(1, x)), max(0, min(1, y)) end
end

local STOP_COLOR, VIA_COLOR, BEND_COLOR = { 1, 0.82, 0 }, { 0.3, 0.9, 1 }, { 0.75, 0.75, 0.75 }

local function MakeHandle(pin)
    local b = CreateFrame("Button", nil, pin)
    b:SetFrameStrata("DIALOG")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.edge = b:CreateTexture(nil, "ARTWORK")
    b.edge:SetAllPoints()
    b.edge:SetColorTexture(0, 0, 0, 0.9)
    b.fill = b:CreateTexture(nil, "OVERLAY")
    b.fill:SetPoint("TOPLEFT", 2, -2)
    b.fill:SetPoint("BOTTOMRIGHT", -2, 2)
    b.num = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.num:SetPoint("BOTTOM", b, "TOP", 0, 2)
    b:SetScript("OnMouseDown", function(self, button)
        if not E or button ~= "LeftButton" or E.mode == "order" then return end
        self.dragging, self.moved = true, false
        self.sx, self.sy = Cursor()
        Snapshot()
        self:SetScript("OnUpdate", function(h)
            local x, y = Cursor()
            if not x or not E then return end
            if not h.moved and h.sx and abs(x - h.sx) + abs(y - h.sy) < 0.002 then return end
            h.moved = true
            E.pts[2 * h.index - 1], E.pts[2 * h.index] = Round(x), Round(y)
            local p = Pin()
            if p then p:Draw() end
        end)
    end)
    b:SetScript("OnMouseUp", function(self, button)
        if not E then return end
        local i = self.index
        if self.dragging then
            self.dragging = false
            self:SetScript("OnUpdate", nil)
            if self.moved then
                -- the undo noted at the press has where it was; settle the move
                GP:EditMove(i, E.pts[2 * i - 1], E.pts[2 * i], true)
                return
            end
            table.remove(E.undo)   -- a click, not a move
        end
        if button == "RightButton" and E.mode ~= "order" then
            GP:EditRemove(i)
        elseif button == "LeftButton" and E.mode == "order" then
            GP:EditPick(i)
        end
    end)
    b:SetScript("OnEnter", function(self)
        if not GameTooltip or not E then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local kind = E.kind[self.index]
        GameTooltip:SetText(kind == "stop" and L["Stop"] or L["Waypoint"], 1, 0.82, 0)
        if E.mode == "order" then
            GameTooltip:AddLine(L["Click the stops in the order you want to ride them."], 1, 1, 1, true)
        else
            GameTooltip:AddLine(L["Drag: move it. Right-click: take it out."], 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return b
end

-- Puts the handles on the stops and waypoints (or hides them all)
function GP:EditHandles()
    local pin = Pin()
    if not pin then return end
    GP.editHandles = GP.editHandles or {}
    local handles = GP.editHandles
    local used = 0
    local map = pin:GetMap()
    if E and E.mode ~= "draw" and map and map:GetMapID() == E.mapID then
        local w, h = pin:GetWidth(), pin:GetHeight()
        local scale = PinScale(pin)
        local orderAt = {}
        for k, i in ipairs(E.order) do orderAt[i] = k end
        for i = 1, N() do
            local kind = E.kind[i]
            if not (E.mode == "order" and kind ~= "stop") then
                used = used + 1
                local b = handles[used] or MakeHandle(pin)
                handles[used] = b
                b.index = i
                local size = (kind == "stop" and 12 or 9) / scale
                b:SetSize(size, size)
                b:ClearAllPoints()
                b:SetPoint("CENTER", pin, "TOPLEFT", E.pts[2 * i - 1] * w, -E.pts[2 * i] * h)
                local c = kind == "stop" and STOP_COLOR or kind == "via" and VIA_COLOR or BEND_COLOR
                b.fill:SetColorTexture(c[1], c[2], c[3], 1)
                b.num:SetText(orderAt[i] and tostring(orderAt[i]) or "")
                b.num:SetShown(orderAt[i] ~= nil)
                b:Show()
            end
        end
    end
    for k = used + 1, #handles do handles[k]:Hide() end
    -- the surface you draw on
    local pad = GP.editPad
    if E and E.mode == "draw" and map and map:GetMapID() == E.mapID then
        if not pad then
            pad = CreateFrame("Frame", nil, pin)
            pad:SetAllPoints(pin)
            pad:SetFrameStrata("DIALOG")
            pad:EnableMouse(true)
            pad:SetScript("OnMouseDown", function(self, button)
                if not E then return end
                if button == "RightButton" then
                    -- the last stroke back
                    local from = table.remove(E.strokes)
                    if from then for k = #E.stroke, from, -1 do E.stroke[k] = nil end end
                    GP:EditChanged()
                    return
                end
                E.strokes[#E.strokes + 1] = #E.stroke + 1
                self.down = true
            end)
            pad:SetScript("OnMouseUp", function(self) self.down = false; GP:EditChanged() end)
            pad:SetScript("OnUpdate", function(self)
                -- Alt held: the map moves under the mouse as usual
                local alt = IsAltKeyDown and IsAltKeyDown()
                if self.mouseOn ~= not alt then self.mouseOn = not alt; self:EnableMouse(not alt) end
                if not (self.down and E) then return end
                local x, y = Cursor()
                if not x then return end
                local s = E.stroke
                local p = Pin()
                local step = GP.DRAW_STEP / max(0.01, PinScale(p)) / max(1, p:GetWidth())
                local n = #s
                if n >= 2 and abs(s[n - 1] - x) + abs(s[n] - y) < step then return end
                s[n + 1], s[n + 2] = Round(x), Round(y)
                p:DrawDraft()
            end)
            GP.editPad = pad
        end
        pad:Show()
    elseif pad then
        pad.down = false
        pad:Hide()
    end
end

-- The drawn line so far (Pin:DrawDraft calls this with its line pool)
function GP:EditDrawStroke(pin, pool)
    if not (E and E.mode == "draw") then return end
    local s = E.stroke
    local n = floor(#s / 2)
    if n < 2 then return end
    local w, h = pin:GetWidth(), pin:GetHeight()
    local scale = PinScale(pin)
    local c = E.route.color or STOP_COLOR
    for k = 1, n - 1 do
        local line = pool:Get()
        line:SetColorTexture(c[1], c[2], c[3], 1)
        line:SetThickness(3 / scale)
        line:SetStartPoint("TOPLEFT", pin, s[2 * k - 1] * w, -s[2 * k] * h)
        line:SetEndPoint("TOPLEFT", pin, s[2 * k + 1] * w, -s[2 * k + 2] * h)
    end
    -- back to where it began (it's a loop)
    local line = pool:Get()
    line:SetColorTexture(c[1], c[2], c[3], 0.35)
    line:SetThickness(1.5 / scale)
    line:SetStartPoint("TOPLEFT", pin, s[2 * n - 1] * w, -s[2 * n] * h)
    line:SetEndPoint("TOPLEFT", pin, s[1] * w, -s[2] * h)
end

local HELP = {
    bend = "Click the line to put a waypoint in it, drag it where the way should go. Right-click a waypoint to take it out.",
    stops = "Drag a stop to move it, right-click it to take it out, click the map to add one.",
    order = "Click the stops in the order you want to ride them. The ones you don't click follow as they were.",
    draw = "Hold the left mouse button and draw the loop. Right-click: the last stroke back. Hold Alt to move the map.",
}
local MODE_NAMES = { bend = "Ways", stops = "Stops", order = "Order", draw = "Draw" }

function GP:SetEditMode(mode)
    if not E or not HELP[mode] then return end
    if E.mode == "order" and mode ~= "order" and #E.order > 0 then self:EditFinishOrder() end
    if E.mode == "draw" and mode ~= "draw" and #E.stroke >= 6 then
        if not self:EditFinishDraw() then return end
    end
    E.mode = mode
    E.order = {}
    self:EditChanged()
end

-- Something changed: the map, the handles and the bar again
function GP:EditChanged()
    self:EditHandles()
    self:DrawWorldMap()
    self:UpdateEditBar()
end

function GP:UpdateEditBar()
    local bar = self.editBar
    if not E then
        if bar then bar:Hide() end
        return
    end
    if not bar then
        local parent = WorldMapFrame
        bar = CreateFrame("Frame", nil, parent)
        bar:SetSize(640, 92)
        bar:SetPoint("TOP", parent.ScrollContainer or parent, "TOP", 0, -8)
        bar:SetFrameStrata("DIALOG")
        bar:EnableMouse(true)
        T.Panel(bar, 0.92)
        bar.title = T.Text(bar, "", "GameFontNormal", T.C.gold)
        bar.title:SetPoint("TOPLEFT", 12, -10)
        bar.modes = {}
        for k, mode in ipairs(GP.EDIT_MODES) do
            local b = T.FlatButton(bar, MODE_NAMES[mode], 92, 22)
            b:SetPoint("TOPLEFT", 12 + (k - 1) * 96, -30)
            b:SetScript("OnClick", function() GP:SetEditMode(mode) end)
            bar.modes[mode] = b
        end
        bar.help = T.Text(bar, "", "GameFontHighlightSmall")
        bar.help:SetPoint("TOPLEFT", 12, -60)
        bar.help:SetWidth(500)
        bar.help:SetWordWrap(true)
        bar.save = T.FlatButton(bar, "Save", 100, 22)
        bar.save:SetPoint("TOPRIGHT", -10, -8)
        bar.save:SetPrimary(true)
        bar.save:SetScript("OnClick", function() GP:EditSave() end)
        bar.undo = T.FlatButton(bar, "Undo", 100, 22)
        bar.undo:SetPoint("TOPRIGHT", -10, -34)
        bar.undo:SetScript("OnClick", function() GP:EditUndo() end)
        bar.cancel = T.FlatButton(bar, "Cancel", 100, 22)
        bar.cancel:SetPoint("TOPRIGHT", -10, -60)
        bar.cancel:SetScript("OnClick", function() GP:EditCancel() end)
        self.editBar = bar
    end
    local stops, vias = 0, 0
    for _, k in ipairs(E.kind) do if k == "stop" then stops = stops + 1 else vias = vias + 1 end end
    bar.title:SetText(L["%s  -  %d stops, %d waypoints%s"]:format(E.route.name, stops, vias,
        E.fixed and ("  -  " .. L["own order"]) or ""))
    for mode, b in pairs(bar.modes) do b:SetPrimary(mode == E.mode) end
    local shown = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    if shown ~= E.mapID then
        bar.help:SetText(L["Go back to %s on the map to draw there."]:format(self:MapName(E.mapID)))
    else
        bar.help:SetText(L[HELP[E.mode]])
    end
    bar:Show()
end
