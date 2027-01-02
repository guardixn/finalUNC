# openfilesdialog

Shows the window of the system to open files and returns all files that the user chose. It is [`openfiledialog`](openfiledialog.md) for more than one file.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
openfilesdialog(Options: any?): {any}?
```

## Example

```luau
local Files = openfilesdialog({
    title = "Choose your configs",
    extensionFilter = {"json", "txt"}
})

for _ in Files or {} do
    warn("the user chose a file")
end

print("done") -- done
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `any?` | Real, Lynx and Madium read `title`, `defaultPath` and `extensionFilter` from a table. Athena takes the filters and then the title |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Files` | `{any}?` | One entry for each file: an object on Real, Lynx and Madium, a full path on Athena. After Cancel it is `nil`, or an empty table on Athena |

## Behavior

- The call waits until the user closes the window. Only the calling thread should wait.
- One file gives an array with one entry.
- The objects are the same as those of `openfiledialog`.
- A path from Athena is a full path on the PC. `readfile` does not accept it.

## Errors

| When | What happens |
| --- | --- |
| The user clicks Cancel | No error. The result is `nil` or an empty table |
| The system cannot show the window | An error in Real |

## How to build it

Use the code of `openfiledialog` with these changes:

1. Add `FOS_ALLOWMULTISELECT` to the flags. Read the old flags with `GetOptions` first.
2. After `Show`, call `GetResults` and read each file with `GetItemAt`. `GetResult` works for one file only.
3. Return an array also for one file.

On macOS, set `allowsMultipleSelection` of the `NSOpenPanel` and read `URLs`. The user holds Command to choose more than one file, not Ctrl.

> [!NOTE]
> The checks are off by default, because they need your clicks. Set `Prompt = true` in `shared.finalUNC` to run them. finalUNC never reads, changes or shows what you choose.

## What finalUNC checks

A check counts only if the Roblox window lost the focus during the call, because only a real window takes it. Click into the game before you start.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"openfilesdialog"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>Cancel gives nothing</summary>

**Expected:** the call waits for the user, and a click on Cancel gives nil or an empty table

**How to fix:** On Windows, show IFileOpenDialog with FOS\_ALLOWMULTISELECT and wait for it. After Cancel, return nil and do not raise an error. On macOS, show NSOpenPanel with allowsMultipleSelection and return nil when its result is NSModalResponseCancel

</details>
<details>
<summary>chosen files give a list</summary>

**Expected:** after you choose two files, the result is an array with one entry for each file. One file gives an array too

**How to fix:** Read the files with GetResults and IShellItemArray::GetItemAt, not with GetResult. Return an array also for one file, so that a script can always loop over it. On macOS, read URLs of the panel, not URL

</details>

**Edge cases (1)**

<details>
<summary>the game continues while the window is open</summary>

**Expected:** only the calling thread waits, and at least 5 frames run in one second

**How to fix:** Call Show on a worker thread that called CoInitializeEx with COINIT\_APARTMENTTHREADED. Yield the Luau thread and resume it on the scheduler with the result. On macOS, open the panel on the main thread with beginWithCompletionHandler, because runModal stops the game

</details>
<!-- checks:end -->

## See also

- [`openfiledialog`](openfiledialog.md): asks for one file
- [`openfolderdialog`](openfolderdialog.md): asks for a folder
