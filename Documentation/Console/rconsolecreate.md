# rconsolecreate

Opens the console window of the executor, which is a text window outside of Roblox. Scripts use it for long output, because the game cannot read it.

**Standard** | Console | Aliases: `consolecreate`, `rconsoleshow`, `consoleshow`

## Syntax

```luau
rconsolecreate(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- There is one console. A second call keeps the same window and its text.
- Text and a title that came before the call appear in the window.
- After `rconsoledestroy`, the function opens a new window.
- The window can take the focus away from Roblox.
- In Volt and Lynx, `rconsoleshow` is the same function. In Real, `rconsoleshow` only shows a console that exists.

## Errors

None.

## Example

```luau
rconsolecreate()
rconsolesettitle("My script")
rconsoleprint("The console is open\n")

task.wait(3)
rconsoledestroy()
```

## Notes for executor developers

1. Call `GetConsoleWindow`. If there is a window, show it with `ShowWindow` and return.
2. If not, call `AllocConsole`, then open `CONOUT$` and `CONIN$` again with `freopen_s`.
3. Remove `SC_CLOSE` from the system menu of the window, because the close button ends the whole process.
4. Set the saved title and write the saved text.

Common mistakes:

- `AllocConsole` gives 0 when a console exists. This is not an error.
- The output handles of the first console are used for the second one, which then stays empty.
- The calls are counted, so one `rconsoledestroy` does not close the window.

> [!NOTE]
> A script cannot see the window, and a flag in a Luau script can imitate this function and `rconsolehidden` together. So the result counts only if Roblox reports that it lost the focus when the console opened, or if you answer a question with `Prompt = true`.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can see the window | Core | you see no console window before the call, and you see it after the call | Call AllocConsole in the process that has a desktop. If a console exists, bring its window back with ShowWindow and SW_SHOW |
| opens the console window | Core | rconsolehidden changes from true to false after the call | Call AllocConsole, or ShowWindow with SW_SHOW if the process has a console already. AllocConsole gives 0 in that case, which is not an error |
| opens again after rconsoledestroy | Core | the console is visible after create, destroy and create | Set your window state back in rconsoledestroy. A flag such as Created that stays true makes the second call do nothing |
| two calls make one console | Strict | a second call raises no error, and one rconsoledestroy closes the console | Return early when the window is visible. Do not count the calls, because scripts call rconsoledestroy only once |
| returns nothing | Strict | the call gives no value back | Return 0 from the C function. Do not push the BOOL of AllocConsole, because it is 0 when the console exists already |
<!-- checks:end -->

## See also

- [rconsoledestroy](rconsoledestroy.md): closes the window
- [rconsolehide](rconsolehide.md): hides the window and keeps the text
- [rconsoleprint](rconsoleprint.md): writes text
- [rconsolehidden](rconsolehidden.md): tells whether the window is visible
