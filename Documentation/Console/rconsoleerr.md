# rconsoleerr

Writes an error message to the console window. It only reports: your script continues after the call.

**Extended** | Console | Aliases: `rconsoleerror`, `consoleerr`, `consoleerror`

## Syntax

```luau
rconsoleerr(Text: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Returns

Nothing.

## Behavior

- The line has the label `[ERROR]`, a red color, or both.
- Some executors add a line break at the end, others do not.
- Potassium has only the name `rconsoleerror`.

## Errors

None for a string. It never raises the text as an error.

## Example

```luau
local Success, Problem = pcall(readfile, "missing.txt")

if not Success then
    rconsolecreate()
    rconsoleerr(`{Problem}\n`)
end

print("still running") --> still running
```

## Notes for executor developers

1. Set the color to `FOREGROUND_RED | FOREGROUND_INTENSITY`.
2. Write the label and the text to the same handle as `rconsoleprint`.
3. Set the old color again and return 0.

Common mistakes:

- The function is an alias of `error`, so it stops the script.
- The text goes to `stderr`, but only `stdout` was opened again after `AllocConsole`.

> [!NOTE]
> A script cannot read the console. With `Prompt = true`, finalUNC prints a random code, and you choose the code that you see. Without your answer, the function has no result, because an empty function looks the same to a script.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can read the text | Core | the error message is in the console window, and you choose the code that it contains | Open CONOUT$ again for stderr too after AllocConsole. Many versions do this only for stdout, so errors never appear |
| works while the console is closed | Core | the call raises no error, returns nothing, and the script continues | This function reports an error but must not raise one. Do not use luaL_error or an alias of error, and buffer the line until the window opens |
| works while the console is open | Core | the call raises no error, returns nothing, and the console stays open | Write to the console and return 0. An alias of error stops the script at this line |
| accepts an empty string | Strict | the call raises no error for an empty string and returns nothing | Accept a text of length 0 and print only the label. An empty message is not a mistake of the script |
<!-- checks:end -->

## See also

- [rconsolewarn](rconsolewarn.md): a warning
- [rconsoleinfo](rconsoleinfo.md): an information line
- [rconsoleprint](rconsoleprint.md): text without a label
