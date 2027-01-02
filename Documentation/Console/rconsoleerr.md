# rconsoleerr

Writes an error message to the console window. It only reports: your script continues after the call.

**Standard** | [Console](../README.md#console) | Also named `rconsoleerror`, `consoleerr`, `consoleerror`

## Syntax

```luau
rconsoleerr(Text: string): ()
```

## Example

```luau
local Success, Problem = pcall(readfile, "missing.txt")

if not Success then
    rconsolecreate()
    rconsoleerr(`{Problem}\n`)
end

print("still running") --> still running
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Behavior

- The line has the label `[ERROR]`, a red color, or both.
- Some executors add a line break at the end, others do not.
- Potassium has only the name `rconsoleerror`.

## Errors

None for a string. It never raises the text as an error.

## How to build it

1. Set the color to `FOREGROUND_RED | FOREGROUND_INTENSITY`.
2. Write the label and the text to the same handle as `rconsoleprint`.
3. Set the old color again and return 0.

Common mistakes:

- The function is an alias of `error`, so it stops the script.
- The text goes to `stderr`, but only `stdout` was opened again after `AllocConsole`.

> [!NOTE]
> A script cannot read the console, and an empty function looks the same to it. So finalUNC runs the checks, a failure counts, and a pass does not.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoleerr"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>works while the console is closed</summary>

**Expected:** the call raises no error, returns nothing, and the script continues

**How to fix:** This function reports an error but must not raise one. Do not use luaL\_error or an alias of error, and buffer the line until the window opens

</details>
<details>
<summary>works while the console is open</summary>

**Expected:** the call raises no error, returns nothing, and the console stays open

**How to fix:** Write to the console and return 0. An alias of error stops the script at this line

</details>

**Edge cases (1)**

<details>
<summary>accepts an empty string</summary>

**Expected:** the call raises no error for an empty string and returns nothing

**How to fix:** Accept a text of length 0 and print only the label. An empty message is not a mistake of the script

</details>
<!-- checks:end -->

## See also

- [rconsolewarn](rconsolewarn.md): a warning
- [rconsoleinfo](rconsoleinfo.md): an information line
- [rconsoleprint](rconsoleprint.md): text without a label
