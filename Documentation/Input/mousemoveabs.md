# mousemoveabs

Moves the cursor to a position in pixels. Use it to put the cursor on a button before a click.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mousemoveabs(X: number, Y: number): ()
```

## Example

```luau
local Center = workspace.CurrentCamera.ViewportSize / 2

if isrbxactive() then
    mousemoveabs(Center.X, Center.Y) -- the middle of the screen
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `X` | `number` | Pixels from the left edge |
| `Y` | `number` | Pixels from the top edge |

## Behavior

- X counts from the left edge and Y from the top edge. The old position does not matter.
- Volt, Athena, Synapse X and Real count from the corner of the Roblox window. An executor that gives the numbers to `SetCursorPos` counts from the corner of the screen.
- `UserInputService:GetMouseLocation()` can differ from your numbers by a fixed offset, such as the height of the top bar.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.

## Errors

Not defined. Positions outside of the window are not defined either.

## How to build it

1. Turn both numbers into whole numbers.
2. Change the position from the window to the screen with `ClientToScreen`.
3. Call `SetCursorPos`, or send `MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE` with units from 0 to 65535.

Common mistakes:

- Pixels are used with `MOUSEEVENTF_ABSOLUTE`. The cursor then goes to the top left corner.
- The ABSOLUTE flag is missing, so the numbers move the cursor by an offset.
- The process does not know the display scaling, and all distances are too long or too short.

> [!NOTE]
> finalUNC accepts both zero points and a scale from 0.5 to 3. If the cursor leaves the Roblox window, the check is skipped. Leave the mouse alone during these checks.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"mousemoveabs"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>moves to the position</summary>

**Expected:** a target that is 120 pixels to the right and 80 pixels lower moves the cursor right and down, in the same proportion

**How to fix:** Change the position from the client area of the Roblox window to the screen with ClientToScreen, then call SetCursorPos. MOUSEEVENTF\_ABSOLUTE needs units from 0 to 65535, not pixels

</details>
<details>
<summary>the start position does not matter</summary>

**Expected:** the same target gives the same cursor position from two different places

**How to fix:** Do not add the values to the current position. Without MOUSEEVENTF\_ABSOLUTE, mouse\_event and SendInput read them as a relative movement

</details>

**Edge cases (3)**

<details>
<summary>X is horizontal</summary>

**Expected:** a larger X moves the cursor only to the right

**How to fix:** Read argument 1 as X and argument 2 as Y. X counts from the left edge

</details>
<details>
<summary>Y is vertical</summary>

**Expected:** a larger Y moves the cursor only down

**How to fix:** Read argument 2 as Y. Y counts from the top edge and grows downward, as in Windows and in Roblox interfaces

</details>
<details>
<summary>one unit is about one pixel</summary>

**Expected:** 120 units move the cursor between 60 and 360 pixels, because display scaling can change the size

**How to fix:** Use pixels as the unit. If the distance is far too small or too large, the values are read as normalized units

</details>
<!-- checks:end -->

## See also

- [mousemoverel](mousemoverel.md): moves by an offset
- [mouse1click](mouse1click.md): clicks at the cursor
