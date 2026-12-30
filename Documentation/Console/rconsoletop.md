# rconsoletop

Keeps the console window above all other windows, or stops that. Use it when the user must see the output while the game is in front.

**Optional** | [Console](../README.md#console) | Also named `consoletop`

## Syntax

```luau
rconsoletop(OnTop: boolean): ()
```

## Example

```luau
rconsolecreate()
rconsoletop(true)
rconsoleprint("I stay in front for 5 seconds\n")

task.wait(5)
rconsoletop(false)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `OnTop` | `boolean` | `true` keeps the window on top, `false` gives it the normal order |

## Behavior

- `true` keeps the window on top until you call the function with `false`.
- In Volt, the call also shows a hidden console. Others do not say so, so open the console first.

## How to build it

1. Call `SetWindowPos` on the window from `GetConsoleWindow`.
2. Use `HWND_TOPMOST` for `true` and `HWND_NOTOPMOST` for `false`.
3. Add the flags `SWP_NOMOVE`, `SWP_NOSIZE` and `SWP_NOACTIVATE`.

Common mistakes:

- Without `SWP_NOMOVE` and `SWP_NOSIZE`, the window jumps to 0, 0 and has no size.
- `HWND_BOTTOM` for `false` puts the window behind the game.

> [!NOTE]
> A script cannot see the order of windows. With `Prompt = true`, finalUNC calls the function with `true` and `false` in random order, and you say if the console is in front of Roblox. Without your answers, the function has no result.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoletop"}}
```

**Core checks (3)**

<details>
<summary>you see the console in front only after true</summary>

**Expected:** after a click on the Roblox window, the console is in front of it for true and behind it for false

**How to fix:** Pass HWND\_TOPMOST or HWND\_NOTOPMOST to SetWindowPos for the console window. SetForegroundWindow brings it to the front only until the next click

</details>
<details>
<summary>true keeps the console open</summary>

**Expected:** the call raises no error, returns nothing, and an open console stays open

**How to fix:** Call SetWindowPos on GetConsoleWindow() with HWND\_TOPMOST, SWP\_NOMOVE and SWP\_NOSIZE, then return 0

</details>
<details>
<summary>false keeps the console open</summary>

**Expected:** rconsoletop(false) after rconsoletop(true) raises no error, returns nothing, and the console stays open

**How to fix:** Use HWND\_NOTOPMOST for false. HWND\_BOTTOM or SW\_HIDE makes the console disappear behind the game

</details>
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsolehide](rconsolehide.md): hides it
