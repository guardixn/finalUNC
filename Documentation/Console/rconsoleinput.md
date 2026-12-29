# rconsoleinput

Waits until the user types a line in the console window and presses Enter, then returns the line. Scripts use it for a question, such as a name or a menu number.

**Standard** | Console | Aliases: `consoleinput`, `rconsoleinputasync`

## Syntax

```luau
rconsoleinput(): string
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Line` | `string` | What the user typed |

## Behavior

- Only the calling thread waits. The game and all other threads continue.
- The result has the full line with its spaces, but not the line break.
- If the console closes during the wait, Volt gives an empty string and Lynx raises an error.
- Lynx and Synapse V3 cut the line at 4096 characters.

## Errors

| When | What happens |
| --- | --- |
| The console closes while the function waits | An empty string or an error |
| There is no console | Not defined. Open it first. |

## Example

```luau
rconsolecreate()
rconsoleprint("What is your name? ")

local Name = rconsoleinput()

rconsoleprint(`Hello, {Name}\n`)
```

## Notes for executor developers

1. Keep the Luau thread alive with a reference in the registry, then return `lua_yield`.
2. Call `ReadConsoleW` on `CONIN$` from a worker thread.
3. Remove `\r\n` from the end and convert the line to UTF-8.
4. Give the line to the scheduler. Check that the Luau thread still exists before you resume it.

Common mistakes:

- `ReadConsole` runs on the thread of the scheduler, so the game stops until Enter.
- `scanf("%s")` stops at the first space.
- A part of the line break stays in the buffer, so the next call returns an empty line at once.

> [!NOTE]
> All checks need a person, so they run only with `Prompt = true`. finalUNC shows a random code in the game, and you type it in the console. Without an answer in 60 seconds, it skips the check.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the line that you typed | Core | the result is the two codes that you typed, with the space between them | Read the whole line with ReadConsoleW on CONIN$ and push it with lua_pushlstring. scanf with %s stops at the first space |
| waits until you press Enter | Core | the calling thread still waits half a second after the call, the game continues, and a string comes after Enter | Return lua_yield from the C function, read the line on a worker thread, and resume the thread of the script when the line is complete |
| leaves out the line break | Strict | the result has no line break at the end | Remove \r\n from the end of the text that ReadConsoleW gives. With it, a comparison such as Answer == "yes" is never true |
| the second call waits for a new line | Strict | two calls give the two lines in the order in which you typed them | Remove the line break of the first line from the input buffer. If it stays, the second call returns an empty line at once |
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window first
- [rconsoleprint](rconsoleprint.md): shows the question
- [messagebox](../Interface/messagebox.md): a question with buttons
