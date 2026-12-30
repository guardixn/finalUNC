# DirectoryWatcher.new

Watches a folder in the workspace and fires a signal when a file in it changes. Use it to load a script again as soon as you save it in an editor.

**Optional** | [Filesystem](../README.md#filesystem)

## Syntax

```luau
DirectoryWatcher.new(Path: string, Recursive: boolean?): DirectoryWatcher
```

## Example

```luau
makefolder("example-Watched")
writefile("example-Watched/a.txt", "1")

local Watcher = DirectoryWatcher.new("example-Watched")
local Fired = false

Watcher.OnChanged:Connect(function()
    Fired = true
end)
task.wait(0.5)
writefile("example-Watched/a.txt", "a longer text")
task.wait(1)
print(Fired) -- true

if Watcher.Destroy then
    Watcher:Destroy()
end

delfolder("example-Watched")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Path` | `string` | The folder to watch. The path starts at the workspace folder |
| `Recursive` | `boolean?` | Also watches inner folders. The default is `true` in Synapse V3. Kawaii has no such argument and never watches them |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Watcher` | `DirectoryWatcher` | An object with the members below |

## Behavior

| Member | Meaning | Executors |
| --- | --- | --- |
| `OnChanged` | Fires for new content. In Kawaii also for new and deleted files | All |
| `OnCreated`, `OnDeleted`, `OnRenamed`, `OnOverflow` | Fire for the other events | Synapse V3 and similar |
| `Path`, `Recursive` | The settings of the watcher | Synapse V3 and similar |
| `Destroy()` | Stops the watcher | Kawaii and some others |

- Files that were already in the folder fire nothing.
- One write can fire more than once, because size and time change separately. Do not count events.
- Changes in other folders fire nothing.
- Some executors give the path of the file to the event, and others give nothing.

## Errors

No source defines the errors. A missing folder usually gives an error.

## How to build it

1. Open the folder with `CreateFileW`, `FILE_LIST_DIRECTORY`, all three share flags and `FILE_FLAG_BACKUP_SEMANTICS`.
2. Call `ReadDirectoryChangesW` in a loop on a worker thread. One call gives only one group of events.
3. Put each event in a queue, and fire the signal from a job of the scheduler, on a thread with the rights of the script.

> [!WARNING]
> If you fire the signal from the worker, two threads use the `lua_State` at the same time, and Roblox crashes at a random time.

> [!NOTE]
> The checks are off by default, because an unproven report says that this function crashes one executor. Set `Crash = true` in `shared.finalUNC` to run them.

- `FileNameLength` is a size in bytes, and the name has no zero at its end.
- Without `FILE_SHARE_DELETE`, nobody can delete the folder while you watch it.
- If you compare lists of the folder instead, make the first list inside of `new`. With an empty first list, each old file looks new.
- In `Destroy`, cancel the read, close the handle and drop the events that still wait. A second call must do nothing.

## What finalUNC checks

These checks count only after finalUNC has proven that the files are on the disk. See [how it proves this](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"DirectoryWatcher.new"}}
```

**Core checks (2)**

<details>
<summary>OnChanged fires for new content</summary>

**Expected:** OnChanged fires in less than 4 seconds after a file in the folder gets new content

**How to fix:** Pass FILE\_NOTIFY\_CHANGE\_LAST\_WRITE and FILE\_NOTIFY\_CHANGE\_SIZE to ReadDirectoryChangesW. Put each event in a queue and fire the signal from the Luau thread, not from the watcher thread

</details>
<details>
<summary>other folder does not fire</summary>

**Expected:** a change in another folder fires only the watcher of that folder

**How to fix:** Open the exact folder with CreateFileW and FILE\_FLAG\_BACKUP\_SEMANTICS. If you watch the whole workspace, compare the folder of each event first

</details>

**Edge cases (7)**

<details>
<summary>fires again for a second change</summary>

**Expected:** a change after the first event fires the signal again

**How to fix:** Call ReadDirectoryChangesW again after each result. One call gives only one group of events

</details>
<details>
<summary>new file fires</summary>

**Expected:** OnChanged or OnCreated fires after a new file appears in the folder

**How to fix:** Pass FILE\_NOTIFY\_CHANGE\_FILE\_NAME too, and fire OnCreated (or OnChanged, if there is no OnCreated) for FILE\_ACTION\_ADDED

</details>
<details>
<summary>true as argument 2 watches the inner folders</summary>

**Expected:** with true, a change two levels down fires the signal, if the watcher has the member Recursive

**How to fix:** Give the argument to ReadDirectoryChangesW as bWatchSubtree

</details>
<details>
<summary>event names the changed file</summary>

**Expected:** if the event has a string as its first argument, it is the path of the changed file

**How to fix:** FileNameLength is the size in bytes and the name has no zero at its end. Make the text from FileNameLength / 2 UTF-16 units, change it to UTF-8, and put the watched folder before it

</details>
<details>
<summary>old files do not fire</summary>

**Expected:** a new watcher fires nothing for the files that were already in the folder

**How to fix:** If you compare two lists of the folder, make the first list inside of DirectoryWatcher.new. Do not start with an empty list

</details>
<details>
<summary>callback has the rights of the script</summary>

**Expected:** in the callback checkcaller gives true, and Instance:GetDebugId() works if the script can call it

**How to fix:** Resume the callback on an executor thread with the identity of the script that connected it. A thread from the pool of the game has the rights of a game script

</details>
<details>
<summary>Destroy stops one watcher only</summary>

**Expected:** after Destroy the watcher is silent, and a second watcher on the same folder still fires

**How to fix:** Cancel the read with CancelIoEx, close the handle, and drop the events in the queue that belong to this watcher. Do not share one handle between watchers without a count

</details>
<!-- checks:end -->

## See also

- [`listfiles`](listfiles.md): lists the folder once
- [`loadfile`](loadfile.md): loads the changed file again
- [`Signal.new`](../Signals/Signal.new.md): a signal of your own
