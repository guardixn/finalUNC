# savefiledialog

Shows the window of the system to save a file and returns the place that the user chose.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
savefiledialog(Options: any?): any?
```

## Example

```luau
local File = savefiledialog({
    title = "Where should the settings go?"
})

if File then
    warn("the user chose a place")
end

print("done") -- done
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `any?` | A table with `title` and `defaultPath`, or only the title as a string. Executors differ here |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `File` | `any?` | An object for the file, or its path. After Cancel it is `nil` |

## Behavior

- The call waits until the user closes the window. Only the calling thread should wait.
- Some executors take the content too and write the file at once.
- Cancel writes nothing.

## Errors

| When | What happens |
| --- | --- |
| The user clicks Cancel | No error. The result is `nil`. finalUNC also accepts an empty table |

## How to build it

On Windows, use the code of [`openfiledialog`](openfiledialog.md) with `IFileSaveDialog` and `CLSID_FileSaveDialog`. The window asks before it replaces a file (`FOS_OVERWRITEPROMPT` is a default, so do not remove it).

On macOS, use `NSSavePanel` in the same way as `NSOpenPanel`. It also asks before it replaces a file.

> [!WARNING]
> The user can choose any folder of the PC. Write only the data that the script gives you, only to the chosen path, and refuse program files such as `.exe` and `.bat`, as `writefile` does.

> [!NOTE]
> The checks are off by default, because they need your clicks. Set `Prompt = true` in `shared.finalUNC` to run them. finalUNC only asks you to click Cancel, so it never writes a file outside of the workspace.

## What finalUNC checks

A check counts only if the Roblox window lost the focus during the call, because only a real window takes it. Click into the game before you start.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"savefiledialog"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (1)**

<details>
<summary>Cancel gives nothing</summary>

**Expected:** the call waits for the user, and a click on Cancel gives nil or an empty table

**How to fix:** On Windows, show IFileSaveDialog and wait for it. Show returns HRESULT\_FROM\_WIN32(ERROR\_CANCELLED) after Cancel: return nil then, write no file, and do not raise an error. On macOS, show NSSavePanel and return nil when its result is NSModalResponseCancel

</details>

**Edge cases (1)**

<details>
<summary>the game continues while the window is open</summary>

**Expected:** only the calling thread waits, and at least 5 frames run in one second

**How to fix:** Call Show on a worker thread that called CoInitializeEx with COINIT\_APARTMENTTHREADED. Yield the Luau thread and resume it on the scheduler with the result. On macOS, open the panel on the main thread with beginWithCompletionHandler, because runModal stops the game

</details>
<!-- checks:end -->

## See also

- [`openfiledialog`](openfiledialog.md): asks for a file to open
- [`openfolderdialog`](openfolderdialog.md): asks for a folder
- [`writefile`](writefile.md): writes a file in the workspace without a window
