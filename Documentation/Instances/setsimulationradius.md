# setsimulationradius

Asks for a new physics simulation radius for the local player. Older scripts call it on each frame to own more loose parts. Some executors keep only the name, so that these scripts do not stop with an error.

**Extended** | Instances | Alias: `set_simulation_radius`

## Syntax

```luau
setsimulationradius(Radius: number, MaxRadius: number?): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Radius` | `number` | The new radius in studs. Many scripts pass `math.huge` |
| `MaxRadius` | `number?` | The new maximum, in executors that support it. Lynx sets the maximum to `Radius` when this is a number |

## Returns

Nothing.

## Behavior

| Executor | Effect |
| --- | --- |
| Potassium, Lynx, Synapse X, Krnl | The radius of the local player changes |
| Volt, Athena, Saiko | None. The call is accepted and ignored |

- Roblox changes the radius by itself. In a Studio test, 500 grew to 525 in one second, 1500 went back to 1000 in half a second, and `math.huge` stayed.
- The call can fail to give you a part. The server decides who owns it.

> [!TIP]
> Do not use this function to find out who owns a part. [isnetworkowner](isnetworkowner.md) answers that in each executor.

## Errors

| When | What happens |
| --- | --- |
| `Radius` is not a number | Not defined. Volt, Athena and Saiko ignore it |

## Example

```luau
setsimulationradius(500, 1000)

if getsimulationradius then
    print(getsimulationradius()) -- 500 in Potassium, the old radius in Volt
end
```

## Notes for executor developers

1. Read argument 1 with `luaL_checknumber` and argument 2 with `luaL_optnumber`.
2. Write `SimulationRadius`, and `MaximumSimulationRadius` if argument 2 is there, through the property descriptors of the local player.
3. If you do not want this effect, accept all arguments and return nothing.

Common mistakes:

- The number is cast to an integer. For `math.huge` the cast is undefined in C++ and can give a negative radius.
- Argument 2 is required. Most scripts pass one value.
- The function is missing, so scripts that call it on each frame stop.

## What finalUNC checks

An empty function is a valid result, so these checks cannot prove an effect. A note says if the radius changed. finalUNC restores the old value.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| accepts one radius and two radii | Core | (500) and (500, 1000) raise no error and return nothing. A note says if the radius changed | Read argument 1 with luaL_checknumber and argument 2 with luaL_optnumber. Write the members SimulationRadius and MaximumSimulationRadius of the local Player, or do nothing |
| accepts math.huge | Core | math.huge raises no error, because many scripts pass it in each frame | Keep the value a float. A cast of infinity to an integer is undefined in C++ and can give a negative radius |
<!-- checks:end -->

## See also

- [getsimulationradius](getsimulationradius.md): reads the radius
- [isnetworkowner](isnetworkowner.md): tells who simulates a part
