# rconsoleprint

Writes text to the console window of the executor. The game cannot read this window, so it suits debug output that `print` would show to `LogService`.

**Standard** | Console | Aliases: `consoleprint`, `rconsolewrite`, `consolewrite`

## Syntax

```luau
rconsoleprint(Text: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Returns

Nothing.

## Behavior

- The new text comes after the old text.
- Most executors add no line break, so end the text with `\n`. Volt adds one after each call.
- The call works while the console is closed. The text appears later, opens a window, or is lost, depending on the executor.
- Synapse X and Volt read marks such as `@@RED@@` as a change of color. Others print the mark.
- The call can wait until the text is written.

## Errors

None for a string. Another type can raise an error, so call `tostring` first.

## Example

```luau
rconsolecreate()

for Index, Player in game:GetService("Players"):GetPlayers() do
    rconsoleprint(`{Index}. {Player.Name}\n`)
end
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can read the text | Core | the text is in the console window, and you choose the code that it contains | After AllocConsole, open CONOUT$ again for stdout, or use WriteConsole with a fresh handle. An old handle writes to nowhere |
| works while the console is closed | Core | the call raises no error, returns nothing, and the script continues | Keep the text in a buffer while there is no window, and write it when the console opens. WriteConsole without a console fails, and that must not become a Luau error |
| works while the console is open | Core | the call raises no error, returns nothing, and the console stays open | Write with WriteConsoleW and the length of the text, then return 0 from the C function. Never pass the text to printf as the format |
| accepts an empty string | Strict | the call raises no error for an empty string and returns nothing | Skip the write when the length is 0. A read of the last character of an empty string is out of bounds |
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsoleinfo](rconsoleinfo.md): a line with an information label
- [rconsolewarn](rconsolewarn.md): a warning
- [rconsoleerr](rconsoleerr.md): an error message
- [rconsoleinput](rconsoleinput.md): reads a line
