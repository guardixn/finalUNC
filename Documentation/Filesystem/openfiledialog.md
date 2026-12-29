# openfiledialog

Shows the window of the system to open a file and returns the file that the user chose. It is the only way for a script to get a file from outside of the workspace, because the user decides.

**Optional** | Filesystem

## Syntax

```luau
openfiledialog(Options: any?): any?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `any?` | Real, Lynx and Kawaii read `title`, `defaultPath` and `extensionFilter` from a table. Athena takes the filters and then the title |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `File` | `any?` | An object for the file, or an array with paths in Athena. After Cancel it is `nil` or an empty table |

## Behavior

- The call waits until the user closes the window. Only the calling thread should wait.
- The object of Real, Lynx and Kawaii has `GetName()` and `IsFile()`. Lynx and Kawaii also have `Read()` and more.
- Kawaii runs on Android and shows the file picker of Android. The others show the Windows dialog.
- A path from Athena is a full path on the PC. `readfile` does not accept it.
- [`openfilesdialog`](openfilesdialog.md) is the same for several files. `savefiledialog` asks for a place to save, and some executors write the file at once.

## Errors

| When | What happens |
| --- | --- |
| The user clicks Cancel | No error. The result is `nil` or an empty table |
| The system cannot show the window | An error in Real |

## Example

```luau
local File = openfiledialog({
    title = "Choose a config",
    extensionFilter = {"json", "txt"}
})

if File then
    warn("the user chose a file")
end

print("done") -- done
```

## Notes for executor developers

On Windows:

1. Start a worker thread and call `CoInitializeEx` with `COINIT_APARTMENTTHREADED` on it.
2. Show an `IFileOpenDialog` there, and yield the Luau thread.
3. After Cancel, `Show` returns `HRESULT_FROM_WIN32(ERROR_CANCELLED)`. Resume the script with `nil`.
4. For a choice, read the path with `GetDisplayName(SIGDN_FILESYSPATH)` and resume the script on the scheduler.

> [!WARNING]
> If you show the window on the thread of the game, the game freezes until the user is done, and the server can drop the connection.

> [!NOTE]
> The checks are off by default, because they need your clicks. Set `Prompt = true` in `shared.finalUNC` to run them. finalUNC never reads, changes or shows what you choose.

finalUNC does not test `savefiledialog`. One wrong click would write a file outside of the workspace.

## What finalUNC checks

A check counts only if the Roblox window lost the focus during the call, because only a real window takes it. Click into the game before you start.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| Cancel gives nothing | Core | the call waits for the user, and a click on Cancel gives nil or an empty table | On Windows, show IFileOpenDialog and wait for it. Show returns HRESULT_FROM_WIN32(ERROR_CANCELLED) after Cancel: return nil then, and do not raise an error |
| a chosen file gives a result | Core | after you choose a file, the result is not nil and not an empty table | Read the path with GetResult and GetDisplayName(SIGDN_FILESYSPATH) after Show returns S_OK, and give the script an object or the path |
| the game continues while the window is open | Strict | only the calling thread waits, and at least 5 frames run in one second | Call Show on a worker thread that called CoInitializeEx with COINIT_APARTMENTTHREADED. Yield the Luau thread and resume it on the scheduler with the result |
<!-- checks:end -->

## See also

- [`openfilesdialog`](openfilesdialog.md): asks for several files
- [`openfolderdialog`](openfolderdialog.md): asks for a folder
- [`messagebox`](../Interface/messagebox.md): asks a question with buttons
- [`readfile`](readfile.md): reads files of the workspace without a question
