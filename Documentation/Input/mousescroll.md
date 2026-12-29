# mousescroll

Turns the mouse wheel at the current position of the cursor. Scripts use it to zoom the camera or to scroll a list.

**Standard** | Input

## Syntax

```luau
mousescroll(Delta: number): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Delta` | `number` | Positive scrolls up, negative scrolls down |

## Returns

Nothing.

## Behavior

- `UserInputService.InputChanged` fires with `Enum.UserInputType.MouseWheel`. `Position.Z` is positive for up and negative for down. One step of the wheel gives 1 or -1.
- In Volt, Lynx and Real, 120 is one step of the wheel, as in Windows. Synapse X calls the unit pixels.
- The event goes to what is under the cursor.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- Synapse V3 takes `true` for up and `false` for down. Lynx accepts both forms.

## Errors

Not defined.

## Example

```luau
if isrbxactive() then
    mousescroll(120) -- one step up, the camera comes closer
    task.wait(0.5)
    mousescroll(-120) -- one step down
end
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| a positive number scrolls up | Core | InputChanged fires for MouseWheel, and Position.Z is positive | Send MOUSEEVENTF_WHEEL with SendInput and put the argument in mouseData. MOUSEEVENTF_HWHEEL is the horizontal wheel, which Roblox does not report here |
| a negative number scrolls down | Core | InputChanged fires for MouseWheel, and Position.Z is negative | Convert the number to int32 first, then store it in the DWORD mouseData. A direct conversion of a negative number to an unsigned type loses the sign |
| scrolls in only one direction | Strict | no event has the opposite direction | Send one wheel event with the full value. Do not send a second event to reset the wheel, because a wheel has no position |
| a larger number does not scroll less | Strict | mousescroll(240) turns the wheel at least as far as mousescroll(120) | Pass the full number on. 120 is one step of the wheel in Windows, so 240 is two steps |
<!-- checks:end -->

## See also

- [mousemoveabs](mousemoveabs.md): moves the cursor first
- [mouse1click](mouse1click.md): clicks at the cursor
