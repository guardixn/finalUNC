# The finalUNC lobby

`finalUNC.rbxl` is the Roblox place where people run the test. Players stand in a warm wooden cabin in a snowy forest at dusk, with a fire, a Christmas tree, a television with silly news, a radio, a cocoa bar and a loft. They cannot go outside. It is made for up to 20 players; the limit itself is a setting of the place (12 now).

The place also holds the testbed: objects with known values that the test checks. It has its own page, [TESTBED.md](TESTBED.md).

## Build it

Open `finalUNC.rbxl` in Roblox Studio, turn on the Studio MCP server, stop any playtest, then run:

```
python place/build.py
```

This builds every area, pushes the scripts, checks the scene and saves the place. It takes about one and a half minutes, and most of that time is the search for scenery that nobody can see.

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
| `src/loading` | The loading screen. It loads what the first view needs, then the rest in the background |
| `src/shared` | `Schedule` says what runs on the television and the radio at a time. `News` and `Stations` have the texts |
| `src/server`, `src/testbed` | Server code, test fixtures |

Coordinates are in studs with Y up. The cabin floor is at Y 4, the loft floor at Y 16, and the inside goes from X -40 to 40 and Z -26 to 26. The front window faces -Z.

## Add something

1. Pick the area and open the part, for example `build/Furniture/Bar.luau`.
2. Use the tools of that area: `Kit.Rounded`, `Kit.Turned`, `Kit.Mesh`, `Kit.Seat`. Reuse a mesh that is already there when you can.
3. Build that part, look at it in Studio, then measure it in a playtest.
4. A new part also needs its name in `AREAS` in `build.py`.

For an animation, add a module to `src/client` that returns `{Start = function(Context)}` and use `Context.Every(Name, Rate, Function, IsSeen)`. `Rate` is in calls per second, and 0 means each frame. `IsSeen` stops the work when nobody can see it, for example with `View.Near`. The name shows in the MicroProfiler. Do not add a second frame loop.

The server sets only the start time (`StartedAt`). Each client gets the program from `Schedule`, so all players see and hear the same thing. Put new events there, not in a drawing module.

The radio is quiet background music. Each player can change the station for themselves, and there is no volume control. The level is `Loudness` in `src/client/Radio/Speaker.luau`.

All code in `src/client`, `src/server`, `src/shared` and `src/loading` is `--!strict` and has no errors in luau-lsp. The fixtures in `src/testbed` and `src/server/Pages` stay as they are, because the test knows their lines, constants and globals.

Some names are used by the scripts, so keep them: `Screen` of the monitor and the television, all parts of the radio, `Mug`, `CocoaMug`, `Kettle`, `Cat`, `Pendulum`, `Bulb`, `Flame`, and `Hook` of the lanterns. `Kit.Finish` fuses the solids of a whole area, so give a solid the tag `Kit.Single` when a script needs it by name.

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

The client watches its own frame rate. Below 52 FPS it goes down one of five levels (`Core/Levels.luau`) in about 4 seconds, and it goes up again after 20 calm seconds. If a level does not hold, the next try comes later and later. `Core/Quality` has the attribute `Level` to try a level by hand.

What costs time:

- A viewport on the television builds its meshes again when a part that rested moves, or changes its size, color or transparency, and when the viewport was hidden with `Visible`. This took 4 to 10 ms. So models there get a `Rig`, they come and go only with their `CFrame`, and scenes hide outside of the screen.
- A property write costs about 0.002 ms. Write only what changed, and at 10 or 20 times per second when it looks the same.
- Each new pair of shape and material is one more draw call. Color and size are free, so ten boxes with ten colors are one call and ten different unions are ten calls. This is why `Solids.Fuse` joins the solids of an area by material.
- A standard ball has 432 triangles and a cylinder has 96. `Solids.Ball` has 116. `RenderFidelity` changed nothing in our measurements, so use a simpler mesh.
- The engine draws the shadow maps in each frame, also when nothing moves. So the number of objects with a shadow counts. Only large things near the fire and the chandelier cast shadows. Pass `false` to `Kit.Area` for an area that does not need them.

Budget from every place inside: at most 900,000 triangles and 450 draw calls, without shadows and other players. At most 11,000 parts, and 16 lights inside. `Check` covers the parts and lights. The corner behind the bar, at (37, 9, 21), is the most expensive view, so measure there first with `Stats.SceneTriangleCount` and `Stats.SceneDrawcallCount`.

`StreamingEnabled` is off. With it, all parts still reached the client, and the loading screen found nothing to load.

`Outside/Hide.luau` removes trees and ground that nobody can see from inside. The gaps show when you fly outside in Studio. Leave out `Hide` if you want to take pictures from there.
