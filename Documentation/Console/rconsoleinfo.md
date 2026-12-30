# rconsoleinfo

Writes an information line to the console window, with a label or a color that sets it apart from normal text.

**Extended** | [Console](../README.md#console) | Also named `consoleinfo`

## Syntax

```luau
rconsoleinfo(Text: string): ()
```

## Example

```luau
rconsolecreate()
rconsoleinfo("Settings loaded\n") -- [INFO] Settings loaded
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Behavior

- The label differs: `[INFO]` in Volt and Lynx, only a color in Real.
- Some executors add a line break at the end, others do not.
- The call works while the console is closed.

## Errors

None for a string. Another type can raise an error.

## How to build it

1. Build the label and the text as one string, or write them one after the other under the same lock.
2. Send it through the same buffer and the same handle as `rconsoleprint`.
3. Set the old text color again after the line.

Common mistakes:

- The function is an alias of `print`. The game can read that text with `LogService`.
- The text is the format of `printf`. A `%s` in the text then closes the game.

> [!NOTE]
> A script cannot read the console. With `Prompt = true`, finalUNC prints a random code, and you choose the code that you see. Without your answer, the function has no result, because an empty function looks the same to a script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsoleinfo"}}
```

**Core checks (3)**

<details>
<summary>you can read the text</summary>

**Expected:** the information line is in the console window, and you choose the code that it contains

**How to fix:** Use the same output handle as rconsoleprint. A handle of your own stays closed after the console opens for the second time

</details>
<details>
<summary>works while the console is closed</summary>

**Expected:** the call raises no error, returns nothing, and the script continues

**How to fix:** Send the line through the same buffer as rconsoleprint, so that it waits for the window. Do not raise an error when there is no window

</details>
<details>
<summary>works while the console is open</summary>

**Expected:** the call raises no error, returns nothing, and the console stays open

**How to fix:** Write the label and the text as two separate writes, then return 0. Do not join them into a printf format

</details>

**Edge cases (1)**

<details>
<summary>accepts an empty string</summary>

**Expected:** the call raises no error for an empty string and returns nothing

**How to fix:** Write only the label when the text is empty. Do not index the first character before you check the length

</details>
<!-- checks:end -->

## See also

- [rconsoleprint](rconsoleprint.md): text without a label
- [rconsolewarn](rconsolewarn.md): a warning
- [rconsoleerr](rconsoleerr.md): an error message
