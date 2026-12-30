# rconsolesettitle

Changes the title of the console window, so that the user knows which script wrote the text.

**Standard** | [Console](../README.md#console) | Also named `rconsolename`, `consolesettitle`, `consolename`

## Syntax

```luau
rconsolesettitle(Title: string): ()
```

## Example

```luau
rconsolesettitle("My script")
rconsolecreate() -- a window with the title My script

task.wait(3)
rconsoledestroy()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Title` | `string` | The new title |

## Behavior

- You can set the title before the console opens.
- The title stays after `rconsoledestroy`, so the next window has it too.
- In Volcano, `rconsolecreate` takes a title and replaces yours with its default title. This check fails there, because UNC sets the title before the window opens.
- The text in the console does not change.

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"rconsolesettitle"}}
```

**Core checks (3)**

<details>
<summary>you can read the title</summary>

**Expected:** you choose the title of the console window. It was set before rconsolecreate

**How to fix:** Set the saved title after AllocConsole. Use the console window from GetConsoleWindow, not the window of Roblox

</details>
<details>
<summary>works while the console is closed</summary>

**Expected:** the call raises no error and returns nothing before the console exists

**How to fix:** Save the title in your module and apply it after AllocConsole. SetConsoleTitle fails without a console, and then the title is lost

</details>
<details>
<summary>works while the console is open</summary>

**Expected:** the call raises no error, returns nothing, and the console stays open

**How to fix:** Call SetConsoleTitleW on the open console and return 0. Do not create the window again to show a new title

</details>
<!-- checks:end -->

## See also

- [rconsolecreate](rconsolecreate.md): opens the window
- [rconsoleprint](rconsoleprint.md): writes text
