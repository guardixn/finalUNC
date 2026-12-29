# firetouchinterest

Starts or ends a touch between two parts. The parts do not move and do not have to be near each other.

**Standard** | Instances | Aliases: `fire_touch_interest`, `firetouchtransmitter`

## Syntax

```luau
firetouchinterest(Toucher: BasePart, Target: BasePart, Toggle: boolean | number): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Toucher` | `BasePart` | The part that touches. For most scripts this is a part of your character |
| `Target` | `BasePart` | The part that is touched. Its `Touched` event fires |
| `Toggle` | `boolean \| number` | `0` starts the touch and `1` ends it. Booleans differ, see the table |

## Returns

Nothing.

## Behavior

| `Toggle` | sUNC, Saiko, Potassium | Volt, Athena, Lynx |
| --- | --- | --- |
| `0` | start | start |
| `1` | end | end |
| `true` | start | end |
| `false` | end | start |

- `0` fires `Target.Touched` with `Toucher` as the argument. `TouchEnded` stays silent.
- `1` after it fires `Target.TouchEnded` with `Toucher`. You can start and end again.
- The engine puts touches into a queue. Wait between `0` and `1`, for example with `task.wait()`.
- Both parts must be in `workspace`, and `CanTouch` must be on.
- In Roblox physics, two anchored parts never touch. Use a `Toucher` that is not anchored, such as a part of your character.
- A touch by a part of your character also reaches the server.
- Two starts without an end, or an end without a start, have no defined result.

> [!TIP]
> Use `0` and `1` in your scripts. They mean the same in all columns of the table.

## Errors

| When | What happens |
| --- | --- |
| One of the first two arguments is not a `BasePart` | An error |

## Example

```luau
local Pad = Instance.new("Part")
Pad.Anchored = true
Pad.Position = Vector3.new(500, 5000, 0)
Pad.Parent = workspace

local Toucher = Instance.new("Part")
Toucher.Name = "Toucher"
Toucher.Position = Vector3.new(0, 5000, 0)
Toucher.Parent = workspace

Pad.Touched:Connect(function(Part)
    print("start", Part.Name)
end)
Pad.TouchEnded:Connect(function(Part)
    print("end", Part.Name)
end)

task.wait()
firetouchinterest(Toucher, Pad, 0) --> start Toucher
task.wait(0.5)
firetouchinterest(Toucher, Pad, 1) --> end Toucher
```

## Notes for executor developers

1. Check that both arguments are parts and that both are in the same world. A part without a world gives a null pointer.
2. Read the toggle by its type:

```cpp
bool Starts;

if (lua_type(L, 3) == LUA_TBOOLEAN)
    Starts = lua_toboolean(L, 3);
else
    Starts = luaL_checkinteger(L, 3) == 0;
```

3. Call `World::reportTouchInfo` with the primitives of both parts and the type of the event.

Common mistakes:

- `lua_toboolean` reads a number. `0` and `1` are both true in Luau, so the touch never ends.
- `lua_tointegerx` reads a boolean. It gives 0 for `true` and for `false`.
- One part moves to the other one and back. A `Changed` handler sees it, and `TouchEnded` fires without a second call.
- One part grows until it reaches the other one. Roblox makes a real touch then, also on the server, but each script sees the new size.
- The connected function gets the wrong part.

> [!WARNING]
> Do not write this function in Luau. A thread in `Touched:Wait()` does not continue, and the server gets nothing.

## What finalUNC checks

finalUNC tests with two new parts first. If they give no event, it uses the head or the root part of your character. It measures the gap between the two parts in each physics step and after each write, so a function that moves a part or changes its size fails. In the finalUNC lobby, the server counts the touches of its own part and tells finalUNC the number.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| 0 starts a touch | Core | Target.Touched fires with the first part as its argument, and the gap between the two parts stays above 10 studs, also if a part gets another size | Call World::reportTouchInfo with the primitives of both parts and the type for a start. Give the first argument as the part that touches, and write no CFrame and no Size |
| 1 ends the touch | Core | after a start, Target.TouchEnded fires with the first part as its argument | Compare the number with 0 and 1. Do not use lua_toboolean, because 0 and 1 are both true in Luau |
| reaches the server | Core | in the lobby, the server counts a touch of its own part by your character, and the character does not go there and does not grow | Report the touch to the physics world of the engine, which sends it to the server. firesignal and a loop over getconnections run only the functions of the client |
| 0 does not end the touch | Strict | only Touched fires after 0, exactly one time | Send only the event that the caller asked for. A function that moves the part and moves it back gives Touched and TouchEnded in one call |
| one boolean starts and the other one ends | Strict | true starts and false ends (sUNC), or false starts and true ends (some executors). The two booleans never do the same thing | Test lua_type first. For a boolean use lua_toboolean, because lua_tointegerx gives 0 for true and for false. sUNC defines true as the start |
| touch can start and end again | Strict | 0, 1, 0, 1 gives Touched, TouchEnded, Touched, TouchEnded | Do not disconnect the events or remove the TouchInterest object after the first touch |
| wakes a thread that waits for the event | Strict | Target.Touched:Wait() returns the first part | Report the touch to the engine. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing |
| moves no part and writes no property | Strict | no property of the second part changes, and no script writes the CFrame or the Size of the first part | Do not move one part to the other one. Use the physics function of the engine, which needs no contact and no write |
| rejects a value that is not a BasePart | Strict | nil or a table in place of a part raises an error | Check the userdata tag of both arguments before you read the pointers, and call luaL_argerror |
| rejects an Instance of a wrong class | Strict | a Folder in place of one of the parts raises an error | Check IsA("BasePart") for both arguments before you read the primitive. A Folder has no primitive, so the engine gets a garbage pointer |
<!-- checks:end -->

## See also

- [fireclickdetector](fireclickdetector.md) and [fireproximityprompt](fireproximityprompt.md): the same idea for clicks and prompts
