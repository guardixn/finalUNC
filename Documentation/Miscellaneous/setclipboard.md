# setclipboard

Puts a text on the clipboard of the computer. Use it for a "copy" button, for example for an invite link or a position.

**Standard** | [Miscellaneous](../README.md#miscellaneous) | Also named `toclipboard`, `syn.write_clipboard`

## Syntax

```luau
setclipboard(Text: string): ()
```

## Example

```luau
local Position = Vector3.new(10, 5, -20)

setclipboard(`Vector3.new({Position.X}, {Position.Y}, {Position.Z})`)
print("Copied") --> Copied
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text to copy. |

## Returns

Nothing. The old Synapse V3 returned `true`.

## Behavior

- The user can paste the text in each program. It replaces the old content.
- The text is UTF-8, so letters of all languages and emojis stay the same.
- Windows ends a text at the first zero byte. Do not copy binary data.
- For a value that is not a string, Volt, Real and Athena copy `tostring(Value)`. UNC and Potassium allow only a string, so an error is also correct.

## Errors

| When | What happens |
| --- | --- |
| `Text` is missing | An error |
| `Text` is a table or another object | An error, or the text of `tostring` |

## How to build it

1. Convert the text with `MultiByteToWideChar(CP_UTF8, ...)`.
2. Call `OpenClipboard`. If another program uses the clipboard, wait a few milliseconds and try again.
3. Call `EmptyClipboard`, then `SetClipboardData(CF_UNICODETEXT, ...)`.
4. Call `CloseClipboard`. If you forget this, no program can copy any more.

> [!WARNING]
> Windows owns the memory after `SetClipboardData` works. Do not call `GlobalFree` then.

`CF_TEXT` loses letters that the code page of Windows does not have.

The checks read the text back with [getclipboard](getclipboard.md), and they restore the old text at the end. Without `getclipboard`, only the first and the last check run, and only if `UserInputService:GetPasteText()` of Roblox gives a text.

Both functions could use a private variable of the executor in place of the clipboard. So the first check asks somebody else:

1. finalUNC calls `UserInputService:GetPasteText()`, which needs a thread with identity 8. The same text is enough as a proof.
2. If not, it presses Control and V in two hidden TextBoxes. The one with `TextEditable = false` must stay empty, and the other one must get the text. Roblox must also fire `InputBegan` for both keys. This needs [keypress](../Input/keypress.md), [keyrelease](../Input/keyrelease.md), [isrbxactive](../Input/isrbxactive.md) and the focus on the Roblox window.

If neither confirms the text, the check is skipped. It fails if the paste gives another text.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setclipboard"}}
```

**Core checks (1)**

<details>
<summary>puts the text on the clipboard</summary>

**Expected:** getclipboard gives two texts back, and Roblox reads the second one too, through UserInputService:GetPasteText or a paste into a TextBox

**How to fix:** Call OpenClipboard, EmptyClipboard, SetClipboardData and CloseClipboard for each call. Without CloseClipboard, the next copy in every program fails. Try OpenClipboard again when another program holds the clipboard

</details>

**Edge cases (4)**

<details>
<summary>keeps letters of all languages</summary>

**Expected:** accented, Cyrillic and Chinese letters and an emoji do not change

**How to fix:** Convert the UTF-8 text with MultiByteToWideChar(CP\_UTF8) and store it as CF\_UNICODETEXT. CF\_TEXT uses the code page of Windows and loses these letters

</details>
<details>
<summary>keeps tabs and line breaks</summary>

**Expected:** a text with a tab and a line break comes back, also when the line break is CR LF

**How to fix:** Copy the whole text with its length. Do not remove control characters

</details>
<details>
<summary>copies a large text</summary>

**Expected:** a text of 100000 bytes comes back complete

**How to fix:** Allocate the memory with GlobalAlloc for the full UTF-16 length plus a zero character. A buffer with a fixed size cuts the text

</details>
<details>
<summary>handles a number</summary>

**Expected:** a number raises an error, or its digits are on the clipboard

**How to fix:** Use luaL\_checklstring to accept numbers, or luaL\_tolstring to accept each value. Do not leave the clipboard empty without an error

</details>
<!-- checks:end -->

## See also

- [getclipboard](getclipboard.md) reads the text
- [setrbxclipboard](setrbxclipboard.md) copies a model for Roblox Studio
