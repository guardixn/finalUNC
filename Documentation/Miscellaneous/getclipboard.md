# getclipboard

Returns the text on the clipboard of the computer. Scripts use it to import settings that the user copied.

**Optional** | [Miscellaneous](../README.md#miscellaneous) | Also named `fromclipboard`, `get_clipboard`

> [!WARNING]
> The text is private. It can be a password. Do not save it or send it. Many executors leave this function out for this reason.

## Syntax

```luau
getclipboard(): string?
```

## Example

```luau
setclipboard("walkspeed=20")
task.wait(0.1)

local Key, Value = string.match(getclipboard() or "", "^(%w+)=(%d+)$")

print(Key, Value) --> walkspeed 20
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string?` | The text. It is nil or an empty string when the clipboard has no text. |

## Behavior

- The result is the newest text, also when another program copied it.
- An executor can limit the function to text that a script copied, to protect the user.
- A line break can come back as CR LF, because Windows programs use it.

## How to build it

1. Call `OpenClipboard`, then `GetClipboardData(CF_UNICODETEXT)` and `GlobalLock`.
2. Ask `WideCharToMultiByte(CP_UTF8, ...)` for the needed size, then convert.
3. Call `GlobalUnlock` and `CloseClipboard`. Do not free the memory, because Windows owns it.
4. Push one value, also when there is no text. A function that returns nothing breaks `tostring(getclipboard())`.

Ask the user before a script reads the clipboard, or keep the function off by default.

The checks read the old text only to put it back, and the report never shows it. They are skipped when the clipboard has no text, because they could not restore an image. Text with a format, such as bold text, comes back as plain text.

The first check also asks Roblox for the text, so a private variable in place of the clipboard fails. The page of [setclipboard](setclipboard.md#how-to-build-it) shows how.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getclipboard"}}
```

**Core checks (1)**

<details>
<summary>returns the text on the clipboard</summary>

**Expected:** two texts from setclipboard come back, and Roblox reads the second one too, through UserInputService:GetPasteText or a paste into a TextBox

**How to fix:** Call OpenClipboard and GetClipboardData(CF\_UNICODETEXT) for each call, then CloseClipboard. Do not return a stored copy of an old text. Return nil when the clipboard has no text

</details>

**Edge cases (3)**

<details>
<summary>reads letters of all languages</summary>

**Expected:** accented, Cyrillic and Chinese letters and an emoji come back as the same UTF-8 bytes

**How to fix:** Read CF\_UNICODETEXT and convert it with WideCharToMultiByte(CP\_UTF8). CF\_TEXT replaces letters that the code page of Windows does not have

</details>
<details>
<summary>reads tabs and line breaks</summary>

**Expected:** a text with a tab and a line break comes back, also when the line break is CR LF

**How to fix:** Return the text from GlobalLock without a filter for control characters

</details>
<details>
<summary>reads a large text</summary>

**Expected:** a text of 100000 bytes comes back complete

**How to fix:** Ask WideCharToMultiByte for the needed size first, and allocate that size. A buffer with a fixed size cuts the text

</details>
<!-- checks:end -->

## See also

- [setclipboard](setclipboard.md)
