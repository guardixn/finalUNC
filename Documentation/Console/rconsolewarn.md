# rconsolewarn

Writes a warning to the console window. Use it for a problem that does not stop your script.

**Extended** | Console | Alias: `consolewarn`

## Syntax

```luau
rconsolewarn(Text: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Returns

Nothing.

## Behavior

- The line has the label `[WARN]` or `[WARNING]`, a yellow color, or both.
- Some executors add a line break at the end, others do not.
- The call works while the console is closed.

## Errors

None for a string. Another type can raise an error.

## Example

```luau
rconsolecreate()

if not getcustomasset then
    rconsolewarn("No getcustomasset, so the menu has no icons\n")
end
```

## Notes for executor developers

1. Set the color with `SetConsoleTextAttribute` to `FOREGROUND_RED | FOREGROUND_GREEN`, which is yellow.
2. Write the label and the text.
3. Set the color from before the call again.

Common mistakes:

- The color is not set back, so all later text is yellow.
- The function is an alias of `warn`, which the game can read with `LogService`.

> [!NOTE]
> A script cannot read the console. With `Prompt = true`, finalUNC prints a random code, and you choose the code that you see. Without your answer, the function has no result, because an empty function looks the same to a script.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can read the text | Core | the warning is in the console window, and you choose the code that it contains | Write to the console window and not to the log of Roblox. An alias of warn prints to the wrong place |
| works while the console is closed | Core | the call raises no error, returns nothing, and the script continues | Keep the line and its color together in the buffer until the window opens. SetConsoleTextAttribute without a window fails, so ignore that result |
| works while the console is open | Core | the call raises no error, returns nothing, and the console stays open | Set the color, write the text, set the old color again, and return 0. Do not call warn, because the game can read the developer console |
| accepts an empty string | Strict | the call raises no error for an empty string and returns nothing | Accept a text of length 0. length - 1 of an unsigned 0 is a very large number, so a loop with that limit reads out of bounds |
<!-- checks:end -->

## See also

- [rconsoleinfo](rconsoleinfo.md): an information line
- [rconsoleerr](rconsoleerr.md): an error message
- [rconsoleprint](rconsoleprint.md): text without a label
