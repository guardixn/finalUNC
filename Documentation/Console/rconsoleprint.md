# rconsoleprint

Writes text to the console window of the executor. The game cannot read this window, so it suits debug output that `print` would show to `LogService`.

**Standard** | [Console](../README.md#console) | Also named `consoleprint`, `rconsolewrite`, `consolewrite`

## Syntax

```luau
rconsoleprint(Text: string): ()
```

## Example

```luau
rconsolecreate()

for Index, Player in game:GetService("Players"):GetPlayers() do
    rconsoleprint(`{Index}. {Player.Name}\n`)
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Behavior

- The new text comes after the old text.
- Most executors add no line break, so end the text with `\n`. Volt adds one after each call.
- The call works while the console is closed. The text appears later, opens a window, or is lost, depending on the executor.
- Synapse X and Volt read marks such as `@@RED@@` as a change of color. Others print the mark.
- The call can wait until the text is written.

## Errors

None for a string. Another type can raise an error, so call `tostring` first.

## How to build it

1. Read the text with `luaL_checklstring` and keep its length.
2. Convert it from UTF-8 to UTF-16 with `MultiByteToWideChar`.
3. Write it with `WriteConsoleW` on a worker thread. A user who selects text in the console stops all writes, and this must not stop the game.
4. Keep the text in a buffer while there is no window.

Common mistakes:

- The text is the format of `printf`. A `%s` in the text then closes the game.
- A handle from before `AllocConsole` is used, so the text goes nowhere.

> [!NOTE]
> A script cannot read the console. With `Prompt = true`, finalUNC prints a random code, and you choose the code that you see. Without your answer, the function has no result, because an empty function looks the same to a script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoleprint"}}
```

**Core checks (3)**

<details>
<summary>you can read the text</summary>

**Expected:** the text is in the console window, and you choose the code that it contains

**How to fix:** After AllocConsole, open CONOUT$ again for stdout, or use WriteConsole with a fresh handle. An old handle writes to nowhere

</details>
<details>
<summary>works while the console is closed</summary>

**Expected:** the call raises no error, returns nothing, and the script continues

**How to fix:** Keep the text in a buffer while there is no window, and write it when the console opens. WriteConsole without a console fails, and that must not become a Luau error

</details>
<details>
<summary>works while the console is open</summary>

**Expected:** the call raises no error, returns nothing, and the console stays open

**How to fix:** Write with WriteConsoleW and the length of the text, then return 0 from the C function. Never pass the text to printf as the format

</details>

**Edge cases (1)**

<details>
<summary>accepts an empty string</summary>

**Expected:** the call raises no error for an empty string and returns nothing

**How to fix:** Skip the write when the length is 0. A read of the last character of an empty string is out of bounds

</details>
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsoleinfo](rconsoleinfo.md): a line with an information label
- [rconsolewarn](rconsolewarn.md): a warning
- [rconsoleerr](rconsoleerr.md): an error message
- [rconsoleinput](rconsoleinput.md): reads a line
