# getrunningscripts

Returns the scripts that run now. A script that waits, for example in `task.wait`, counts as running.

**Standard** | Scripts

## Syntax

```luau
getrunningscripts(): {BaseScript | ModuleScript}
```

## Parameters

This function has no parameters.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Scripts` | `{BaseScript \| ModuleScript}` | An array with each running script once |

## Behavior

- A script is in the list if a live thread belongs to it.
- A script without code and a disabled script that never ran are not in the list.
- A script that sets its global `script` to nil stays in the list.
- Instances of the class `CoreScript` are not in the list.
- Scripts in an `Actor` with its own Luau state are not in the list of the main state.
- Executors differ for a script that ended but still has connections, and for a module that returned. finalUNC does not check these two.

## Errors

`getrunningscripts` raises no errors.

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(table.find(getrunningscripts(), Animate) ~= nil) -- true
print(table.find(getrunningscripts(), Instance.new("LocalScript")) ~= nil) -- false
```

## Notes for executor developers

1. Walk the threads of the global state of the caller.
2. Read the weak script reference in the data behind `lua_State.userdata`, and lock it.
3. Skip dead threads and the class `CoreScript`.
4. Collect the scripts in a set, because one script can own many threads.

> [!WARNING]
> `Enabled` says nothing about running. A new `LocalScript` is enabled, but it has no code and no thread.

- Do not read `script` from the globals of the thread. Game code can change this value to hide.
- Do not ask for a thread with the status `running`. A script that waits has the status `suspended`.

## What finalUNC checks

The finalUNC lobby has an enabled script whose code ended, without a thread and without a connection. A function that only looks at `Enabled` and at the parent lists it, and one that reads the threads does not. Outside of the finalUNC lobby, a passed check of this function does not count.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| lists a script that waits | Core | a LocalScript whose thread waits is in the list | Walk the threads of the global state and read the script reference in the data behind lua_State.userdata. A yielded thread counts as running |
| asks the threads and not the properties | Core | in the finalUNC lobby, the enabled LocalScript Stopped is not in the list, because its code ended. A Script with RunContext Client that waits is in the list | Walk the threads of the global state. The class, the parent and the property Enabled only say that a script could run |
| leaves out a script without code | Core | an enabled LocalScript that has no bytecode is not in the list | The property Enabled does not say that a script runs. Add a script only if a thread belongs to it |
| leaves out a disabled script | Core | a LocalScript with bytecode that never ran, because it is disabled, is not in the list | Do not use bytecode or the parent as proof. Return a script only if a thread belongs to it |
| lists only scripts | Core | each entry is an Instance of a script class | Return the script instances, not their threads, environments or closures |
| does not read the script global | Strict | a running script stays in the list after it sets its script global to nil | Read the script reference that the engine keeps for each thread. The global script is a normal value that game code can change |
| lists each script once | Strict | two running scripts are both in the list, and no script is there two times | One script can own many threads. Keep a set of script pointers while you walk the threads |
| leaves out CoreScripts | Strict | no entry has the class CoreScript | CoreScripts run in another global state. Walk only the threads of the state of the caller, and skip the class CoreScript |
<!-- checks:end -->

## See also

- [`getscripts`](getscripts.md): also lists the scripts that do not run
- [`getscriptthread`](getscriptthread.md): gives the thread of a script
- [`getscriptfromthread`](getscriptfromthread.md): gives the script of a thread
- [`getallthreads`](../Threads/getallthreads.md): lists the threads themselves
