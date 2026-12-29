# rconsoletop

Keeps the console window above all other windows, or stops that. Use it when the user must see the output while the game is in front.

**Extended** | Console | Alias: `consoletop`

## Syntax

```luau
rconsoletop(OnTop: boolean): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `OnTop` | `boolean` | `true` keeps the window on top, `false` gives it the normal order |

## Returns

Nothing.

## Behavior

- `true` keeps the window on top until you call the function with `false`.
- In Volt, the call also shows a hidden console. Others do not say so, so open the console first.

## Errors

None.

## Example

```luau
rconsolecreate()
rconsoletop(true)
rconsoleprint("I stay in front for 5 seconds\n")

task.wait(5)
rconsoletop(false)
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you see the console in front only after true | Core | after a click on the Roblox window, the console is in front of it for true and behind it for false | Pass HWND_TOPMOST or HWND_NOTOPMOST to SetWindowPos for the console window. SetForegroundWindow brings it to the front only until the next click |
| true keeps the console open | Core | the call raises no error, returns nothing, and an open console stays open | Call SetWindowPos on GetConsoleWindow() with HWND_TOPMOST, SWP_NOMOVE and SWP_NOSIZE, then return 0 |
| false keeps the console open | Core | rconsoletop(false) after rconsoletop(true) raises no error, returns nothing, and the console stays open | Use HWND_NOTOPMOST for false. HWND_BOTTOM or SW_HIDE makes the console disappear behind the game |
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsolehide](rconsolehide.md): hides it
