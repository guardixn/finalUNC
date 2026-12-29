# rconsolesettitle

Changes the title of the console window, so that the user knows which script wrote the text.

**Standard** | Console | Aliases: `rconsolename`, `consolesettitle`, `consolename`

## Syntax

```luau
rconsolesettitle(Title: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Title` | `string` | The new title |

## Returns

Nothing.

## Behavior

- You can set the title before the console opens.
- The title stays after `rconsoledestroy`, so the next window has it too.
- In Volcano, `rconsolecreate` takes a title and replaces yours with its default title. This check fails there, because UNC sets the title before the window opens.
- The text in the console does not change.

## Errors

None for a string.

## Example

```luau
rconsolesettitle("My script")
rconsolecreate() -- a window with the title My script

task.wait(3)
rconsoledestroy()
```

## Notes for executor developers

1. Save the title in your module.
2. If a console exists, convert the title from UTF-8 to UTF-16 and call `SetConsoleTitleW`.
3. Use the saved title again after each `AllocConsole`.

Common mistakes:

- `SetConsoleTitle` fails without a console, and the title is lost.
- The title goes to the window of Roblox.

> [!NOTE]
> A script cannot read the title, so finalUNC cannot set your old title back. With `Prompt = true`, you choose the title that you see. Without your answer, the function has no result.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| you can read the title | Core | you choose the title of the console window. It was set before rconsolecreate | Set the saved title after AllocConsole. Use the console window from GetConsoleWindow, not the window of Roblox |
| works while the console is closed | Core | the call raises no error and returns nothing before the console exists | Save the title in your module and apply it after AllocConsole. SetConsoleTitle fails without a console, and then the title is lost |
| works while the console is open | Core | the call raises no error, returns nothing, and the console stays open | Call SetConsoleTitleW on the open console and return 0. Do not create the window again to show a new title |
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsoleprint](rconsoleprint.md): writes text
