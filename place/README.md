# The finalUNC lobby

**[Join it on Roblox](https://www.roblox.com/games/91616850510630)**

This is the Roblox place where people run the test. Players stand in a warm wooden cabin in a snowy forest at dusk, with a fire, a Christmas tree, a television with silly news, a cocoa bar and a loft. They can play chess, pick up a guitar, open the door, and walk over the frozen lake to a second cabin. It is made for up to 20 players; the limit itself is a setting of the place (12 now).

Every 4 to 7 minutes something happens outside of the window or in the cabin, and the television reports it live.

The place also holds the testbed: objects with known values that the test checks. It has its own page, [TESTBED.md](TESTBED.md).

## Build it

This folder has the scenery, the client scripts and the testbed. The server scripts and the place file are not public.

With the place open in Roblox Studio and the Studio MCP server on, stop any playtest, then run:

```
python place/build.py
```

This pushes the scripts, builds every area, checks the scene and saves the place. It takes about two minutes. Most of that time is the search for scenery that nobody can see, and the first load of the models for the news.

| Command | What it does |
| --- | --- |
| `python place/build.py Cabin` | Builds one area |
| `python place/build.py Cabin.Roof Furniture` | Builds one part of an area and one whole area |
| `python place/build.py list` | Shows all areas and parts |
| `python place/build.py check` | Checks the scene and builds nothing |
| `python place/studio.py push` | Copies the scripts in `src` to Studio |
| `python place/studio.py save` | Saves the place |

A builder clears only its own folder, and the same code always gives the same result. When you build single areas, push and save yourself.

## How it is made

| Folder | What it holds |
| --- | --- |
| `build/<Area>.luau` | The tools of one area: colors, materials, shapes. Small areas are built here completely |
| `build/<Area>/<Part>.luau` | One part of the area. It gets the tools and returns a short report |
| `build/Solids.luau` | Round, turned and fused solids for all areas |
| `build/Check.luau` | The check after each build |
| `src/client` | Animation, sound and screens. `Main.client.luau` starts each module, `Core/Loop.luau` is the only frame loop |
| `src/client/Core` | Loop, camera check (`View`), quality levels (`Levels`), automatic quality (`Governor`, `Quality`) |
| `src/client/Events` | One file for each live event. `Events.luau` is the small runner, `Kit` has the tools |
| `src/client/Television` | `Director` picks the camera, `Sets` has the studio of each show, `Live` has the pictures of the events, `Graphics` has the bars and openings |
| `src/loading` | The loading screen. It loads what the first view needs, then the rest in the background |
| `src/shared` | `Schedule` says what runs on the television at a time. `Program` mixes the shows. `News` has the texts. `Chess` has the rules of chess, `Area` the line that players cannot cross |
| `src/testbed` | Test fixtures |

Coordinates are in studs with Y up. The cabin floor is at Y 4, the loft floor at Y 16, and the inside goes from X -40 to 40 and Z -26 to 26. The front window faces -Z.

## Add something

1. Pick the area and open the part, for example `build/Furniture/Bar.luau`.
2. Use the tools of that area: `Kit.Rounded`, `Kit.Turned`, `Kit.Mesh`, `Kit.Seat`. Reuse a mesh that is already there when you can.
3. Build that part, look at it in Studio, then measure it in a playtest.
4. A new part also needs its name in `AREAS` in `build.py`.

For an animation, add a module to `src/client` that returns `{Start = function(Context)}` and use `Context.Every(Name, Rate, Function, IsSeen)`. `Rate` is in calls per second, and 0 means each frame. `IsSeen` stops the work when nobody can see it, for example with `View.Near`. The name shows in the MicroProfiler. Do not add a second frame loop.

The server sets only the start time (`StartedAt`), the seed of the program and the next live event. Each client gets the program from `Schedule`, so all players see the same thing. Only players on the couch in front of the television hear it, see `HearLow` and `HearHigh` in `src/client/Television.luau`.

All code in `src/client`, `src/shared` and `src/loading` is `--!strict` and has no errors in luau-lsp. The fixtures in `src/testbed` stay as they are, because the test knows their lines, constants and globals.

Some names are used by the scripts, so keep them: `Screen` of the television, `Mug`, `CocoaMug`, `Kettle`, `Cat`, `Pendulum`, `Bulb`, `Flame`, and `Hook` of the lanterns. `Kit.Finish` fuses the solids of a whole area, so give a solid the tag `Kit.Single` when a script needs it by name.

## Things that players can do

The server decides all of this, with a limit for each player. A client only shows it.

| What | Server | Client | Built in |
| --- | --- | --- | --- |
| Chess for two | The rules, whose turn it is, 2 minutes for a move, 15 seconds to come back to the chair | `Chess.luau`: pieces, legal moves, view from above | `Kit.ChessTable` makes a table. Each one with the tag `ChessTable` is playable |
| Guitars | Who holds it. It goes back after 5 minutes, or after 90 seconds without music | `Guitars.luau`: click to play, moving hands | The tag `Guitar` |
| Doors | Open or closed. A door closes after 12 seconds when nobody stands in it | `Doors.luau`: the swing | The tags `Door` and `DoorLeaf` |
| Seats | Who sits | `Seats.luau`: hides the prompts that nobody can use | `Kit.Seat`. The front edge of a cushion belongs 0.6 studs in front of the middle of the seat, then the legs hang down |

`Area.Border` is the line around the yard, the lake and the second cabin. `Bounds` builds the invisible wall from it, and the server brings back everybody who is outside of it.

`Rooms.luau` hides the furniture of the second cabin while the camera is far away from it. Roblox itself already leaves out what is beside or behind the camera: from one spot, the room takes 337 draw calls, and the wall behind takes 23. We also tried to hide trees that the windows do not show. It saved 3% and could miss a tree, so it is gone.

## The television program

`News.Shows` lists the ten shows. Each one has a host, an opening and a file with its texts, for example `News/Facts.luau`. `Program` puts all stories in one round of about 58 minutes: it mixes them with the seed of the server, spreads each show over the whole round, never shows the same one two times in a row, and keeps the six parts of the mystery in order. After a round comes a new mix. With the live events, a player sees more than one hour without a repeat. Only the first advert comes twice.

- A new story needs only an entry in the file of its show. `Picture` is the name of a model in `build/Screens/Props.luau`.
- A new show needs an entry in `News.Shows`, a studio in `Television/Sets`, a host in `News/Cast.luau` with a face in `Television/Faces.luau`, and a jingle in `Television/Voice.luau`.
- The voice service refuses some harmless sentences, with `FilteredText` in the output. Then the subtitles still show. Test new texts with `AudioTextToSpeech:LoadAsync`, and change the words when it fails. All texts here passed.
- One player gets only 7 voice lines in a minute, so give a line at least 100 letters.
- True facts are only in `Facts.luau` and `Tech.luau`. [FACTS.md](FACTS.md) lists each one with its source.

## Live events

The server chooses an event every 4 to 7 minutes. It starts between two stories, all twelve run before one comes again, and about a minute later the news has a story about it. The server publishes only three attributes of Workspace:

| Attribute | What it holds |
| --- | --- |
| `ProgramSeed` | The seed of the program |
| `Program` | `Live` or `After`, the name of the event, its seed, its start in seconds after `StartedAt`, and the seconds that all events before it took from the program |
| `EventLog` | The last four events with their end, for the news ticker |

The announcement on the television takes about 15 seconds. The clients use this time to build the event in small steps and to load its models, then they draw it as a function of the time and the seed. So a player who joins late sees the right moment. After the event, `Events.luau` calls `Stop`, which undoes each change, and removes the folder of the event.

| Event | Seconds | What happens |
| --- | --- | --- |
| `Meteors` | 46 | Shooting stars over the lake, and one very large one |
| `Aurora` | 58 | The northern lights fill the valley, and snow and floor get a green glow |
| `Sleigh` | 48 | A sleigh flies past the moon, comes over the lake and drops a present with a parachute |
| `Storm` | 46 | A snow storm: the chandeliers swing, the lamps get dark for a moment, snow piles up at the glass |
| `Fireworks` | 48 | Fireworks over the lake with soft light in the room |
| `Parade` | 58 | Seven snowmen with lanterns walk through the yard. The smallest one stops and waves |
| `Balloon` | 58 | The weather penguin flies over the lake in a glowing balloon |
| `Deer` | 46 | A deer walks along the porch and looks through the window |
| `Whale` | 58 | A whale of light swims over the forest |
| `Train` | 42 | The toy train gets six wagons with passengers and drives five extra laps |
| `Dance` | 54 | Lamps, stockings, clock and snowmen dance to Jingle Bells |
| `Snowballs` | 50 | The two snowmen of the yard have a snowball fight. One ball hits the window |

For a new event, add the texts to `News/Events.luau`, a file with the same name to `src/client/Events` that returns `{New = function(Stage)}`, and a picture to `Television/Live`. `New` returns `Draw(Elapsed, DeltaTime)` and, if it changes something outside of its folder, `Stop()`. Nothing may flash more than two times in a second.

To see an event now, start a playtest in Studio and set the attribute `Event` of `ServerScriptService.Server.Broadcast` on the server to its name. It works only in Studio.

## Speed

Measured in a Studio playtest on an i7-13700F with an RTX 4060, old and new version directly after each other. CPU is the real work of the main thread in a frame, without the wait for the screen (Studio itself needs about 2 ms of it). Studio stops at 60 FPS, so the work is the number to compare: below 6.9 ms is enough for 144 FPS.

| View, render level 10 | CPU ms | Scripts ms | Draw calls | Triangles |
| --- | --- | --- | --- | --- |
| Spawn | 6.1 -> 5.2 | 0.72 -> 0.29 | 324 | 639,000 |
| Fireplace | 5.3 -> 4.7 | 0.59 -> 0.10 | 105 | 174,000 |
| Television | 5.6 -> 4.4 | 0.67 -> 0.14 | 103 | 120,000 |
| Tree | 4.5 -> 4.6 | 0.44 -> 0.24 | 264 | 604,000 |
| Cocoa bar | 3.4 -> 3.1 | 0.44 -> 0.08 | 67 | 98,000 |
| Loft | 5.1 -> 3.4 | 0.71 -> 0.21 | 310 | 724,000 |
| Window | 4.3 -> 3.9 | 0.49 -> 0.21 | 209 | 324,000 |
| Corner behind the bar | 3.8 -> 3.9 | 0.54 -> 0.24 | 404 | 861,000 |

| Mean of all views | Before | After |
| --- | --- | --- |
| CPU at level 21 / 10 / 5 / 1 | 7.2 / 4.7 / 3.9 / 3.2 ms | 4.5 / 4.1 / 2.9 / 2.9 ms |
| GPU at level 10 | 1.8 ms | 1.9 ms |
| Frames above 25 ms in 3 minutes with all views and news | 30 | 2 |
| Longest work of one frame at a news cut | 13 to 22 ms | 7 to 9 ms, one was 14 ms |
| Server with 20 players | | 0.02 ms in a step |

The live events and the new shows came after these tables. Measured the same way, before and after them:

| Level 10, mean of the eight views | Before | With events and shows |
| --- | --- | --- |
| Scripts, no event | 0.164 ms | 0.167 ms |
| Scripts during an event | | 0.21 ms (`Fireworks`) to 0.43 ms (`Storm`), about 15% of the time |
| CPU per view | 2.8 to 4.0 ms | 2.8 to 4.2 ms |
| Longest work of one frame, start or end of an event | | 6.4 ms |
| Longest work of one frame, first time of a show | | 8.0 ms |
| Loading screen ready, mean | 2.31 s | 2.23 s |

About once in a minute there is one frame of 25 to 35 ms, also in the version before. We did not find the cause.

The client watches its own frame rate. Below 52 FPS it goes down one of five levels (`Core/Levels.luau`) in about 4 seconds, and it goes up again after 20 calm seconds. If a level does not hold, the next try comes later and later. `Core/Quality` has the attribute `Level` to try a level by hand.

What costs time:

- A viewport on the television builds its meshes again when a part that rested moves, or changes its size, color or transparency, and when the viewport was hidden with `Visible`. This took 4 to 10 ms. So models there get a `Rig`, they come and go only with their `CFrame`, and scenes hide outside of the screen.
- A property write costs about 0.002 ms. Write only what changed, and at 10 or 20 times per second when it looks the same.
- Each new pair of shape and material is one more draw call. Color and size are free, so ten boxes with ten colors are one call and ten different unions are ten calls. This is why `Solids.Fuse` joins the solids of an area by material.
- A standard ball has 432 triangles and a cylinder has 96. `Solids.Ball` has 116. `RenderFidelity` changed nothing in our measurements, so use a simpler mesh.
- The engine draws the shadow maps in each frame, also when nothing moves. So the number of objects with a shadow counts. Only large things near the fire and the chandelier cast shadows. Pass `false` to `Kit.Area` for an area that does not need them.

Budget from every place inside: at most 900,000 triangles and 450 draw calls, without shadows and other players. At most 11,000 parts, and 16 lights inside. `Check` covers the parts and lights. The corner behind the bar, at (37, 9, 21), is the most expensive view, so measure there first with `Stats.SceneTriangleCount` and `Stats.SceneDrawcallCount`.

`StreamingEnabled` is off. With it, all parts still reached the client, and the loading screen found nothing to load.

`Outside/Hide.luau` removes trees and ground that nobody can see from inside or from a place where players can walk. The gaps show when you fly higher in Studio. Leave out `Hide` if you want to take pictures from there.
