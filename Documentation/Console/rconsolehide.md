# rconsolehide

Hides the console window without closing it. Use it when the user wants the window out of the way, but still needs its text later.

**Extended** | Console | Alias: `consolehide`

## Syntax

```luau
rconsolehide(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- The console still exists. `rconsoleshow` brings back the same window with the same text.
- A second call changes nothing.
- In Volt, `rconsoledestroy` is another name for this function. In Real, Athena and Lynx, the two functions differ.

## Errors

None.

## Example

```luau
rconsolecreate()
rconsoleprint("Read this later\n")
rconsolehide()

task.wait(3)
rconsoleshow() -- the window is back, with the text
```

## Notes for executor developers

1. Get the window with `GetConsoleWindow`. If it is NULL, return.
2. Call `ShowWindow` with `SW_HIDE`.
3. Leave the console attached, and keep its handles and its input.

Common mistakes:

- `FreeConsole` is called. It deletes the text, and the next window is empty.
- The function is an alias of `rconsoletoggle`, so a second call shows the window.

> [!NOTE]
> A script cannot see the window, and a flag in a Luau script can imitate this function and `rconsolehidden` together. So the result counts only if Roblox reports that it lost the focus when the console opened and got it back after this call, or if you answer a question with `Prompt = true`. It then also asks if the text is still there.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you see that the window is gone | Core | you see the console window before the call, and you do not see it after the call | Call ShowWindow with SW_HIDE. A smaller or a minimized window is not hidden |
| hides the console window | Core | rconsolehidden changes from false to true after the call | Call ShowWindow with SW_HIDE on the window from GetConsoleWindow |
| rconsoleshow brings it back | Core | rconsolehidden is false again after rconsolehide and then rconsoleshow | Keep the console attached while it is hidden. In rconsoleshow, call ShowWindow with SW_SHOW on the same window |
| a second call keeps it hidden | Strict | two calls in a row raise no error, and the console is still hidden | Do not share the code of rconsoletoggle. SW_HIDE on a hidden window changes nothing, so no state of your own is needed |
| the text is still there | Core | a code from before rconsolehide is in the console after rconsoleshow, and you choose it | Only hide the window. FreeConsole deletes the screen buffer, and rconsoleshow then opens an empty console |
<!-- checks:end -->

## See also

- [rconsoledestroy](rconsoledestroy.md): closes the window
- [rconsoletoggle](rconsoletoggle.md): switches between hidden and visible
- [rconsolehidden](rconsolehidden.md): reads the state
