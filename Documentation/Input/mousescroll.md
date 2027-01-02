# mousescroll

Turns the mouse wheel at the current position of the cursor. Scripts use it to zoom the camera or to scroll a list.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mousescroll(Delta: number): ()
```

## Example

```luau
if isrbxactive() then
    mousescroll(120) -- one step up, the camera comes closer
    task.wait(0.5)
    mousescroll(-120) -- one step down
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Delta` | `number` | Positive scrolls up, negative scrolls down |

## Behavior

- `UserInputService.InputChanged` fires with `Enum.UserInputType.MouseWheel`. `Position.Z` is positive for up and negative for down. One step of the wheel gives 1 or -1.
- In Volt, Lynx and Real, 120 is one step of the wheel, as in Windows. Synapse X calls the unit pixels.
- The event goes to what is under the cursor.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- Synapse V3 takes `true` for up and `false` for down. Lynx accepts both forms.

## How to build it

1. Turn the argument into an `int32_t`.
2. Store it in the DWORD `mouseData` of `MOUSEINPUT`.
3. Send the event with `MOUSEEVENTF_WHEEL`.

Common mistakes:

- A negative double is converted directly to an unsigned type. The result is not defined in C++ and often scrolls up.
- `MOUSEEVENTF_HWHEEL` is used, which is the horizontal wheel.

> [!NOTE]
> finalUNC uses 120 and 240, and turns the wheel back after each check. The distance of the camera can still change a little.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"mousescroll"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>a positive number scrolls up</summary>

**Expected:** InputChanged fires for MouseWheel, and Position.Z is positive

**How to fix:** Send MOUSEEVENTF\_WHEEL with SendInput and put the argument in mouseData. MOUSEEVENTF\_HWHEEL is the horizontal wheel, which Roblox does not report here

</details>
<details>
<summary>a negative number scrolls down</summary>

**Expected:** InputChanged fires for MouseWheel, and Position.Z is negative

**How to fix:** Convert the number to int32 first, then store it in the DWORD mouseData. A direct conversion of a negative number to an unsigned type loses the sign

</details>

**Edge cases (2)**

<details>
<summary>scrolls in only one direction</summary>

**Expected:** no event has the opposite direction

**How to fix:** Send one wheel event with the full value. Do not send a second event to reset the wheel, because a wheel has no position

</details>
<details>
<summary>a larger number does not scroll less</summary>

**Expected:** mousescroll(240) turns the wheel at least as far as mousescroll(-120)

**How to fix:** Pass the full number on. 120 is one step of the wheel in Windows, so 240 is two steps

</details>
<!-- checks:end -->

## See also

- [mousemoveabs](mousemoveabs.md): moves the cursor first
- [mouse1click](mouse1click.md): clicks at the cursor
