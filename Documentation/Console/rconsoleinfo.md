# rconsoleinfo

Writes an information line to the console window, with a label or a color that sets it apart from normal text.

**Extended** | Console | Alias: `consoleinfo`

## Syntax

```luau
rconsoleinfo(Text: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text. Some executors also take other values and convert them with `tostring`. |

## Returns

Nothing.

## Behavior

- The label differs: `[INFO]` in Volt and Lynx, only a color in Real.
- Some executors add a line break at the end, others do not.
- The call works while the console is closed.

## Errors

None for a string. Another type can raise an error.

## Example

```luau
rconsolecreate()
rconsoleinfo("Settings loaded\n") -- [INFO] Settings loaded
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can read the text | Core | the information line is in the console window, and you choose the code that it contains | Use the same output handle as rconsoleprint. A handle of your own stays closed after the console opens for the second time |
| works while the console is closed | Core | the call raises no error, returns nothing, and the script continues | Send the line through the same buffer as rconsoleprint, so that it waits for the window. Do not raise an error when there is no window |
| works while the console is open | Core | the call raises no error, returns nothing, and the console stays open | Write the label and the text as two separate writes, then return 0. Do not join them into a printf format |
| accepts an empty string | Strict | the call raises no error for an empty string and returns nothing | Write only the label when the text is empty. Do not index the first character before you check the length |
<!-- checks:end -->

## See also

- [rconsoleprint](rconsoleprint.md): text without a label
- [rconsolewarn](rconsolewarn.md): a warning
- [rconsoleerr](rconsoleerr.md): an error message
