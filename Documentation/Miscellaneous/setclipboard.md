# setclipboard

Puts a text on the clipboard of the computer. Use it for a "copy" button, for example for an invite link or a position.

**Standard** | Miscellaneous | Aliases: `toclipboard`, `syn.write_clipboard`

## Syntax

```luau
setclipboard(Text: string): ()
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

## Example

```luau
local Position = Vector3.new(10, 5, -20)

setclipboard(`Vector3.new({Position.X}, {Position.Y}, {Position.Z})`)
print("Copied") --> Copied
```

## Notes for executor developers

1. Convert the text with `MultiByteToWideChar(CP_UTF8, ...)`.
2. Call `OpenClipboard`. If another program uses the clipboard, wait a few milliseconds and try again.
3. Call `EmptyClipboard`, then `SetClipboardData(CF_UNICODETEXT, ...)`.
4. Call `CloseClipboard`. If you forget this, no program can copy any more.

> [!WARNING]
> Windows owns the memory after `SetClipboardData` works. Do not call `GlobalFree` then.

`CF_TEXT` loses letters that the code page of Windows does not have.

The checks need [getclipboard](getclipboard.md), because nothing else can read the text back and restore the old one. To find a private variable in place of the clipboard, one check also presses Control and V in a hidden TextBox of Roblox and compares the text. It needs [keypress](../Input/keypress.md), [keyrelease](../Input/keyrelease.md), [isrbxactive](../Input/isrbxactive.md) and the focus on the Roblox window. Without them, that check is skipped.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| puts the text on the clipboard | Core | getclipboard gives two texts back, and Control and V in a TextBox of Roblox gives the same text | Call OpenClipboard, EmptyClipboard, SetClipboardData and CloseClipboard for each call. Without CloseClipboard, the next copy in every program fails. Try OpenClipboard again when another program holds the clipboard |
| keeps letters of all languages | Strict | accented, Cyrillic and Chinese letters and an emoji do not change | Convert the UTF-8 text with MultiByteToWideChar(CP_UTF8) and store it as CF_UNICODETEXT. CF_TEXT uses the code page of Windows and loses these letters |
| keeps tabs and line breaks | Strict | a text with a tab and a line break comes back, also when the line break is CR LF | Copy the whole text with its length. Do not remove control characters |
| copies a large text | Strict | a text of 100000 bytes comes back complete | Allocate the memory with GlobalAlloc for the full UTF-16 length plus a zero character. A buffer with a fixed size cuts the text |
| handles a number | Strict | a number raises an error, or its digits are on the clipboard | Use luaL_checklstring to accept numbers, or luaL_tolstring to accept each value. Do not leave the clipboard empty without an error |
<!-- checks:end -->

## See also

- [getclipboard](getclipboard.md) reads the text
- [setrbxclipboard](setrbxclipboard.md) copies a model for Roblox Studio
