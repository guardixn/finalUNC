# setfpscap

Sets the highest number of frames per second for the game. Users raise it for a fast monitor, or lower it to save power while the game runs in the background.

**Standard** | [Miscellaneous](../README.md#miscellaneous) | Also named `set_fps_cap`

## Syntax

```luau
setfpscap(Fps: number): ()
```

## Example

```luau
local Frames = 0
local Connection = game:GetService("RunService").RenderStepped:Connect(function()
    Frames += 1
end)

setfpscap(30)
task.wait(1)
Frames = 0
task.wait(2)
Connection:Disconnect()

print(Frames / 2 > 25 and Frames / 2 < 35) --> true
setfpscap(60)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Fps` | `number` | The new limit. `0` removes it. |

## Behavior

- The game runs with about `Fps` frames per second or less. A slow computer can stay below the limit.
- Each call replaces the limit of the call before.
- `0` removes the limit in UNC and Volt. Real sets 2000 for it, which has the same effect.
- The vertical sync of the monitor still applies.
- No document defines a negative number, a fraction, infinity or NaN.

## Errors

A value that is not a number raises an error.

## How to build it

1. Read the argument with `luaL_checknumber`. `lua_tonumber` gives 0 for a wrong type, and the limit disappears in silence.
2. Handle `0` before the division, and write a very short interval for it.
3. Write `1 / Fps` as a double into the frame interval of the task scheduler, or set `UserGameSettings.FramerateCap`.

> [!WARNING]
> The interval is in seconds. A value in milliseconds stops the game nearly completely.

The checks measure seven frames for each limit, after all other checks, and put the old limit back. They also measure how long scripts run in each frame. A loop in a script can slow the game down without a limit, so the result is skipped when scripts use more than 40 percent of the time. Without [getfpscap](getfpscap.md) the old limit is often not known. Then they remove the limit and add a note to the report.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setfpscap"}}
```

**Core checks (1)**

<details>
<summary>limits the frame rate</summary>

**Expected:** after setfpscap(30) the game runs with about 30 frames per second

**How to fix:** Write 1 / Fps as a double into the frame interval of the task scheduler, or set UserGameSettings.FramerateCap. A number that you only store changes nothing, and a loop that waits in a script blocks all other scripts. The interval is in seconds, not in milliseconds

</details>

**Edge cases (3)**

<details>
<summary>a later call replaces the cap</summary>

**Expected:** setfpscap(45) after setfpscap(30) raises the frame rate to about 45

**How to fix:** Replace the stored cap on each call. Do not keep the lowest value, and do not install a second limiter next to the first one

</details>
<details>
<summary>zero removes the cap</summary>

**Expected:** after a cap below 54, setfpscap(0) raises the frame rate to 54 or more

**How to fix:** Treat 0 as no limit, and write a very short frame interval for it, such as 1 / 10000. The result of 1 / 0 is infinity, and with this interval the game stops

</details>
<details>
<summary>rejects a text</summary>

**Expected:** setfpscap with a text that is not a number raises an error

**How to fix:** Read the argument with luaL\_checknumber. lua\_tonumber gives 0 for a wrong type, and then the cap disappears without a message

</details>
<!-- checks:end -->

## See also

- [getfpscap](getfpscap.md)
