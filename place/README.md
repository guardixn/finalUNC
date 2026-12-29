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
| `src/client` | Animation, sound and screens. `Main.client.luau` starts each module and owns the only frame loop |
| `src/server`, `src/shared`, `src/testbed` | Server code, news and radio texts, test fixtures |

Coordinates are in studs with Y up. The cabin floor is at Y 4, the loft floor at Y 16, and the inside goes from X -40 to 40 and Z -26 to 26. The front window faces -Z.

## Add something

1. Pick the area and open the part, for example `build/Furniture/Bar.luau`.
2. Use the tools of that area: `Kit.Rounded`, `Kit.Turned`, `Kit.Mesh`, `Kit.Seat`. Reuse a mesh that is already there when you can.
3. Build that part, look at it in Studio, then measure it in a playtest.
4. A new part also needs its name in `AREAS` in `build.py`.

For an animation, add a module to `src/client` that returns `{Start = function(Context)}` and use `Context.OnUpdate`. Do not add a second frame loop.

Some names are used by the scripts, so keep them: `Screen` of the monitor and the television, all parts of the radio, `Mug`, `CocoaMug`, `Kettle`, `Cat`, `Pendulum`, `Bulb`, `Flame`, and `Hook` of the lanterns. `Kit.Finish` fuses the solids of a whole area, so give a solid the tag `Kit.Single` when a script needs it by name.

## Budget

From every place inside the cabin: at most 900,000 triangles and 450 draw calls, without shadows and without other players. At most 11,000 parts, and 16 lights inside. `Check` covers the parts and lights. Measure the rest in a playtest with `Stats.SceneTriangleCount` and `Stats.SceneDrawcallCount`.

| View, render level 10 | Triangles | Draw calls |
| --- | --- | --- |
| Spawn | 728,000 | 322 |
| Front window | 337,000 | 219 |
| Loft, to the west | 741,000 | 316 |
| Loft window | 53,000 | 54 |
| Cocoa bar | 817,000 | 371 |
| Highest view, corner behind the bar | 895,000 | 445 |

The corner behind the bar, at (37, 9, 21), has only 5,000 triangles left, so measure there first.

What costs draw calls: each new pair of shape and material is one more call. Color and size are free, so ten boxes with ten colors are one call and ten different unions are ten calls. This is why `Solids.Fuse` joins the solids of an area by material.

What costs triangles: a standard ball has 432 and a cylinder has 96. `Solids.Ball` has 116. `RenderFidelity` changed nothing in our measurements, so use a simpler mesh.

Shadows: an object is drawn again for each light that casts them. Only large things near the fire and the chandelier cast shadows. Pass `false` to `Kit.Area` for an area that does not need them.

`Outside/Hide.luau` removes trees and ground that nobody can see from inside. The gaps show when you fly outside in Studio. Leave out `Hide` if you want to take pictures from there.
