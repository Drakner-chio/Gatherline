# Gatherline

## v1.16.2

- **Riding on in combat:** when you reach a stop during a fight, the HUD's compass and lap card move on to
  the next stop right away. Shortest Path Forever takes no new stops in combat, so its arrow follows once
  the fight is over.

## v1.16.1

- **Walking search from Shortest Path Forever 1.61:** route lines on foot are straighter (less zigzag over
  open ground), swims are timed by your own speed, and searches use less memory. Older Shortest Path
  Forever versions still work.

## v1.16.0

- **Skill up?** asks what to skill when you have Herbalism and Mining: Herbalism alone, Mining alone, or
  both in one zone. It remembers your last choice. In chat: `/gl skill herbs` or `/gl skill ore`.

## v1.15.1

- The addon now shows up in its own category in the AddOn list, together with the author's other addons.

## v1.15.0

- **Blood of Heroes:** routes in the Western and Eastern Plaguelands can now include Blood of Heroes
  (under *Treasure*). GatherMate2 and GatherLite don't record it, so Gatherline brings all its spawn
  points itself.

## v1.14.0

- **Ready for Shortest Path Forever 1.60:** its next version brings new walking maps; Gatherline reads
  those as well as the current ones, so routes keep following the ground when you update.
- **More price addons:** *Best gold*, gold an hour and loot values now also use TradeSkillMaster's or
  Auctioneer's prices when Auctionator isn't there.
- **A button for your bar:** with Titan Panel, Bazooka, ChocolateBar or another bar addon, Gatherline
  shows the stop and lap time while you ride. Left-click opens Gatherline, right-click starts or stops
  the best route in your zone; the tooltip shows the route's laps, nodes and gold an hour.
- **Icon on the marker** can now be switched under *Guidance → On the map while you ride* (it was only
  `/gl marker`).
- **FarmHud:** while FarmHud's big minimap is up, the ground lens steps aside (*Gathering HUD → No lens
  with FarmHud*).

## v1.13.0

- **The stop in the world:** while you ride a route, the stop you head for gets its node's icon beside
  the game's marker in the world (grey if it's likely been picked). `/gl marker` turns it off and on.
- **Nodes in water:** a new switch on New route, *Leave out nodes in water* (on to start with), keeps
  nodes you'd have to swim to out of the route, so it stays on land (in Azshara's bay, say). The
  route's note says how many were left out. With it off they go in, and their stops say *(in water)*
  on the HUD and the arrow.
- **One count on the arrow:** Shortest Path Forever now gets one stop at a time, so its marker and
  tracker read only Gatherline's own count ("13/55: Truesilver Deposit") instead of adding
  "Stop 1 of 10" in front. *Guidance → Stops shown ahead* still lets you hand it more (for its numbered
  pins on the map).
- **Icons:** the Gathering HUD's card and compass show each stop's node with the same icon as on
  GatherMate2's maps.
- **GatherMate2's filter:** on New route, *Select all* leaves out nodes you switched off in
  GatherMate2's filter, and the list marks them *off in GatherMate2*. A click still picks one.
- **New nodes keep the lines:** when GatherMate2 or GatherLite finds a node that joins a route, the
  route's other legs keep their lines along the ground; only the new legs are walked again, a moment
  later. Chat says which node joined which route.

## v1.12.4

- **Gamepad mode:** making a route no longer brings up the "action only available to the Blizzard UI"
  message. While gamepad mode is on, Gatherline's dropdowns (like the zone on New route) open a list
  of their own: click to pick, scroll with the wheel or the bar, click outside or press Escape to
  close. With mouse and keyboard they stay as they were.
- **FarmHud:** the route line on the minimap now moves along with the minimap when FarmHud puts it in
  the middle of the screen, instead of staying behind in the corner.

## v1.12.3

- **Gamepad mode:** making or editing a route no longer takes the focus away from the name box when
  it doesn't have it. In gamepad mode that could trip an "action only available to the Blizzard UI"
  message after making a route, until the next /reload.

## v1.12.2

- **Routes follow Shortest Path Forever 1.59.2:** the walking search no longer picks a longer walk
  when a shortcut reaches the same spot for less, so some legs come out shorter. Rebuild a route to
  get the new lines.

## v1.12.1

- Internal changes for our group's companion tools. Nothing changes for you in the game.

## v1.12.0

- Internal changes for our group's companion tools. Nothing changes for you in the game.

## v1.11.2

- **Routes follow Shortest Path Forever 1.53:** Gatherline's walking search is brought up to date
  with it (faster searches, the right floor over Stormwind's streets and in the Trade District).
  Rebuild a route to get the new lines.

## v1.11.1

- **Routes follow Shortest Path Forever 1.51.5:** the walking search reads the dry-walk links in its
  newer walking maps.

## v1.11.0

- **Change routes by hand on the world map.** The new map icon on a route's row (*Change on the
  map*) opens the world map with a bar over it and four ways to change the route:
  - *Ways:* click the line to put a waypoint in it and drag it where the way should go, round a
    slope, a river or a camp. Right-click a waypoint to take it out. The guidance goes through your
    waypoints too.
  - *Stops:* drag a stop to move it, right-click it to take it out, click the map to add one (it goes
    in where it makes the loop longest by the least).
  - *Order:* click the stops in the order you want to ride them; the ones you don't click follow as
    they were.
  - *Draw:* hold the left mouse button and draw the whole loop yourself (Alt moves the map,
    right-click takes the last stroke back). The route's nodes near your line become its stops, in the
    order you pass them, and the line stays as you drew it.
  *Undo* takes the last change back, *Cancel* leaves the route as it was. Legs you changed are walked
  again along the ground when you save.
- **Draw it yourself** on *New route*: pick the zone and nodes, then draw the loop on the map instead
  of letting Gatherline work it out.
- **Rebuild keeps what you changed:** stops you took out stay out, stops you added stay in, waypoints
  go back between their stops. A route whose order you set or drew keeps its stops and order; Rebuild
  only walks its legs again (drawn legs stay as drawn), and new nodes from GatherMate2 or GatherLite
  aren't put into it. The route's row says *changed by hand* or *own order*.
- Sharing a route keeps an own order.
- Walking search from Shortest Path Forever 1.51.5: its newer walking maps mark walks the map maker
  priced round a corner, which the older copy read as long drops (one way, and dear). Paths round
  rocks and ledges come out right again.
- **What's new:** after an update that brings something worth knowing, Gatherline shows a short
  window about it once, in your game's language (a few seconds after logging in, never in combat). A
  new install doesn't get it. `/gl news` shows it again.

## v1.10.6

- **Lens writing to your liking:** *Gathering HUD → Lens writing* sets what the stop ahead shows on
  the ground lens (name and distance, name only, distance only, nothing), where it sits by its dot
  (right, left, above, below), and where the reach line ("100 yards round you") goes: above the
  lens, in it at the top, below it, or off. It now starts above the lens, clear of quest and NPC
  text in the middle of the screen. Its size is the lens's *Text size* under *Look*.
- A route worked out on foot whose lines are still straight (built while the walking maps couldn't
  be read, or with nodes added or taken out since) now says so in orange on its row: *straight
  lines: rebuild*. Rebuilding draws its lines along the ground again.

## v1.10.5

- **Fixed: routes in straight lines with Shortest Path Forever 1.45.** It now ships its walking
  maps in a new format (4), which Gatherline's copy of the walking search could not read (one chat
  line, then straight lines only). The walking search is brought up to Shortest Path Forever 1.45.4,
  and it reads the ceilings in the new maps too (caves, overhangs, the floors under a bridge).
  Rebuild a route to get the new lines.

## v1.10.4

- **Fixed: routes in straight lines with Shortest Path Forever 1.43.** Its walking maps changed
  inside, and Gatherline's copy of the walking search could no longer read them (one chat line,
  then straight lines only). The walking search is now brought up to Shortest Path Forever 1.43.5.
  It also no longer sends you up slopes too steep to climb, and a walk from a pier starts on its
  planks, not in the water. Rebuild a route to get the new lines.

## v1.10.3

- **Fixed: Gatherline using most of the CPU and lots of memory** (low frame rate) since the
  ready-made no-go areas. Every check "is this node in a no-go area" built the solver's whole
  network of ways round every area of the zone; with dozens of camps that took ages. Now that check
  is a plain look at the outlines, and only areas near a route's nodes become walls for working it
  out, each simplified to at most 10 corners.
- The HUD does less work: its view of the ride is kept for a quarter of a second, the lens and the
  lap card are redrawn a few times a second, bag slots counted once a second.

## v1.10.2

- Nothing new in the addon. Releases now set the CurseForge relations themselves (Shortest Path
  Forever required; GatherMate2, GatherLite and Auctionator optional).

## v1.10.1

- **Elite camps joined up:** instead of a ring round every elite, a camp is now one area whose
  outline follows it – elites close together, or of the same kind (all the Gordok round Dire Maul,
  the Razorfen round Razorfen Kraul), make one area. About 320 areas instead of 900, much easier
  to read on the map and to switch. (Areas you switched by hand are back to automatic.)

## v1.10.0

- **Best gold?** on *New route*: what every zone's herbs and ores you can gather are worth, at
  Auctionator's prices – what a node yields on average comes from the Classic database – the best
  zones in chat, and the best one picked with its most valuable nodes on. (Needs Auctionator with
  prices scanned.) *Where to skill up* is now *Skill up?* next to it.
- **Bags filling up:** while you ride, a warning in chat (with a sound) and on the lap card once
  your bags are down to 4 free slots (*Gathering HUD → Warn at free bag slots*, 0 = never).
- **Tracking button:** a HUD button shows the search the stop ahead needs (Find Herbs, Find
  Minerals) and lights up when it isn't on; a click switches. It has a key in *Key Bindings →
  Gatherline*. Like the other parts it can be moved, sized and switched off.

## v1.9.0

- **Gather with your group:** Gatherline users in a group tell each other what they gather, so
  the smart laps also skip a stop your friend just picked clean. Routes can be sent straight to
  your group or a player from *Share*; they're asked whether to add it. *Guidance → Smart laps →
  Gather with my group* (on to start with).
- **Regrowth learnt:** Gatherline notes how soon a node you or your group gathered was there to
  gather again, per zone, and the smart laps skip a stop no longer than that – never longer
  than the minutes you set. `/gl regrowth` shows what it has learnt.
- **Found empty:** a stop you reach with nodes no one in your group gathered lately, where you
  gather nothing, counts as found empty – someone else was there first. The route's statistics
  show it (*35 % found empty*) once five stops were reached, so you see which routes are crowded.

## v1.8.0

- **Ready-made no-go areas** on the *No-go areas* page, under your own:
  - **Hostile towns:** the other faction's towns with a flight master (Southshore, Astranaar …),
    as far as the game counts them to the town – on for you automatically.
  - **Elite camps:** about 900 places in the open world where elites, rare elites and bosses
    stand (Hogger, the Defias at Moonbrook, Tyr's Hand …), with their levels. They keep routes
    out until you're well above them (*Elite camps open from this many levels below you*,
    5 to start with); as you level, camps open by themselves.
  - Switch each one on or off by hand, a whole zone at once, or each kind; *Automatic* puts a
    zone's switches back. They show orange on the world map.
  - Routes worked out from then on keep out of the ones that are on; *Rebuild routes here*
    works a zone's routes out again.
- No other addon is needed for this: the data is built into Gatherline (elite camps from the
  CMaNGOS Classic database, hostile towns from Shortest Path Forever, both GPL-3.0).

## v1.7.4

- If Gatherline ever can't read Shortest Path Forever's walking maps (Shortest Path Forever
  updated ahead of it), it now says so once in chat and uses straight lines until `/reload`,
  instead of a stream of Lua errors.

## v1.7.3

- Switching *Move the parts* off now ends the HUD preview it started too.

## v1.7.2

- **Fixed: "PathGrid.lua:60: attempt to perform arithmetic on field '?'"** after updating
  Shortest Path Forever to 1.37. It now stores its walking maps in a new format (3); Gatherline's
  copy of the walking search is updated to read it. Should Shortest Path Forever change the format
  again, Gatherline draws straight lines until it catches up instead of throwing errors.
- **Each route shows which way it is ridden:** the round arrow on its card is clockwise or
  anticlockwise, and a click turns the route round. The global *Reverse direction* switch is gone –
  if you had it on, your routes were turned round once so you ride them as before.
- **New icons** on the route and tour cards (share, direction, edit, rebuild, delete), in
  Gatherline's own look.

## v1.7.1

- **Each HUD part its own look:** compass band, ground lens and lap card each keep their
  own size, text size and opacity (*Gathering HUD → Look*, pick the part first).
- While *Move the parts* is on, the mouse wheel over a part makes it bigger or smaller.
- *Back to their places* also puts sizes, text sizes and opacity back.

## v1.7.0

- **Line width in halves:** world map and minimap line widths now go in steps of 0.5,
  from 0.5 up – for really fine lines.
- **Line style:** routes can be drawn as a solid line, dashes or dots, set apart for the
  world map and the minimap (*Map & lines → Style*). Dots and dashes run on evenly round
  the corners; the width sets how thick the dashes and how big the dots are.

## v1.6.1

- The compass band no longer lies on top of Shortest Path Forever's own compass: while
  that one shows, the band sits under it (unless you've moved it yourself).
- Stops that line up far off no longer pile up on the band as a heap of rings.

## v1.6.0

- **Gathering HUD** while you ride a route or a tour, in three parts you switch on and off
  one by one (*Gathering HUD* page, `/gl hud`):
  - **Compass band** at the top: the way you face, the stop you head for as a diamond, the
    next ones numbered and empty ones hollow; under it the stop's name, how far, which
    way, and the lap so far.
  - **Ground lens**: a tilted disc round you that turns with you, with the route's line
    along the ground and the stops on it (off to start with).
  - **Lap card** at the bottom: the stop you head for (yards and seconds), a dot for every
    stop of the lap (done, skipped, empty), the lap time against your best, nodes and gold
    an hour.
- Size, opacity and the lens's reach can be set; *Move the parts* lets you drag each part
  where you like, *Preview* shows the HUD with made-up stops to try it without riding.
  It can step aside in combat.

## v1.5.0

- **Tours over several zones:** the new *Tours* page puts routes together – for example the
  Barrens, then Stonetalon, then Ashenvale. *Start* rides the laps of one route, then
  Shortest Path Forever leads you on to the next one, flights, boats and portals included.
  Set the laps on each route and whether the tour starts over at the end. It begins with
  its route in your zone if it has one.
- The route you ride shows where in the tour you are (*tour 2/3*). Stop, or starting a
  single route, ends the tour. `/gl tour [name]` starts one from chat.

## v1.4.0

- **Routes by skill:** on *New route* every herb and ore shows the skill it needs, in the
  game's colours for your Herbalism or Mining – red you can't gather yet, orange and yellow
  raise your skill, green a little, grey no more.
- **Only what I can gather:** a switch under the node list hides what your skill isn't high
  enough for.
- **Where to skill up:** a button next to *My zone* (and `/gl skill`) looks through every
  zone for the nodes that still raise your skill, lists the best zones in chat and picks the
  best one with those nodes on – one click to *Make route*.
- Skill data for herbs and ores comes from GatherLite (MIT), in every language it has.

## v1.3.0

- **Share routes:** the new *Share* button on a route's card gives you one line of text
  with the route in it. Send it to a friend; they click *Import* (next to *New route*) and
  paste it, and get exactly your loop – the same stops, the lines along the ground, its
  colour and pass distance. A route whose name is taken in that zone gets a number.
  `/gl share` and `/gl import` do the same.
- **Your best route:** once two routes in a zone are ridden for at least 10 minutes each,
  the one that brings the most an hour (gold with Auctionator, else nodes) is marked
  *best here* on its card. `/gl stats all` lists all your routes, best first.

## v1.2.0

- **Smart laps:** Gatherline notes where you gather (Herb Gathering, Mining). A stop whose
  nodes you all gathered within the last few minutes is left out of the next laps, so you
  don't ride past nodes that can't be back yet. *Guidance → Smart laps* sets how long
  (default 5 minutes, 0 = never); `/gl empty N` does too. The lap line in chat says how many
  stops were skipped. If every stop is empty, the ride goes on as usual.
- **Statistics per route:** each lap you ride counts – best and average lap, nodes gathered
  an hour and, with **Auctionator**, what the loot is worth an hour. They show on the route's
  card and with `/gl stats`; `/gl stats reset` starts over.
- A lap is now timed from its first stop to the next lap's first stop, so the way to the
  route no longer counts towards the first lap.

## v1.1.0

- **GatherLite support:** Gatherline now makes routes from GatherLite's nodes too –
  including the WoW Forever node database GatherLite comes with. GatherMate2 is no longer
  required: either one is enough. With both, a node both know counts once.
- New nodes GatherLite records join your routes like GatherMate2's do.
- GatherLite's ignored nodes stay out of routes.
- The About page shows which node sources were found.

## v1.0.1

- Fixed Lua errors in `Routing/PathGrid.lua` ("bad argument #1 to 'byte'") while a route was
  worked out: Gatherline's walking search and Shortest Path Forever's own one shared the
  decoded walking maps, and each dropped pieces the other was still reading. That could
  break Shortest Path Forever's own directions too. Gatherline now keeps its own.

## v1.0.0 – first release

**Gatherline** turns your GatherMate2 herb and ore nodes into the shortest gathering loop,
measured over the real ground with Shortest Path Forever's walking maps, drawn on the world
map and the minimap, and ridden with Shortest Path Forever's arrow and tracker.
Made for World of Warcraft: Forever.

- Routes over the ground: five candidate loops walked leg by leg and polished, the shortest
  on foot wins – never longer than a straight-line route
- Lines along the ground, "passes within" for Find Herbs / Find Minerals
- Start: guidance from anywhere to the route and round it, laps, lap times, stop names
- Turn a route round, no-go areas, skip list, new nodes join by themselves
- English and German

Before 1.0.0 Gatherline was a private fork of GatherPath Forever called GatherPath Plus.
Its routes, no-go areas and skip list come over by themselves the first time Gatherline
starts (with GatherPath Plus or GatherPath Forever still switched on), or with
*Bring routes over* on the About page.
