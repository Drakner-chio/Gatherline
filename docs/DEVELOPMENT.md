# Gatherline – development notes

Everything that is only relevant for working on Gatherline. The player-facing
description is the [README](../README.md).

## Releasing

One click: go to **Actions → Release → Run workflow**, enter a version like `1.1.0` or
`1.1.0-beta1` and start it. The workflow creates the tag itself. Versions with `beta`
or `alpha` are uploaded as test versions.

Alternatively push a tag yourself:

```bash
git tag v1.1.0
git push origin v1.1.0
```

The GitHub Action builds the zip with the [BigWigs Packager](https://github.com/BigWigsMods/packager)
(`.pkgmeta`: no libraries, nothing to download; `README.md`, `docs/`, `tests/` and
`media/icon-400.png` stay out of the zip; `## Version: @project-version@` is filled in from
the tag; `CHANGELOG.md` becomes the release notes) and attaches it to a GitHub release. It
also uploads to the stores that are set up:

| Store | In `Gatherline.toc` | GitHub secret |
|---|---|---|
| CurseForge | `## X-Curse-Project-ID: …` | `CF_API_KEY` ([API tokens](https://authors.curseforge.com/account/api-tokens)) |
| Wago Addons | `## X-Wago-ID: …` | `WAGO_API_TOKEN` (Wago developer dashboard) |

Secrets go into the GitHub repo under *Settings → Secrets and variables → Actions*.

The CurseForge project description is in [`curseforge.md`](curseforge.md), the project
logo (400×400) in [`../media/icon-400.png`](../media/icon-400.png); both logos are drawn by
[`logo.py`](logo.py). On CurseForge, set GatherMate2 as a *required dependency* and
Shortest Path Forever as an *optional dependency*.

## Tests

```bash
lua5.1 tests/run.lua                                         # everything, with a fake game API
luajit tests/walk_spec.lua ../shortest-path-forever          # walking search on the real walking maps
luajit tests/shared_data_spec.lua ../shortest-path-forever   # our copy and Shortest Path's side by side
luajit -joff tests/walk_bench2.lua ../shortest-path-forever dunmorogh   # straight vs. ground, real yards
```

`../shortest-path-forever` is a checkout of Shortest Path Forever (for its `Nav/` files and
`tools/load_nav.lua`).

## Testing in the game

- New files (textures, Lua files) are only picked up after restarting WoW; `/reload` is not enough.
- Errors: install BugSack + BugGrabber.

Gathering routes for **World of Warcraft: Forever** (interface 16001): the shortest loop through the herb and ore nodes GatherMate2 has recorded, measured over the real ground with Shortest Path Forever's walking maps, drawn on the world map and the minimap, and ridden with Shortest Path Forever's guidance.

- Licence GPL-3.0-or-later (`LICENSE`), because `Routing/` is Shortest Path Forever's GPL code.
- Grew out of GatherPath Forever 1.12.1 by severd8 (MIT, `LICENSE-MIT-GatherPathForever`): the route solver (`Optimize.lua`) and much of `Core.lua` are still that code. Everything a player sees (`Theme.lua`, `Options.lua`, `Locale*.lua`, the logo) is Gatherline's own. The look is inspired by modern flat UIs (dark panels, hairline edges, one accent); no code or art from EllesmereUI (all rights reserved) or anyone else.
- Before 1.0.0 it was called GatherPath Plus (`GatherPathPlusDB`, `/gpp`).

## Files

- `Gatherline.toc` — `GatherlineDB` (settings and routes, account wide). `## OptionalDeps: GatherMate2, ShortestPathForever, GatherPathPlus, GatherPathForever`: the last two only so their saved routes are loaded first, for bringing them over.
- `Locale.lua`, `Locale_deDE.lua` — `ns.L`: `L["English text"]` returns the translation for the game's language, else the key. Keys are whole English texts, format codes in the same order (Lua's `format` has no positional `%1$s`). Theme widgets translate the texts they're given (`Text`, `Card`, `Note`, `Tooltip`, `LabeledSwitch`, `Slider` incl. suffix and zero text, `FlatButton`, `Dropdown` labels, menu labels/subs/groups); everything else calls `L[...]` itself. To check German coverage: collect keys (see git history of this note) and compare with `TRANSLATIONS.deDE`.
- `Theme.lua` — Gatherline's look and widgets. Colours in `C` (jade accent `3fd0a0`), font `Fonts\ARIALN.TTF`. `T.Window(opts)`: header (logo, name, version, close), the menu down the left with group headings (`tab.group`), each page with a title and a short line (`tab.sub`), body below at -44. `FlatButton` (`:SetPrimary(true)` = jade), `T.IconButton(parent, texture, size)`, `T.Upper` (knows ä/ö/ü). `Disabler` calls `:Restyle()` when there is one (buttons); `Swatch:Paint(c)` is a different thing. `T.WINDOW.PAGE_W` 530, `BodyHeight(h)` = h - 48 - 34 - 60.
- `Options.lua` — pages: My routes (rows 92 apart as cards: colour strip at the left (`Swatch`), name, Start (primary), then icon buttons Turn round, Edit, Rebuild, Delete; two info lines; Show), New route, Guidance (Moving on, Stop names, On the map while you ride), Map & lines, No-go areas (`taboo` key internally), About (status of GatherMate2 / Shortest Path / walking map, Bring routes over, credits). `GP.ui` keeps the widgets the tests use.
- `Core.lua` — settings, GatherMate2, routes, drawing, minimap button, `/gl` (`/gatherline`), events, bringing routes over (`GP:ImportSource`, `GP:ImportRoutes(quiet)`: from `GatherPathPlusDB` or `GatherPathForeverDB`, skips same zone + name, copies no-go areas of zones without any, merges the skip list; by itself at `PLAYER_LOGIN` when Gatherline has no routes and `db.imported` isn't set).
- `Sources.lua` (since 1.1.0) — where nodes come from. `GP.Sources.list` = GatherMate2 (`_G.GatherMate2`: `GetNodesForZone`, `DecodeLoc`, `GetNameForNode`, `gmdbs`, messages `GatherMate2NodeAdded/Deleted`) and GatherLite (`LibStub("AceAddon-3.0"):GetAddon("GatherLite", true)`: `GetNodesForMap(type, mapID)` → runtime nodes `{ posX, posY, mapID, object, type }` incl. its predefined database for the kinds it shows, `GetNodeObject(id).name` → `translate("node." .. name)` for the shown name (cached per object id), `IsIgnored(id)` honoured, `On("nodes:added", fn)` for new nodes). GatherLite types herbalism/mining/fishing/containers map to our (GatherMate2) kinds Herb Gathering/Mining/Fishing/Treasure, so saved routes match. `Sources.EachNode` merges: with two sources, a node of the same name within `GP.DUPLICATE_YARDS` (15) of one from an earlier source is skipped (grid buckets). `GP:HasNodeSource()`, `GP:SourceNames()`; `GP:EachNode/Kinds/GatherZones/ListenToGatherMate` go through it.
- `Optimize.lua` — the solver (see below), `Walk.lua` + `Routing/` — walking search, `Navigation.lua` — Start.
- `media/Logo.tga` — 64 x 64, and `media/icon-400.png` (CurseForge), both from `docs/logo.py` (a loop with four nodes and an arrow on a dark rounded square).

## Routes

- `LoadSettings` clears `merge` from routes and `db` (since 1.3.0); their saved `points` are kept, so old routes look the same until Rebuild/Edit.
- A route: `id`, `mapID`, `name`, `kinds` (`{ [GatherMate2 kind] = { [node name] = true } }`), `sight` (yards the loop passes within of each node, 0 = off; missing on 1.0 routes = 0), `nodes` (how many nodes it was made from; `GP:RouteNodes`, falls back to `NodeCount` = stops), `color` `{r,g,b}`, `shown`, `points` (flat `{ x1, y1, x2, y2, ... }`, map positions 0–1 rounded to 4 places, in loop order), `length` (yards). `working` is set while the solver runs (not drawn, not added to).
- Editing (`GP:EditRoute(route, opts)`, since 1.2.0): same checks as `NewRoute` (the name check skips the route itself), sets the new zone, kinds, name and sight, then `Build`s it in a job keeping `id`, `color` and `shown`. If no loop comes out (fewer than 2 stops) every changed field goes back. `opts.mapID` missing = its own zone.
- Skip list (since 1.11.0): `db.skip` = `{ [node name] = true }`, global (every zone, every kind; names, not GatherMate2 ids, since that's what routes keep). `LoadSettings` keeps only string keys set to `true`. `GP:IsSkipped`, `GP:SetSkipped(name, on)` (calls `Changed`), `GP:SkippedNames()` (sorted, for `/gl skipped`). Skipped names are left out by `CollectNodes` (so routes that still list one in `kinds` drop it on Rebuild/Edit; nothing is rebuilt by itself), `AddNode`, `RouteName` (and its "whole kind" count) and `GP:AnyPicked(kinds)`, which `NewRoute`/`EditRoute` and the Make button use instead of "any name in kinds". `ZoneNodes` entries carry `skip`. New route: the node switches take right-clicks (`RegisterForClicks("LeftButtonUp", "RightButtonUp")`): right-click toggles the skip (and unpicks it), a left-click on a skipped one unskips and picks it; skipped ones show off with a grey "(n) - skipped" label; Select all and its Clear all state ignore them. Skipping doesn't touch `route.kinds`, so unskipping and Rebuild brings the nodes back.
- Taboo areas (since 1.12.0): `db.taboos` = `{ [mapID] = { { x1, y1, x2, y2, ... }, ... } }`, map positions 0-1 (rounded to 4 places), at least 3 corners; `LoadSettings` drops anything else. `GP:Taboos(mapID)`, `GP:AddTaboo(mapID, xy)` (turned down under 3 corners, or if `O.SelfCrossing` in yards), `GP:DeleteTaboo(mapID, i)`, `GP:InTaboo(mapID, x, y)`. Both bump `GP.tabooVersion` (the `WallsFor` cache key), call `Changed` and `GP:RebuildZone(mapID)`: every route on that map goes into `GP.queue`; `GP:PumpQueue()` starts the next `RebuildRoute` when no job runs (called from `RunJob` when a job ends). `Build`: `WallsFor(mapID)` (cached `O.Walls` in yards), drops nodes inside one (`route.taboo` = how many; `GP:TabooNote` adds "N nodes in taboo areas left out." to the made/changed/rebuilt chat lines; `route.nodes` counts only the ones used), `O.SetWalls(walls)`, `O.Expand(O.Shortcut(...))`, `O.SetWalls(nil)` (also on a job error). The bends are saved in `route.points` like stops, so drawing, arrows, the line to the route and `RouteLength` need nothing new; `NodeCount` (stops) counts them, `RouteNodes` doesn't. `AddNode`: a node inside an area is ignored; otherwise `BestInsert`/`Place` run with the walls and the `walls:Path` bends of both new legs go in with it. `RemoveNode`: the corners between the two stops that now meet go in.
- Solver walls (Optimize.lua, since 1.12.0): `O.Walls(polys)` (yards, flat lists) puts each polygon anticlockwise, keeps its edges with boxes, and makes the bend points: every corner that sticks out, pushed out along both edge normals by `MARGIN` (3 yards; `O.WALL_MARGIN`), dropped if inside another area; all-pairs shortest ways between them (Floyd-Warshall with `nxt`, `O.Pause` per row). `walls:Inside(p)` (ray casting), `walls:Blocked(a, b)` (box test, then `Crosses` against every edge; touching counts), `walls:Dist(a, b)` (straight if clear, else via `Info(p)`: the corners p sees (`Seen`) and its yards to every corner (`To`), min over the corners b sees; no way at all = 100 x straight; cached per pair, keyed by each point's info, which is remade when a point moves), `walls:Path(a, b)` (the bend points, new tables). `O.SetWalls(w)` makes the module's `Dist` the walled one: the solver (Nearest, Neighbours, 2-opt, Or-opt, shakes), `O.Length`, `BestInsert` and `Place`'s cost all use it; `Euclid` is the straight one, used for grouping radius/reach, `SegDist`, how far a stop moved. With walls, `Group` only groups nodes with a clear line to the first, and falls back to that node if the middle is inside an area or can't see a member; `Place` only takes spots outside the areas with a clear line to the node (`Clear`), else the node itself. `O.Expand(stops)` puts each blocked leg's bends in (`bend = true`). Measured (lua5.1, one block across a 1000 x 1000 field): 200 nodes 0.21 -> 0.52 s, 500 nodes 0.45 -> 1.03 s; with passes within 100 about 2x too.
- World map (since 1.12.0): the pin's `taboo` pool (ARTWORK, under the routes) draws the areas of the map shown (own map only, not on the continent) when `db.tabooShow` (default on, on the Taboo areas tab, not reset by Restore defaults) or while drawing: a red outline (`GP.TABOO_COLOR`, 2 px) and diagonal hatching from `GP.HatchSpans` (lines x + y = c every `GP.HATCH_GAP` 12 screen px, cut against the outline; max 600). Drawing (`GP:StartTaboo(mapID)`, not in combat): `OpenWorldMap(mapID)`, `WorldMapFrame:AddCanvasClickHandler(TabooClick, 100)` (Blizzard_MapCanvas: handlers run on a click, not a drag, with normalized cursor x, y; returning true stops the map's own zoom/navigation, so panning and the scroll wheel still work). Left-click adds a corner, right-click takes one back (with none, it returns false so the map zooms out); clicks on another map pass through. The pin's OnUpdate (our own frame) redraws the `draft` pool: corners, and a line to `map:GetNormalizedCursorPosition()`. `GP.drawBar` (our frame, child of WorldMapFrame, at the top of its ScrollContainer, DIALOG strata): title with the corner count, help (or "Go back to <zone>" on another map, updated from `Provider:OnMapChanged`), Finish (`GP:FinishTaboo`, needs 3 corners) and Cancel (`GP:CancelTaboo`); both remove the handler and reopen the window on the tab (`GP:TabooTabInWindow`).
- Taboo areas tab (Options.lua, `BuildTaboo`, 4th sidebar tab, icon INV_Misc_Bone_Skull_01): zone dropdown (zones with nodes, areas or routes, and yours) and My zone, a note, Draw a taboo area (Keep drawing while one is under way there), Show on the world map, then a scrolling list (rows 30 apart): "Area N - n corners, about W x H yards" (bounding box), Show (opens the map there) and Delete (asks first).
- Names are unique per zone: `GP:RouteNamed(mapID, name, except)` compares trimmed, case-insensitively. `NewRoute` (typed or made-up name) and `RenameRoute` turn a taken name down with a chat line; `RenameRoute` returns false and the row's box goes back to the old name. Before this, a same-named route with the same nodes drew the identical loop under the first one, so it looked missing.
- Yards: `GP:MapYards(mapID)` from `C_Map.GetMapWorldSize`, else the world positions of the map's corners (`C_Map.GetWorldPosFromMapPos`; the world's x runs north, y west). A map the game can't measure is taken as 1500 x 1000 for the solver.
- Work is spread over frames (`GP:RunJob`): one job at a time, ~10 ms a frame (`debugprofilestop`). 600 nodes is about 0.8 s of work outside the game since 1.7.0 (about 4 s before). Each `Step` is meant to be a similar slice of work to before (about 1.5-2 ms outside the game between pauses).
- GatherMate2: `GetNodesForZone(mapID, kind, true)` (coord, nodeID), `DecodeLoc(coord)` (x, y), `GetNameForNode(kind, nodeID)`, `db_types`. Zones with data come from its saved variables behind `gmdbs[kind]` (`__gm2_base_storage` and `__gm2_storage_map`). Messages `GatherMate2NodeAdded` / `GatherMate2NodeDeleted` (zone, kind, coord, name) through `GatherMate2.RegisterMessage(listener, ...)`. All calls are in `pcall`.
- New nodes (`AddNode`, if `db.autoAdd`): into each route on that map with that kind and name, at `O.BestInsert`, unless a stop is already within 5 yards or a leg within `sight` yards; with `sight` the new stop goes at `O.Place` between its neighbours. Deleted nodes (`RemoveNode`) leave routes without sight, if within 1 yard (the others wait for Rebuild).

## Drawing

- World map: a data provider (`WorldMapFrame:AddDataProvider`) with one pin the size of the canvas (`DenormalizeHorizontalSize(1)`), frame level type `PIN_FRAME_LEVEL_MAP_HIGHLIGHT`, ignoring the global pin scale. `Pin:Draw` draws the shown routes of the map shown, and of its child zones on a parent map (`C_Map.GetMapRectOnMap`, lines half as wide). Widths are divided by the canvas zoom so they stay the same on screen; `OnCanvasScaleChanged` redraws.
- Minimap: a frame over `Minimap` with lines, redrawn at most every 0.03 s and only when your position, facing, the zoom (`C_Minimap.GetViewRadius`) or a setting changed. Your position is `C_Map.GetPlayerMapPosition(route.mapID, "player")` (nil off that map: nothing drawn). Pixels per yard = half the minimap's width / view radius. With `rotateMinimap` on, offsets (east, south) turn by `GetPlayerFacing()`: x' = x cos f − y sin f, y' = x sin f + y cos f. Segments are clipped to the circle (`ClipCircle`), or to the square if `GetMinimapShape()` says anything but ROUND (`ClipSquare`).
- Lines come from pools (`LinePool`): a white texture tinted with `SetVertexColor`, `SetThickness`.
- Color and opacity (since 1.5.0), each map on its own: `db.worldAlpha` / `db.minimapAlpha` (percent, 10-100; replaced the shared `db.alpha`, which `LoadSettings` copies into both once and then clears), `db.worldRouteColor` / `db.minimapRouteColor` (default true: each route's `color`), else `db.worldColor` / `db.minimapColor` `{r,g,b}` (default gold). `GP:LineColor(route, "world"|"minimap")` picks the color, `GP:SetLineColor(where, r, g, b)` sets the map's one color. `LoadSettings` copies table defaults fresh and puts a broken color back to the default, clamping each part to 0-1. The minimap's redraw key includes its opacity and color settings.
- Range circle (since 1.7.0, `db.range`, off to start): `GP:DrawRange`, a 64-sided ring of `db.rangeYards` (100, 20-200) round the minimap's middle in its own pool (`mm.ring`), width 2, `db.rangeColor` (default blue `{0.25, 0.80, 1}`) at `db.rangeAlpha` (60%). Clipped like the routes (round or square), so with the minimap zoomed in past it nothing shows. Drawn before the `db.minimap` check, so it stays with the route lines off (and right-click hiding leaves it); redrawn only when its key (view radius, minimap width, its settings, shape) changes. Display tab: a "Range circle" card between Lines (now 214 tall) and More (now at -332, 78 tall, note at -56) to fit the 410 page: switch and color square on top, radius and opacity sliders under.
- Direction arrows (since 1.8.0, `db.arrows` on, `db.arrowsReverse` off; global, not per route): `GP.ArrowMarks(xs, ys, n, spacing, reverse)` walks the loop from stop 1 (reversed: 1, n, n-1, ... 2) and puts a mark every `spacing` pixels of the way round, the first at half a spacing, so the spacing is even across short and long legs and the marks stay put on the route as you move; capped at 2000; none for fewer than 3 stops. `DrawArrow` makes a ">" of two lines from the tip (half the size ahead of the mark) to wings a size behind and 0.6 x size to each side, in the line's color, opacity and width. Own pools (`pin.arrows`, `mm.arrows`) so the route line pools still hold one line per leg. Gaps `GP.ARROW_GAP` (screen pixels): world map 80 (divided by the canvas zoom like the width), minimap 40. Sizes: world `max(8 / scale, width * 3)`, minimap `max(7, minimapWidth * 3)`. On the minimap only arrows whose mark is `size` inside the edge are drawn (circle or square); its redraw key includes both settings, and turning the minimap lines off clears its arrows. Display tab: a card at -224 under Lines with Show arrows and Reverse direction (dimmed while arrows are off); called "Direction arrows" (60 tall) in 1.8.0, "Following a route" (90 tall, with Line to the route at -60) since 1.9.0. Range circle at -324 and More at -432 (page ends at 510 of 530). Since 1.10.0 the gaps between cards are 6 instead of 10 (Following a route at -220, Range circle at -316, More at -420, ending at 498) to fit Restore defaults (150 x 22) at -506, bottom left, ending at 528 of 530.
- Line to the route (since 1.9.0, `db.joinLine`, on): in `DrawMinimap`, `GP.NearestOnLoop(sx, sy, n, 0, 0)` (closest point on any leg; 2 stops = one leg) for every route drawn, and the nearest of all gets `DrawJoin`: dashes `JOIN_DASH` 6 on, `JOIN_GAP` 4 off, from the middle toward it, stopping at the point or the minimap's edge (`inside`, or the square's edge in that direction), in that route's minimap color and opacity, `minimapWidth - 1` wide (at least 1). None within `JOIN_MIN` (20 yards). Own pool `mm.join`; the redraw key includes the setting; cleared with the minimap lines.
- Lap time (since 1.9.0): `GP:LapTime(route)` = length / `GP:Speed()` in words ("under a minute", "about N min", "about H h MM min"). `Speed()` is `db.speed` (yards/s) or `FOOT_SPEED` 7. `GP:SampleSpeed()` runs from the minimap frame's OnUpdate about every 2 s (60 ticks of 0.03): `GetUnitSpeed("player")`'s run speed, skipped if `issecretvalue` says it's hidden (Forever marks GetUnitSpeed `SecretWhenUnitStatsRestricted`), not a number, at most 7.5 (on foot) or over 100; rounded to 0.1 and kept in `db.speed`; all in `pcall`. When it changes with the window open, the window refreshes. The Routes row's second line is now "About N min a lap[ on foot][  -  passes within N yards]" (" on foot" while `db.speed` is unset).
- Restore defaults (since 1.10.0): the Display tab's bottom button (`GP.ui.restoreDefaults`) asks with `GP:Confirm`, then `GP:RestoreDefaults()` sets every key in `GP.DISPLAY_KEYS` (Core.lua, next to `GP.DEFAULTS`) back to `GP.DEFAULTS` (color tables copied, so later changes never touch the defaults), clears `db.hiddenWas`, calls `UpdateMinimapButton` and `Changed`. Not reset: routes, `minimapAngle`, `sight` (New route's slider), `nextColor`, `speed`. A test fails if a new `GP.DEFAULTS` key is neither in `DISPLAY_KEYS` nor in its `notOnTab` list, so add new Display settings to `DISPLAY_KEYS`.
- Right-click on the minimap button (`ToggleLines`) turns both kinds of line off and remembers which were on (`db.hiddenWas`).

- 1.2.0 bug (fixed 1.2.1): `r.rebuild` (a plain `FlatButton`) never had `T.Disabler`, so `r.rebuild:SetDisabled` in the Routes refresher was a nil call as soon as a zone had a route. `GP:RefreshConfig` runs the refreshers in order, so the error stopped everything after it: New route's zone menu kept `keys = {}` (clicking it did nothing), its label and note stayed empty and the sliders never got their `Refresh`. Since 1.0.0; it only showed once a route existed. The test stub hid it because any unknown method on a fake frame was a no-op; now the methods the addon adds itself (`ADDON_METHODS` in `tests/wowstub.lua`: `SetDisabled`, `SetOn`, `IsOn`, `SetHover`, `Paint`, `Refresh`, `Choose`, `SetContent`) read nil unless added, as in the game. Add to that list when Theme.lua or Options.lua grows another such method.

## Tests

`lua5.1 tests/run.lua` (also run by GitHub Actions on every push and before every release). `tests/wowstub.lua` fakes the game: frames take any method (a field never set reads as a function, so tests use `rawget`), `Show` on a hidden frame runs its OnShow, lines remember their points, a world map that makes pins from the mixin, Elwynn Forest in Eastern Kingdoms, and `FakeGatherMate` with nodes and messages. `tests/run_tests.lua` checks the solver (the shortest loop on 8 nodes, a shuffled ring), making routes from the window, world map and minimap lines (positions, rotation, clipping), nodes found and deleted later, New route opening blank, editing a route (cancel, name clash, save, no nodes), renaming, hiding and deleting, direction arrows (spacing, reversing, the minimap edge, off), lap time (speeds, hidden speed), the line to the route (direction, dashes, edge, off), Restore defaults, the skip list (right-click, Select all, new nodes, rebuild, /gl skipped, saved list), taboo areas (the solver's walls: inside, blocked, ways round a block and a U, no leg through one on random fields with and without passes within; drawing on the map, Finish, Cancel, combat, other maps, saved areas, nodes left out, rebuilt routes, nodes found and deleted, hatching, the tab and Delete), saved data, and no GatherMate2.

**Not yet seen in game**: everything (first release). Also (1.12.0): the canvas click handler (clicks becoming corners, panning and zoom still working), the draw bar's place over the map and its strata, the hatching's look and cost, routes rebuilt with taboo areas (time in game), and the Taboo areas tab's layout. Also (1.11.0): right-clicking the New route switches (and whether GatherMate2 keeps Poor/Wilted nodes under their own names, which the skip list needs). Also (1.10.0): the Restore defaults button fitting under the More card. Also (1.7.0): how long routes take in game now, the range circle against Find Herbs/Minerals' real range, and the Display tab fitting its three cards. Worth checking first: lines on the world map (layer, width when zoomed), minimap lines lining up with GatherMate2's minimap icons (and turning with a rotating minimap), and `GetMapWorldSize` giving Forever's zone sizes. Also (1.1.0): the New route tab with both sliders fitting under the list, and how far Find Herbs/Minerals really shows nodes (to pick the best default for Pass within). Also (1.9.0): the line to the route against GatherMate2's icons, the remembered mount speed (GetUnitSpeed's run speed while mounted) and the lap times it gives, and the Routes row's second line fitting. Also (1.8.0): arrow size and spacing on both maps, and the Display tab's four cards fitting. Also (1.5.0): the Display tab's Lines card with the two color rows, and the color picker opened from its Line color squares. Also (1.2.1): Edit, Rebuild and Delete fitting beside the name box on a route row, the two info lines and Show under them; Cancel under Save changes on the New route tab.

## Gatherline (fork)

- Renamed throughout (`Gatherline`, `/gl`, `GatherlineDB`, `GatherlinePinTemplate`) so it loads beside GatherPath Forever. `## OptionalDeps: GatherMate2, ShortestPathForever`.
- `Navigation.lua` (Baustein 1): `GP:StartNav(route, laps)`, `GP:StopNav(quiet)`, `GP:IsNavigating(route?)`, `GP:NavStatus()`, `GP:NavCandidate()`. Positions p = 1, 2, ... along the loop from the joining stop in the arrows' direction (`db.arrowsReverse`), `last` = laps * n + 1 or huge (`db.navLaps`, 0 = endless). `Send(p)` hands `NAV_AHEAD` (10) stops to `ShortestPathForever.API.NavigateRoute` as owner `Gatherline`; a 0.5 s ticker (plus `Subscribe`, deferred a frame) reads `CurrentStop`: heading for the last stop handed over -> `Send(p)` again; within `NAV_CATCH` (40) yards of one of the next `NAV_CATCH_AHEAD` (6) stops -> `Send(q + 1)`; `Ended` "arrived" -> next batch or finish; "cleared"/"replaced"/"cancelled" -> stop. Refused (combat, Journeys off) -> `pending`, retried, given up after `NAV_GIVE_UP` s outside combat. Joining: nearest stop in the route's zone, else the quickest of `NAV_SAMPLES` (8) by `API.Estimate`. Stops if the route is deleted, rebuilt or edited (`route.points` replaced). Routes tab: name box 162 wide, a Start/Stop button after Delete, the second info line shows `NavStatus` while riding.
- `Session.lua` (since 1.2.0) — gathering and statistics. `UNIT_SPELLCAST_SUCCEEDED` for "player" with a gathering spell (`GP.GATHER_SPELLS`, compared by id and by name) -> `GP:RecordHarvest(mapID, x, y)` at the player's position into `GP.harvests` (session only, `HARVEST_KEEP` 1 h). `GP:WasHarvested(mapID, x, y, seconds)` = a harvest within `HARVEST_YARDS` (15). Smart laps (Navigation): `StopLabels` also returns `members[i]` (node positions per stop); `Empty(p)` = the stop has nodes and all were harvested within `db.navRespawn` minutes (never the final position); `Send(p)` skips empty positions, keeps the positions it sent in `nav.chunk` (CurrentStop index -> position) and marks skipped ones in `nav.skipped`; if all are empty it sends p anyway. Statistics in `route.stats` {laps, best, lapTime, rideTime, gathered, value}: a lap is timed from reaching its first stop (`NoteLap`, `GP:RecordLap`), riding time = laps + the part of the lap you stopped in (`Halt`). Loot: `CHAT_MSG_LOOT` within `LOOT_WINDOW` (20 s) of a gathering cast, parsed with `LOOT_ITEM_SELF(_MULTIPLE)`, valued with `Auctionator.API.v1.GetAuctionPriceByItemLink`. `GP:StatsLine(route)` on the route card's third line (ROW_H 104) and in `/gl stats`.
- `Share.lua` (since 1.3.0) — `GP:ExportRoute(route)` → `GL1^<check>^mapID^name^r,g,b^sight^nodes^length^walked^walkFactor^kinds^points^drawn`; text fields escape `% ^ ~ ; = , |` and whitespace as `%XX` (so whitespace can be stripped on paste); kinds `kind=name~name;kind=…`; positions (points, drawn) as 3 chars each from a 64-char alphabet, value `(v + 0.5) * 10000` (exact for the 4-decimal rounding routes use). `<check>` = djb2-style sum mod 16777213 of the body, 6 hex digits. `GP:ParseShared(text)` → route or nil, why; `GP:ImportShared(text)` adds it (name taken in the zone → "Name (2)"). `GP:ShareWindow(route?)`: copy box (text kept read-only) or paste box with Import. `GP:RankedRoutes(list)` sorts routes with ≥ `BEST_MIN_SECONDS` (600) ridden by copper/h, then nodes/h; `GP:BestRouteOn(mapID)` needs two; `GP:PrintRanking()` = `/gl stats all`.
- `Skills.lua` + `Skills_Data.lua` (since 1.4.0) — `ns.NODE_SKILL[name] = { kind, orange, yellow, green, grey }` for every localized herb/ore name GatherLite knows (regenerate with `python3 tools/make_skills.py <gatherlite checkout> > Skills_Data.lua`; some nodes have only the minimum). `GP:ProfessionRank(kind)`: `C_SkillInfo.GetSkillLineInfoByID(182 / 186)` (rank + modifier), else the skill lines by localized name; nil = unknown (then nothing is filtered); tests set `GP.FAKE_RANKS`. `GP:Difficulty(name, kind)` → red/orange/yellow/green/grey; `GP:SkillTag` = coloured minimum after a node's name on New route; `db.onlyGatherable` hides red ones there and at Make route. `GP:SkillUpZones()` scores zones by orange 1, yellow 0.75, green 0.25 per node (`GP.SKILL_UP`) for learned professions; *Where to skill up* / `/gl skill` prints the top 5 and picks the best zone with its orange and yellow nodes.
- `Tours.lua` (since 1.5.0) — `db.tours = { { id, name, stages = { routeID... }, laps, loop } }` (`GP:Tours()` checks them and drops deleted routes; at most `TOUR_MAX_STAGES` 12). `GP:StartTour(tour)` sets `GP.tourRide = { tour, stage }` (stage = its route in your zone, else 1) and rides it with `GP:StartNav(route, tour.laps)`. Navigation's `Finish` (laps done) calls `GP:TourNext()` a frame later: next stage, back to 1 if `loop`, else done; in combat it waits. Any other end of a ride (`Halt` without `finishing`: Stop, cleared, another Start, route deleted) ends the tour (`GP:EndTour()`). `NavStatus` adds ", tour k/n". Page *Tours* (key `tours`): list of tour cards, editor with name, laps slider, start-over switch, ordered stages (up/down/take out) and an Add dropdown.
- `Hud.lua` (since 1.6.0) — three parts (`GP.hudParts`: compass, lens, card), frames `GatherlineHud_<key>` on UIParent, driven by one OnUpdate every `HUD_TICK` (0.04 s) from `GP:HudState()` (Navigation: ahead stops with label/kind/empty, a state per stop of the lap, elapsed lap time) or, with `GP.hudPreview`, made-up stops round you. Hidden without a ride, without `GetPlayerFacing`, or in combat if `hud.combat` is off. `GP.HudRelative(map, px, py, x, y, facing)` → yards right, yards ahead, angle (facing = radians anticlockwise from north). Compass: ±60° on 520 px. Lens: disc of `hud.lensRange` yards drawn as an ellipse 170×72 (narrower farther off), route = `GP:DrawPoints` segments within 1.5× range, clipped, up to 140 `Line`s. Card: up to 40 dots, else a bar; delta to best = elapsed / share of stops done − best. Settings `db.hud` = { compass, lens, card, lensRange, locked, combat, pos[key] = { point, x, y }, parts[key] = { scale %, font %, alpha % } } (`GP:HudPart(key)`; texts made with `Label` while a part is built are noted in `f.labels` and resized by `font`; the mouse wheel over an unlocked part changes its scale); page *Gathering HUD* (key `hud`).
- `Routing/PathGrid.lua`, `Path.lua`, `PathJobs.lua`: Shortest Path Forever 1.34.3 at first, now SPF v1.61.3 (91c3f9e8; 1.16.1 synced all four with a three-way merge from ee567227, tested on 1.59.5, 1.60.1-beta.1 and 1.61.3 maps; 1.14.0 had main ee567227 (1.60.1-beta.1+); 1.12.2 had 1.59.2; 1.11.2 synced PathGrid and Path from 1.53.0; since 1.11.0: the maps' dry-walk links, a drop record's cost + 2048 = WALK_MARK, read as walks, not falls; since 1.10.5: format 4 maps, `MAX_FORMAT = 4` in our `Data()` block, and `Routing/PathCeiling.lua` copied unchanged for their ceilings; since 1.10.4: SPF 1.43's maps can't be read by older copies although still format 3; `ns.Band` left out, Gatherline's points carry no height band; PathJobs' `geterrorhandler` spot goes to `ns.OnWalkError`), unchanged but for a header and `Data()` in PathGrid.lua (since 1.0.1): it hands out a view of `ShortestPathForeverPathData[map]` with our own `graph`/`grid`/`height`/`floor` tables for decoded strings (packed data only), because both copies drop decoded strings (`trimGraphs`, cache trims, `Reset`) and sharing them made each read strings the other had just dropped (`tests/shared_data_spec.lua` runs both side by side with tiny caches). Our own `ns.Path`; roads off (their data is SPF's private namespace). Reads the global `ShortestPathForeverPathData`, but decodes into its own tables (see above). `Path.cacheKB` lowered to 8192 in Walk.lua.
- `Walk.lua`: `Walk.Point(mapID, x, y)` (zone map pos -> `{ map = continent, x, y }`, world yards, x north, y west), `Walk.MapPos`, `Walk.Ready`, `Walk.Cost`, `Walk.Costs` (one `FindMany`), `Walk.Line`, `Walk.Cancel`. `/gl walk` = `GP:WalkTest()`.
- Next (Baustein 2): after `O.Group` in `Shortcut`, `Walk.Costs` from each group spot to its ~12 nearest; detour factor per pair (walk / straight, default 1); `O.SetDist` (like `O.SetWalls`) so `Dist` = Euclid x factor. Needs `Build` to fetch costs before solving (async, then `RunJob`).
- Tests: `tests/wowstub.lua` loads the new files; `tests/run_tests.lua` step "riding a route with Shortest Path Forever" fakes the API. `tests/walk_spec.lua` (luajit + an SPF checkout) runs Walk on the real walking maps.
- Baustein 2 (0.2.0), `db.walkRoutes` (default on, switch "Follow the ground" on New route at y - 92, disabled while `Walk.Ready` says no). `Build`: `O.GroupFor(pts, radius)` (Shortcut's grouping, pulled out), then `WalkDetours` (Core.lua): `Walk.Costs` from each spot to its `WALK_NEAR` (8) nearest, `WALK_PARALLEL` (4) at a time; the job waits with `GP:JobWait()` (yields "wait", which ends `RunJob`'s frame); `route.walkDone/walkOf` drive the Routes row's progress line; gives up after `WALK_TIMEOUT` (120 s). Raw yards (false = no way) go to `O.DetourFactors(spots, walks, WALK_SLACK 40, WALK_NO_WAY 25)`: graph of measured walks (each pair the longer way if both measured; within slack or under `O.DETOUR_MEASURED` 1.2 x straight = straight), Dijkstra from every spot, factor = graph way / straight (under `O.DETOUR_THROUGH` 1.5 through the graph = 1). `O.SetDetour(spots, f)` makes `Dist` = (walls or straight) x factor between the points' spots (`.anchor`: spots get theirs, Shortcut's stops and `O.Place`'s points inherit their node's, others take the nearest spot once). `GroundLoop`: three candidates (no detour, f, f ^ `WALK_SOFT` 0.5), each `O.Expand(O.Shortcut(spots, radius, true))`, walked leg by leg (`WalkLoop`, `Walk.Cost`); for detour ones up to `WALK_REPAIRS` (2) rounds: a leg over `WALK_WRONG` (1.3) x expected + 60 yards pins both stops' spots (`node.pin`: `O.Shortcut` places pinned spots with radius 0) and it's solved again, kept if shorter. Shortest on foot wins. `Path.budget` raised to `WALK_BUDGET_MS` (6) during it. Route fields: `walked` (pairs measured), `walkSkipped` (why not), `walkFactor` (foot / drawn; `RouteLength` multiplies by it, so `length` and lap time are on foot), `walkGround` (a detour loop won), `walkOther` (the straight loop's yards on foot when it lost). `GP:WalkNote` adds the chat line. Measured with `tests/walk_bench.lua` (random walkable nodes, real maps, polyline yards of `Path.FindSync` per leg): one model alone was anywhere from -22% to +20% against straight, so the measured walk always decides.
- Test "routes worked out on foot over the ground": a fake walking search (wall down Elwynn with a gate, answers a frame later).
- 0.3.0: `WALK_NEAR` 16, `WALK_BUDGET_MS` 8, `WALK_TIMEOUT` 300, `WALK_REPAIRS` 3. `GroundLoop` now: candidates k = 0 (straight) and `WALK_SOFTEN` { 1, 0.75, 0.5, 0.25 } (factors ^ k), legs through `LegCache` (each pair measured once, either direction counts for both, `Prefetch` measures a batch `WALK_PARALLEL` x 2 at a time, `Get` waits for one; `route.walkLegs` counts them for the Routes row). Then the best loop and the best of the other kind (straight vs detour) go through `O.Polish(stops, cost, WALK_POLISH 6, WALK_POLISH_NEAR 8, prefetch)` (Optimize.lua: 2-opt and single-stop moves toward each stop's 8 nearest, judged by `cost`; legs blocked by a taboo area cost `WALK_NO_WAY` x straight), shortest on foot kept. `route.walkOther` = the unpolished straight loop on foot, always; `WalkNote` says how much shorter. `tests/walk_bench2.lua` compares set-ups on the real maps (`ALL=1` for the older ones).
- 0.4.0 (Baustein 3): `route.drawn` = the loop along the ground, flat map positions, stops included in order with each leg's inside between (`TraceLines` in Core.lua, at the end of `Build` when `route.walked`: `Walk.Line` per leg, `WALK_PARALLEL` x 2 at a time, `route.walkTrace/walkTraceOf` for the Routes row; points within `TRACE_KEEP` 1.5 yards of the line between their neighbours dropped; a leg that can't be traced is straight; nil if none could). `GP:DrawPoints(route)` gives `drawn` or `points`; the world map pin and the minimap draw (lines, arrows, line to the route) use it. `route.points` stays the stops: navigation, lengths, `AddNode`/`RemoveNode` work on them; those two set `drawn` = nil. `LoadSettings` drops a broken `drawn` and clears the working fields. Fixed `Walk.MapPos`: `C_Map.GetMapPosFromWorldPos` returns (uiMapID, position).
- 0.4.1: `GP:ReverseRoute(route)` reverses `points` and `drawn` (`GP.ReversePairs`), restarts a ride on it (`StopNav(true)`, `StartNav`). Routes row: name box 136, a 24 x 20 button with `UI-RefreshButton` after Start (`refs.turnButtons`). `/gl reverse`.
- 0.5.0: Riding tab (`BuildRiding`, 5th sidebar tab): `db.navReach` (15-150, 30; `CatchUp` moves on when within it of the stop you head for, later stops within max(navReach, NAV_CATCH)), `db.navAhead` (2-25, 10; `GP.NAV_AHEAD` overrides it when set, for tests), `db.navLaps`, `db.navLabel` ("number"|"nodes"|"both", checked in LoadSettings). `GP:StopLabels(route)`: each node of the route's kinds (not skipped, not in a taboo area) counts for its nearest stop within sight + 40 yards; "Name ×k" by count, `NAV_LABEL_NAMES` (3) names then "+N". Worked out once at `StartNav` (`nav.labels`, by route stop index). `GP:StopTitle(k, n, what)`; k counts from the joining stop. In "number" style the nodes go in the stop's tooltip. Tick every 0.25 s.

## CurseForge relations

`.pkgmeta` lists them (`required-dependencies`: shortest-path-forever; `optional-dependencies`: gathermate2,
gatherlite, auctionator), and the packager sets them on every file it uploads – nothing to do by hand.

## Keeping the walking search in step with Shortest Path Forever

`Routing/` is a copy of Shortest Path Forever's `Routing/PathGrid.lua`, `Path.lua` and `PathJobs.lua`
(the commit is in each file's first line). Gatherline reads Shortest Path Forever's walking maps
(`ShortestPathForeverPathData`), so when Shortest Path Forever changes the maps' format the copy must
follow: copy the three files from its latest `main`, keep the header, and in `PathGrid.lua` put back
Gatherline's `Data()` (own decode caches, and `MAX_FORMAT`: a map newer than that counts as missing, so
routes fall back to straight lines instead of erroring). Raise `MAX_FORMAT` to the newest format the
copied decoder reads. Then run `tests/walk_spec.lua` and `tests/shared_data_spec.lua` against the new
Shortest Path Forever.

Icons: `media/icons/*.tga` are made by `python3 tools/make_icons.py` (needs Pillow).

## Ready-made no-go areas

`Hazards_Data.lua` is made by `tools/make_hazards.py` from the CMaNGOS Classic database
(`Full_DB/ClassicDB_*.sql.gz` from https://github.com/cmangos/classic-db) and Shortest Path Forever's data
(dumped with `lua5.1 tools/dump_spf.lua <spf checkout> > spf.py`, then `sed -i 's/nil/None/g' spf.py`):
`python3 tools/make_hazards.py <ClassicDB.sql.gz> spf.py > Hazards_Data.lua`. Elite camps: creatures of rank
1-3 on maps 0/1 without NPC flags, not attackable/selectable ones left out, none in capitals or within 300 yards
of a flight master. Every spawn gets 25 yards round it; spawns up to 70 yards apart are joined, and spawns of
the same kind (first word of the name: Gordok, Razorfen ...) up to 160 yards apart; the outline follows the
camp (shapely: union of circles, then shrunk back) with at most 40 corners. Needs `pip install shapely`. Towns: flight masters of one faction with none of the other within 400 yards, outlined by the hull of
their town ground (or a 150-yard circle). All in world yards; `NoGo.lua` turns them into a zone's map
positions with `C_Map.GetMapPosFromWorldPos` (kept per zone) and adds the ones on to the solver's walls
(`WallsFor` in Core.lua) and the world map (orange).

## What nodes yield

`Loot_Data.lua` (`ns.NODE_LOOT[English name] = { itemID, expected count per gathering, ... }`) is made by
`python3 tools/make_loot.py <ClassicDB.sql.gz> Skills_Data.lua > Loot_Data.lua` from the CMaNGOS Classic
database's gameobject and loot tables (groups and reference loot worked out, times the node's uses).
`Skills_Data.lua`'s `ns.NODE_EN` maps every language's node name to the English one. `GP:NodeValue(name)`
prices it with `Auctionator.API.v1.GetAuctionPriceByItemID`.

## Nodes neither addon records (1.15.0)

`Extra_Data.lua` (`ns.EXTRA_NODES[kind][English name][uiMapID] = { x1, y1, x2, y2, ... }`) is made by
`python3 tools/make_extra.py <ClassicDB.sql.gz> spf.py > Extra_Data.lua`: every spawn of the chests named in
`WANTED` (now only Blood of Heroes), put into the zone it lies deepest in (SPF's `Data/Zones.lua`). In
`Sources.lua` it's a third source (`Sources.builtin`, `builtin = true`): always there, but it doesn't count for
`GP:HasNodeSource()` and isn't named in `GP:SourceNames()`. Names go through `L[]` (German in `Locale_deDE.lua`).

## Changing routes by hand (1.11.0, RouteEdit.lua)

- `GP.routeEdit` (E) is the draft while the editor is open: `pts` (flat map positions), and per point
  `kind` ("stop", "via" = a waypoint put in by hand, "bend" = a point without nodes from before, e.g.
  round a no-go area) and `members` (the node positions the stop stands for, from `StopLabels`); per leg
  (point i to i+1) `legs[i]` (its line, both ends in, or false = straight), `exact` (drawn by hand) and
  `changed` (walked again on Save). `added`/`removed` (flat node positions), `fixed`, `order` (clicked),
  `stroke`/`strokes` (the line being drawn), `undo` (snapshots, 50 at most).
- Saved in `route.manual`: `added`, `removed`, `vias` = `{ a = {x, y}, b = {x, y}, pts }` (waypoints between
  stops a and b), `fixed`, `exact[leg]`. `LoadSettings` drops what isn't right. Shared routes carry
  field 12 = "1" for `fixed`.
- `Build`: `GP.ApplyStops` (nodes within `EDIT_NEAR` of a removed one out, added ones in) before the
  solve, `GP.ApplyVias` (between stops within max(4, pass distance) yards of where they were, either way
  round) after it. `fixed` → `Retrace`: points kept, `TraceLines(route, stops, w, h, known)` walks only
  the legs not in `known` (the exact ones; all legs with lines if it doesn't go on foot or the walking
  maps can't be read). `TraceLines` now only walks when `route.walked`.
- `AddNode`/`RemoveNode` (live node updates) leave `fixed` routes and the one being edited alone.
- On the map: `EditClick` (canvas click handler, priority 100: Ways = waypoint into the leg within
  `EDIT_PICK` px, Stops = cheapest insertion), handles (`GP.editHandles`, Buttons on the pin, drag via
  `GetNormalizedCursorPosition`), `GP.editPad` (a surface over the pin in Draw; Alt lets the map move;
  points every `DRAW_STEP` px). `EditFinishDraw`: nodes within max(`DRAW_REACH`, pass distance) of the
  line in the order along it (a few yards apart = one stop), Douglas-Peucker bends (`DRAW_KEEP`) away
  from stops as waypoints, each leg the drawn line between.

## What's new window (1.11.0, News.lua)

- `GP.NEWS` (newest first): `{ version, title, text }` in English, with German in Locale_deDE.lua (the
  test checks every entry is translated). Add an entry only for releases worth a window; patch releases
  get none. Shown once per account: `db.newsSeen` = newest version shown; a new install (nothing in
  GatherlineDB at `LoadSettings`, `GP.freshInstall`) is marked seen without a window. `NEWS_DELAY`
  seconds after PLAYER_LOGIN, waits out combat. `/gl news` shows it again.

## Routes for Foreverline (1.12.0, Foreverline.lua)

- Addons can't go online: routes marked `route.foreverline = true` (switch in the share window) are
  written to `GatherlineDB.foreverline` for the Foreverline app (uploader) to read. Rewritten on every
  `GP:Changed()` and on PLAYER_LOGOUT; nil when nothing is marked (unmarking takes a route down).
- Format 1: `{ format = 1, version, locale, routes = { [uid] = { uid, code, name, map, zone, kinds,
  nodes, length, walked, own, updated } } }`. `uid` = 12 hex digits made once per route (`route.uid`),
  stays through renames and rebuilds. `code` = `GP:ExportRoute` (GL1), what Import takes. `kinds` in
  English (`ns.NODE_EN`), `zone` in `locale`. `updated` = `time()` the code last changed. A route being
  worked out keeps its last entry. No character or account names (who shared it comes from the
  Foreverline login). Change the format → bump `FOREVERLINE_FORMAT` and tell the Foreverline side.
- `GP.FOREVERLINE_LIVE = true` since 1.12.1: the app is out, routes show at app.foreverline.de/routes (for members of the group's Discord).

## 1.13.0: world marker, GatherMate2 icons and filter, water, one stop at a time

- `WorldMarker.lua`: when Shortest Path's user waypoint (C_Map.GetUserWaypoint, super-tracked) is within
  `MARKER_NEAR` yards of the stop ahead, a small icon frame sits left of `SuperTrackedFrame.Icon`
  (Shortest Path paints its pin there). Not while `C_Navigation.WasClampedToScreen()`. `db.worldMarker`,
  `/gl marker`. Only one marker exists: the game gives a screen position for the tracked waypoint only.
- `GP:NodeIcon(kind, name)`: GatherMate2's `nodeTextures[kind][nodeIDs[kind][name]]`, else the search
  spell's icon. `StopLabels` returns a 4th value, the main node name per stop (`nav.mainAt`, `st.name`).
- `GP:HiddenInGatherMate`: `GatherMate2.db.profile.filter[kind][id] == false`; `ZoneNodes` entries get
  `gmHidden`, Select all on New route leaves them out.
- `AddNode` keeps `route.drawn` (legs via `SplitLegs`), only the new legs straight; `route.newLegs`,
  `GP:WalkNewLegs()` walks them in a job when none runs. `GP:NoteNewNode` says so in chat (once a minute
  per route).
- `navAhead` default 1 (migrated once, `db.navAheadOne`): Shortest Path's marker reads only our title.
- Water: `Walk.InWater(mapID, x, y)` reads the walking map's base cell (value 2 = water), cached per spot.
  `db.skipWater` (default on): `CollectNodes`/`AddNode` leave them out (`GP.lastWet`, `route.wet`, note in
  `TabooNote`); off: `nav.labels[i]` get "(in water)".
