# messagebox

Shows a Windows message box and waits for a click. It returns the number of the button. Scripts use it for a yes or no question before a step that cannot be undone.

**Standard** | Interface | Alias: `messageboxasync`

## Syntax

```luau
messagebox(Text: string, Caption: string, Flags: number): number
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text in the box |
| `Caption` | `string` | The title of the box |
| `Flags` | `number` | The buttons plus the icon, see the table below |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Button` | `number` | The number of the button that the user clicked |

## Behavior

- Only the calling thread waits. The game continues while the box is open.
- `Flags` is one number for the buttons plus one number for the icon, as in the Windows function `MessageBox`.
- The Esc key counts as Cancel. In a box with only OK, it counts as OK.
- Windows refuses flags that do not exist and gives 0 without a window.

### Flags and results

| Buttons | Flag | Results |
| --- | --- | --- |
| OK | 0 | 1 |
| OK, Cancel | 1 | 1, 2 |
| Abort, Retry, Ignore | 2 | 3, 4, 5 |
| Yes, No, Cancel | 3 | 6, 7, 2 |
| Yes, No | 4 | 6, 7 |
| Retry, Cancel | 5 | 4, 2 |
| Cancel, Try Again, Continue | 6 | 2, 10, 11 |

| Icon | Flag |
| --- | --- |
| Error | 16 |
| Question | 32 |
| Warning | 48 |
| Information | 64 |

## Errors

None. Windows reports a failure with the result 0. An executor that checks the flags itself can raise an error.

## Example

```luau
local Result = messagebox("Delete the settings?", "My script", 4 + 32)

if Result == 6 then
    print("the user clicked Yes")
end
```

## Notes for executor developers

1. Keep the Luau thread in the registry and return `lua_yield`.
2. Call `MessageBoxW` on a worker thread, with NULL as the owner and with UTF-16 texts.
3. Give the result to the scheduler. Check that the Luau thread still exists, then resume it with `lua_pushinteger`.

Common mistakes:

- `MessageBoxW` runs on the thread of the scheduler, so the game stops until the click.
- The Roblox window is the owner of the box. It then takes no input.
- The result is changed. Try Again is 10 and Continue is 11, but the UNC page has 4 and 5 in its example.

> [!NOTE]
> Each check opens a box, so all of them run only with `Prompt = true`. Click the button that the text names. finalUNC picks it at random, so a fixed result fails. Without a click in 60 seconds, the check is skipped and the box stays open until you close it.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the number of the button | Core | in a box with Yes and No, a click on Yes gives 6 and a click on No gives 7. finalUNC asks in random order | Return the ID that MessageBoxW gives. IDYES is 6 and IDNO is 7. Do not number the buttons from left to right |
| Try Again gives 10 and Continue gives 11 | Strict | a box with Cancel, Try Again and Continue gives the number of Windows for one of the last two | Do not use a result table of your own. IDTRYAGAIN is 10 and IDCONTINUE is 11, while 4 is the older IDRETRY |
| text and title are in the right place | Strict | the first argument is the text in the box and the second is the title, so you know if the text names the correct title | MessageBoxW takes the window, the text, the caption and the flags. Pass argument 1 as the text and argument 2 as the caption |
| the game continues while the box is open | Core | only the calling thread waits, and at least 5 frames run in one second | Call MessageBoxW on a worker thread, yield the Luau thread with lua_yield, and resume it on the scheduler with the result |
| flags that Windows refuses give 0 | Strict | button style 15 does not exist, so Windows opens no window and the result is 0 | Pass Flags to MessageBoxW without a change and push its int result with lua_pushinteger. Do not replace a result of 0 with nil or 1 |
<!-- checks:end -->

## See also

- [MessageBox.new](MessageBox.new.md): a box with your own buttons
- [rconsoleinput](../Console/rconsoleinput.md): a question in the console
