# printconsole

Writes a line to the output view in the executor's own interface. This is not the `rconsole` window and not the developer console of Roblox.

**Extended** | Console

## Syntax

```luau
printconsole(Text: string, Red: number?, Green: number?, Blue: number?): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The line to write |
| `Red`, `Green`, `Blue` | `number?` | The color, from 0 to 255 |

## Returns

Nothing.

## Behavior

- The second part of the arguments differs. Synapse X and Solara take Red, Green and Blue from 0 to 255. Lynx takes the kind `"Output"`, `"Info"`, `"Warning"` or `"Error"`.
- Synapse V3 and Solara also accept only the text. In the documentation of Lynx, the kind is not optional.
- Each call writes one line.

## Errors

None for a text with three valid numbers.

## Example

```luau
printconsole("Script loaded", 0, 255, 0) -- a green line in the interface of the executor
```

## Notes for executor developers

1. Read the text with its length.
2. Read three optional numbers from 0 to 255, and use white when they are missing.
3. Send the line to the interface through a queue. Do not wait for the interface.

Common mistakes:

- A missing color raises an error. Scripts that give only the text then stop.
- The function is an alias of `print`, which the game can read with `LogService`.

> [!NOTE]
> A script cannot read the interface of the executor. With `Prompt = true`, finalUNC writes a random code, and you choose the code that you see there. Without your answer, the function has no result.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can read the text | Core | you choose the code that is the last line in the output of your executor | Send the line to the output view of your interface, also when the view is not open. An alias of print writes to the console of Roblox, which is the wrong place |
| writes a text | Core | printconsole with only a text raises no error and returns nothing | Make the color optional, because scripts call it with only a text. Add the line to your output view and return 0 |
| writes a text in color | Strict | printconsole accepts Red, Green and Blue from 0 to 255 after the text, or a kind such as Warning | Read arguments 2 to 4 as whole numbers from 0 to 255. If you use kinds, accept Output, Info, Warning and Error |
<!-- checks:end -->

## See also

- [rconsoleprint](rconsoleprint.md): writes to the console window
