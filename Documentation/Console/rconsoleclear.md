# rconsoleclear

Removes all text from the console window. Scripts use it to show a menu or a status page again without the old lines.

**Standard** | [Console](../README.md#console) | Also named `consoleclear`

## Syntax

```luau
rconsoleclear(): ()
```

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

## Behavior

- The window stays open, and new text starts at the top.
- The title does not change.

## How to build it

1. Read the size of the buffer with `GetConsoleScreenBufferInfo`.
2. Fill all cells with `FillConsoleOutputCharacter` and `FillConsoleOutputAttribute`.
3. Move the cursor to 0, 0 with `SetConsoleCursorPosition`.
4. Empty the text that you keep for a closed window.

Common mistakes:

- `system("cls")` starts another process, shows a flash and blocks the thread.
- Only the visible part is cleared, so the user finds the old text above it.

> [!NOTE]
> A script cannot read the console, and an empty function looks the same to it. So finalUNC runs the checks, a failure counts, and a pass does not. The test removes the text that is in your console now.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoleclear"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (1)**

<details>
<summary>clears and keeps the console open</summary>

**Expected:** the call raises no error, returns nothing, and rconsolehidden stays false

**How to fix:** Fill the screen buffer with FillConsoleOutputCharacter, then move the cursor to 0, 0. Do not close the window and open a new one

</details>

**Edge cases (1)**

<details>
<summary>an empty console can be cleared</summary>

**Expected:** a second call directly after the first raises no error

**How to fix:** Do not treat a buffer with no text as a failure. FillConsoleOutputCharacter writes to all cells, so it does not depend on the text

</details>
<!-- checks:end -->

## See also

- [rconsoleprint](rconsoleprint.md): writes text
- [rconsoledestroy](rconsoledestroy.md): closes the window
