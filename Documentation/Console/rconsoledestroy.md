# rconsoledestroy

Closes the console window of the executor. Call it when your script ends, so that no window stays open.

**Standard** | Console | Aliases: `consoledestroy`, `rconsoleclose`

## Syntax

```luau
rconsoledestroy(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- The window closes and its text is gone. Executors that only hide the window can keep the text.
- The title stays for the next console.
- `rconsoleprint` raises no error after the call. In Athena, it opens a new window.
- A thread that waits in `rconsoleinput` gets an empty string in Volt and an error in Lynx.

## Errors

None while a console is open.

## Example

```luau
rconsolecreate()
rconsoleprint("This window closes after 3 seconds\n")
task.wait(3)
rconsoledestroy()

if rconsolehidden then
    print(rconsolehidden()) --> true
end
```

## Notes for executor developers

1. End a read that waits in `rconsoleinput` and resume its thread.
2. Close the streams for `CONOUT$` and `CONIN$`, and set the saved handles to null.
3. Hide the window, then call `FreeConsole`.
4. Do nothing when there is no console.

Common mistakes:

- `FreeConsole` alone leaves the window open while another process uses the same console.
- A window handle from the first console is used for the second one. Call `GetConsoleWindow` each time.

> [!NOTE]
> A script cannot see the window, and a flag in a Luau script can imitate this function and `rconsolehidden` together. So the result counts only if Roblox reports that it lost the focus when the console opened and got it back after this call, or if you answer a question with `Prompt = true`. If your console was open before the test, finalUNC opens it again, but the old text can be gone.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you see that the window is gone | Core | you see the console window before the call, and you do not see it after the call | Hide the window before FreeConsole. If another process shares the console, the window stays open after FreeConsole |
| closes the console window | Core | rconsolehidden changes from false to true after the call | Hide the window with ShowWindow(GetConsoleWindow(), SW_HIDE), or call FreeConsole. FreeConsole alone keeps the window open if another process shares it |
| closes a console that was opened again | Core | the second rconsoledestroy also closes the window | Get the window handle with GetConsoleWindow in each call. A handle from the first console is invalid after AllocConsole makes a new one |
| rconsoleprint works after it | Strict | rconsoleprint raises no error while the console is closed again | Close the CONOUT$ stream before FreeConsole and set the handle to null. A print to the old handle fails or crashes |
| returns nothing | Strict | the call gives no value back | Return 0 from the C function. Do not push the BOOL of FreeConsole or ShowWindow |
<!-- checks:end -->

## See also

- [rconsolehide](rconsolehide.md): hides the window and keeps the text
- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsoleclear](rconsoleclear.md): removes only the text
