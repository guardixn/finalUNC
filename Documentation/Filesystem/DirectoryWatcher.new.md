# DirectoryWatcher.new

Watches a folder in the workspace and fires a signal when a file in it changes. Use it to load a script again as soon as you save it in an editor.

**Extended** | Filesystem

## Syntax

```luau
DirectoryWatcher.new(Path: string, Recursive: boolean?): DirectoryWatcher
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

## Notes for executor developers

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

These checks count only after Roblox has loaded a file that `writefile` made. See [how finalUNC proves that a file is real](getcustomasset.md#what-finalunc-checks).

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| OnChanged fires for new content | Core | OnChanged fires in less than 4 seconds after a file in the folder gets new content | Pass FILE_NOTIFY_CHANGE_LAST_WRITE and FILE_NOTIFY_CHANGE_SIZE to ReadDirectoryChangesW. Put each event in a queue and fire the signal from the Luau thread, not from the watcher thread |
| other folder does not fire | Core | a change in another folder fires only the watcher of that folder | Open the exact folder with CreateFileW and FILE_FLAG_BACKUP_SEMANTICS. If you watch the whole workspace, compare the folder of each event first |
| fires again for a second change | Strict | a change after the first event fires the signal again | Call ReadDirectoryChangesW again after each result. One call gives only one group of events |
| new file fires | Strict | OnChanged or OnCreated fires after a new file appears in the folder | Pass FILE_NOTIFY_CHANGE_FILE_NAME too, and fire OnCreated (or OnChanged, if there is no OnCreated) for FILE_ACTION_ADDED |
| true as argument 2 watches the inner folders | Strict | with true, a change two levels down fires the signal, if the watcher has the member Recursive | Give the argument to ReadDirectoryChangesW as bWatchSubtree |
| event names the changed file | Strict | if the event has a string as its first argument, it is the path of the changed file | FileNameLength is the size in bytes and the name has no zero at its end. Make the text from FileNameLength / 2 UTF-16 units, change it to UTF-8, and put the watched folder before it |
| old files do not fire | Strict | a new watcher fires nothing for the files that were already in the folder | If you compare two lists of the folder, make the first list inside of DirectoryWatcher.new. Do not start with an empty list |
| callback has the rights of the script | Strict | in the callback checkcaller gives true, and CoreGui is readable if the script can read it | Resume the callback on an executor thread with the identity of the script that connected it. A thread from the pool of the game has the rights of a game script |
| Destroy stops one watcher only | Strict | after Destroy the watcher is silent, and a second watcher on the same folder still fires | Cancel the read with CancelIoEx, close the handle, and drop the events in the queue that belong to this watcher. Do not share one handle between watchers without a count |
<!-- checks:end -->

## See also

- [`listfiles`](listfiles.md): lists the folder once
- [`loadfile`](loadfile.md): loads the changed file again
- [`Signal.new`](../Signals/Signal.new.md): a signal of your own
