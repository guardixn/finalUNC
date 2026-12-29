# getclipboard

Returns the text on the clipboard of the computer. Scripts use it to import settings that the user copied.

**Extended** | Miscellaneous | Aliases: `fromclipboard`, `get_clipboard`

> [!WARNING]
> The text is private. It can be a password. Do not save it or send it. Many executors leave this function out for this reason.

## Syntax

```luau
getclipboard(): string?
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string?` | The text. It is nil or an empty string when the clipboard has no text. |

## Behavior

- The result is the newest text, also when another program copied it.
- An executor can limit the function to text that a script copied, to protect the user.
- A line break can come back as CR LF, because Windows programs use it.

## Errors

No document defines an error.

## Example

```luau
setclipboard("walkspeed=20")
task.wait(0.1)

local Key, Value = string.match(getclipboard() or "", "^(%w+)=(%d+)$")

print(Key, Value) --> walkspeed 20
```

## Notes for executor developers

1. Call `OpenClipboard`, then `GetClipboardData(CF_UNICODETEXT)` and `GlobalLock`.
2. Ask `WideCharToMultiByte(CP_UTF8, ...)` for the needed size, then convert.
3. Call `GlobalUnlock` and `CloseClipboard`. Do not free the memory, because Windows owns it.
4. Push one value, also when there is no text. A function that returns nothing breaks `tostring(getclipboard())`.

Ask the user before a script reads the clipboard, or keep the function off by default.

The checks read the old text only to put it back, and the report never shows it. They are skipped when the clipboard has no text, because they could not restore an image. Text with a format, such as bold text, comes back as plain text.

To find a private variable in place of the clipboard, one check also presses Control and V in a hidden TextBox of Roblox and compares the text. It needs [keypress](../Input/keypress.md), [keyrelease](../Input/keyrelease.md), [isrbxactive](../Input/isrbxactive.md) and the focus on the Roblox window. Without them, that check is skipped.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the text on the clipboard | Core | two texts from setclipboard come back, and Control and V in a TextBox of Roblox gives the same text | Call OpenClipboard and GetClipboardData(CF_UNICODETEXT) for each call, then CloseClipboard. Do not return a stored copy of an old text. Return nil when the clipboard has no text |
| reads letters of all languages | Strict | accented, Cyrillic and Chinese letters and an emoji come back as the same UTF-8 bytes | Read CF_UNICODETEXT and convert it with WideCharToMultiByte(CP_UTF8). CF_TEXT replaces letters that the code page of Windows does not have |
| reads tabs and line breaks | Strict | a text with a tab and a line break comes back, also when the line break is CR LF | Return the text from GlobalLock without a filter for control characters |
| reads a large text | Strict | a text of 100000 bytes comes back complete | Ask WideCharToMultiByte for the needed size first, and allocate that size. A buffer with a fixed size cuts the text |
<!-- checks:end -->

## See also

- [setclipboard](setclipboard.md)
