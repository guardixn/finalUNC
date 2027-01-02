# setrbxclipboard

Puts a Roblox model on the clipboard, so that the user can paste it in Roblox Studio. Explorer tools use it for their "copy" command.

**Standard** | [Miscellaneous](../README.md#miscellaneous) | Also named `set_rbx_clipboard`

## Syntax

```luau
setrbxclipboard(Data: string): ()
```

## Example

```luau
local Model = [[
<roblox version="4">
    <Item class="Folder" referent="RBX0">
        <Properties><string name="Name">From the game</string></Properties>
    </Item>
</roblox>
]]

setrbxclipboard(Model)
print("Press Ctrl+V in Roblox Studio") --> Press Ctrl+V in Roblox Studio
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The content of an `rbxm` or `rbxmx` file. |

## Returns

Nothing. One copy of the Potassium docs shows a boolean.

## Behavior

The docs do not agree on what the function does:

| Executor | Effect |
| --- | --- |
| Potassium, Madium | Stores the model for Studio |
| Real | Stores the text in the Windows clipboard, in the format of Studio |
| Volt | Stores `tostring(Value)` in its own Studio clipboard. The Windows clipboard does not change |
| Lynx, Opiumware, Solara, Volcano | Another name for [setclipboard](setclipboard.md) |
| Athena | Nothing. The name exists only so that scripts do not stop with an error |

## Errors

Real needs a string. It gives no sign when the write fails.

## How to build it

1. Copy a part in Studio, and list the clipboard formats with `EnumClipboardFormats` and `GetClipboardFormatName`. This shows the format name of the current version.
2. Register the same name with `RegisterClipboardFormat`.
3. Store the bytes of the file with `SetClipboardData`. An `rbxm` file has zero bytes, so use its length.

> [!NOTE]
> No function reads the Studio clipboard. finalUNC finds a call that fails, but it shows a good result as skipped, because only a paste in Studio proves it.

The check runs only when [getclipboard](getclipboard.md) or `UserInputService:GetPasteText()` finds a text, and it puts this text back. If you copied something in Studio, the clipboard has no text, and the check is skipped.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setrbxclipboard"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (1)**

<details>
<summary>accepts a model</summary>

**Expected:** the text of an rbxmx file with one Folder raises no error, and the result is nothing or true

**How to fix:** Register the clipboard format of Roblox Studio with RegisterClipboardFormat, then store the bytes with SetClipboardData. A normal text (CF\_UNICODETEXT) is not a model for Studio

</details>
<!-- checks:end -->

## See also

- [setclipboard](setclipboard.md) copies text
