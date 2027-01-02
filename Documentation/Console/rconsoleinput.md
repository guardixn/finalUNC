# rconsoleinput

Waits until the user types a line in the console window and presses Enter, then returns the line. Scripts use it for a question, such as a name or a menu number.

**Standard** | [Console](../README.md#console) | Also named `consoleinput`, `rconsoleinputasync`

## Syntax

```luau
rconsoleinput(): string
```

## Example

```luau
rconsolecreate()
rconsoleprint("What is your name? ")

local Name = rconsoleinput()

rconsoleprint(`Hello, {Name}\n`)
```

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

## How to build it

1. Keep the Luau thread alive with a reference in the registry, then return `lua_yield`.
2. Call `ReadConsoleW` on `CONIN$` from a worker thread.
3. Remove `\r\n` from the end and convert the line to UTF-8.
4. Give the line to the scheduler. Check that the Luau thread still exists before you resume it.

Common mistakes:

- `ReadConsole` runs on the thread of the scheduler, so the game stops until Enter.
- `scanf("%s")` stops at the first space.
- A part of the line break stays in the buffer, so the next call returns an empty line at once.

> [!NOTE]
> The function waits for a person, so its check is off by default and runs only with `Prompt = true`. You don't have to type anything.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoleinput"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (1)**

<details>
<summary>waits for a line</summary>

**Expected:** the calling thread still waits half a second after the call, and the game continues

**How to fix:** Return lua\_yield from the C function, read the line with ReadConsoleW on a worker thread, and resume the thread of the script when the line is complete

</details>
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window first
- [rconsoleprint](rconsoleprint.md): shows the question
- [messagebox](../Interface/messagebox.md): a question with buttons
