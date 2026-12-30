# getsimulationradius

Returns the physics simulation radius of the local player. The client can simulate loose parts inside this radius.

**Optional** | [Instances](../README.md#instances) | Also named `get_simulation_radius`

## Syntax

```luau
getsimulationradius(): number
```

## Example

```luau
local Radius = getsimulationradius()

print(typeof(Radius), Radius >= 0) --> number true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Radius` | `number` | The radius in studs |

## Behavior

- The value is that of the hidden property `Player.SimulationRadius`. A thread with the capability `LocalUser`, such as one with identity 8, can also read it with a normal index.
- Roblox can change it at any time, so read it again when you need it.
- A call of [setsimulationradius](setsimulationradius.md) changes the result, if that function has an effect in your executor.

> [!TIP]
> The radius does not say who owns a part. Use [isnetworkowner](isnetworkowner.md) for that.

## How to build it

1. Get `Players.LocalPlayer`.
2. Read the float member `SimulationRadius` through its property descriptor.
3. Push it with `lua_pushnumber`.

Common mistakes:

- The last number from `setsimulationradius` is returned, although the engine changed the radius since then.
- `MaximumSimulationRadius` is returned. It is another property.

## What finalUNC checks

finalUNC writes a random number to `Player.SimulationRadius`, calls the function and writes the old number back. If its thread cannot use this property, the main check is skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getsimulationradius"}}
```

**Core checks (1)**

<details>
<summary>gives the radius of the engine</summary>

**Expected:** a random number that this check wrote to the property Player.SimulationRadius just before the call. A thread with the capability LocalUser can do that

**How to fix:** Read the float member SimulationRadius of the local Player on each call. Do not return the last number that setsimulationradius got, and do not return MaximumSimulationRadius

</details>

**Edge cases (1)**

<details>
<summary>is never negative</summary>

**Expected:** a number that is 0 or more, and not NaN

**How to fix:** Push the member as a float with lua\_pushnumber. A cast to an integer can give a negative number for math.huge

</details>
<!-- checks:end -->

## See also

- [setsimulationradius](setsimulationradius.md): asks for another radius
- [isnetworkowner](isnetworkowner.md): tells who simulates a part
