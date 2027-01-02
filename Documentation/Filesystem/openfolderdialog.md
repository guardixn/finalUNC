# openfolderdialog

Shows the window of the system to choose a folder and returns the folder that the user chose.

**Standard** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
openfolderdialog(Options: any?): any?
```

## Example

```luau
local Folder = openfolderdialog({
    title = "Choose a folder"
})

if Folder then
    warn("the user chose a folder")
end

print("done") -- done
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `any?` | Real, Lynx and Kawaii read `title` and `defaultPath` from a table. Athena takes only the title as a string |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Folder` | `any?` | An object for the folder, or its path in Athena. After Cancel it is `nil` |

## Behavior

- The call waits until the user closes the window. Only the calling thread should wait.
- The object of Real has `GetName()` and `IsFolder()`. Lynx and Kawaii also have `List()` and `MakeFolder()`.
- A path from Athena is a full path on the PC. `listfiles` does not accept it.

## Errors

| When | What happens |
| --- | --- |
| The user clicks Cancel | No error. The result is `nil`. finalUNC also accepts an empty table |
| The system cannot show the window | An error in Real |

## How to build it

On Windows, use the code of `openfiledialog` with two more flags: `FOS_PICKFOLDERS` shows folders, and `FOS_FORCEFILESYSTEM` refuses places without a path, such as This PC.

On macOS, set `canChooseDirectories` of the `NSOpenPanel` to true and `canChooseFiles` to false.

> [!TIP]
> On Windows, read the flags with `GetOptions` and add yours before `SetOptions`. If you set only your own, you lose the defaults of the window.

> [!NOTE]
> The checks are off by default, because they need your clicks. Set `Prompt = true` in `shared.finalUNC` to run them. finalUNC never reads, changes or shows what you choose.

## What finalUNC checks

A check counts only if the Roblox window lost the focus during the call, because only a real window takes it. Click into the game before you start.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"openfolderdialog"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>Cancel gives nothing</summary>

**Expected:** the call waits for the user, and a click on Cancel gives nil or an empty table

**How to fix:** On Windows, show IFileOpenDialog with FOS\_PICKFOLDERS and wait for it. After Cancel, return nil and do not raise an error. On macOS, show NSOpenPanel with canChooseDirectories and return nil when its result is NSModalResponseCancel

</details>
<details>
<summary>a chosen folder gives a result</summary>

**Expected:** after you choose a folder, the result is not nil and not an empty table

**How to fix:** Set FOS\_PICKFOLDERS and FOS\_FORCEFILESYSTEM with SetOptions before Show. Without the second flag, the user can choose a place without a path, such as This PC. On macOS, set canChooseDirectories to true and canChooseFiles to false

</details>

**Edge cases (1)**

<details>
<summary>the game continues while the window is open</summary>

**Expected:** only the calling thread waits, and at least 5 frames run in one second

**How to fix:** Run the window on its own thread, not on the thread that draws the game. Yield the Luau thread and resume it on the scheduler with the result. On macOS, open the panel on the main thread with beginWithCompletionHandler, because runModal stops the game

</details>
<!-- checks:end -->

## See also

- [`openfiledialog`](openfiledialog.md): asks for a file
- [`messagebox`](../Interface/messagebox.md): asks a question with buttons
- [`listfiles`](listfiles.md): lists folders of the workspace without a question
