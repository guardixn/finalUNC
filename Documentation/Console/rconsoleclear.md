# rconsoleclear

Removes all text from the console window. Scripts use it to show a menu or a status page again without the old lines.

**Standard** | Console | Alias: `consoleclear`

## Syntax

```luau
rconsoleclear(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- The window stays open, and new text starts at the top.
- The title does not change.

## Errors

None while a console is open.

## Example

```luau
rconsolecreate()

for Count = 3, 1, -1 do
    rconsoleclear()
    rconsoleprint(`Starting in {Count}\n`)
    task.wait(1)
end

rconsoledestroy()
```

## Notes for executor developers

1. Read the size of the buffer with `GetConsoleScreenBufferInfo`.
2. Fill all cells with `FillConsoleOutputCharacter` and `FillConsoleOutputAttribute`.
3. Move the cursor to 0, 0 with `SetConsoleCursorPosition`.
4. Empty the text that you keep for a closed window.

Common mistakes:

- `system("cls")` starts another process, shows a flash and blocks the thread.
- Only the visible part is cleared, so the user finds the old text above it.

> [!NOTE]
> A script cannot read the console. With `Prompt = true`, finalUNC prints a code before and after the call, and you choose the codes that you see. Without your answer, the function has no result. The test removes the text that is in your console now.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you see only the new text | Core | you choose the code that was printed after the call. The code from before the call is not in the console | Clear the whole screen buffer, not only the visible part, and empty the text that waits for the window |
| clears and keeps the console open | Core | the call raises no error, returns nothing, and rconsolehidden stays false | Fill the screen buffer with FillConsoleOutputCharacter, then move the cursor to 0, 0. Do not close the window and open a new one |
| an empty console can be cleared | Strict | a second call directly after the first raises no error | Do not treat a buffer with no text as a failure. FillConsoleOutputCharacter writes to all cells, so it does not depend on the text |
<!-- checks:end -->

## See also

- [rconsoleprint](rconsoleprint.md): writes text
- [rconsoledestroy](rconsoledestroy.md): closes the window
