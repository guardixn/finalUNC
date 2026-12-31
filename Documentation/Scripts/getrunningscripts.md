# getrunningscripts

Returns the scripts that run now. A script that waits, for example in `task.wait`, counts as running. A script whose code ended does not.

**Standard** | [Scripts](../README.md#scripts)

## Syntax

```luau
getrunningscripts(): {BaseScript | ModuleScript}
```

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(table.find(getrunningscripts(), Animate) ~= nil) -- true
print(table.find(getrunningscripts(), Instance.new("LocalScript")) ~= nil) -- false
```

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
- A script that finished is not in the list, also when its connections still live. The same goes for a module that returned.

## How to build it

1. Walk the threads of the global state of the caller.
2. Read the weak script reference in the data behind `lua_State.userdata`, and lock it.
3. Skip each thread whose status is `dead`, and the class `CoreScript`. A connection keeps the thread of a finished script in memory, so the thread alone proves nothing.
4. Collect the scripts in a set, because one script can own many threads.

> [!WARNING]
> `Enabled` says nothing about running. A new `LocalScript` is enabled, but it has no code and no thread.

- Do not read `script` from the globals of the thread. Game code can change this value to hide.
- Do not ask for a thread with the status `running`. A script that waits has the status `suspended`.

## What finalUNC checks

The finalUNC lobby has an enabled script whose code ended, without a thread and without a connection, and another one whose connection still lives. A function that only looks at `Enabled` and at the parent lists it, and one that reads the threads does not. Outside of the finalUNC lobby, a passed check of this function does not count.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getrunningscripts"}}
```

**Core checks (6)**

<details>
<summary>lists a script that waits</summary>

**Expected:** a LocalScript whose thread waits is in the list

**How to fix:** Walk the threads of the global state and read the script reference in the data behind lua\_State.userdata. A yielded thread counts as running

</details>
<details>
<summary>asks the threads and not the properties</summary>

**Expected:** in the finalUNC lobby, the enabled LocalScript Stopped is not in the list, because its code ended. A Script with RunContext Client that waits is in the list

**How to fix:** Walk the threads of the global state. The class, the parent and the property Enabled only say that a script could run

</details>
<details>
<summary>leaves out a script without code</summary>

**Expected:** an enabled LocalScript that has no bytecode is not in the list

**How to fix:** The property Enabled does not say that a script runs. Add a script only if a thread belongs to it

</details>
<details>
<summary>leaves out a disabled script</summary>

**Expected:** a LocalScript with bytecode that never ran, because it is disabled, is not in the list

**How to fix:** Do not use bytecode or the parent as proof. Return a script only if a thread belongs to it

</details>
<details>
<summary>lists only scripts</summary>

**Expected:** each entry is an Instance of a script class

**How to fix:** Return the script instances, not their threads, environments or closures

</details>
<details>
<summary>knows which scripts of the game still run</summary>

**Expected:** of twelve scripts of the finalUNC lobby, the list has exactly those that still wait, and none that has finished

**How to fix:** Look at the threads of the VM and collect their scripts. The property Enabled is true for all twelve

</details>

**Edge cases (6)**

<details>
<summary>lists a running script without a parent</summary>

**Expected:** a LocalScript that lost its parent while its thread waits is still in the list

**How to fix:** Start from the threads and not from the descendants of game. A script keeps running after its parent becomes nil

</details>
<details>
<summary>leaves out a script that finished</summary>

**Expected:** in the finalUNC lobby, a LocalScript whose code ended is not in the list, although a connection of it still lives. A module that returned is not in the list either

**How to fix:** A connection keeps the thread of its script in memory after the code ended. Skip each thread whose coroutine status is dead

</details>
<details>
<summary>leaves out a script of an Actor</summary>

**Expected:** in the finalUNC lobby, a LocalScript that runs in the Luau state of an Actor is not in the list

**How to fix:** Walk only the threads of the Luau state that calls the function. An Actor has its own state, and getactorthreads is the way to its scripts

</details>
<details>
<summary>does not read the script global</summary>

**Expected:** a running script stays in the list after it sets its script global to nil

**How to fix:** Read the script reference that the engine keeps for each thread. The global script is a normal value that game code can change

</details>
<details>
<summary>lists each script once</summary>

**Expected:** two running scripts are both in the list, and no script is there two times

**How to fix:** One script can own many threads. Keep a set of script pointers while you walk the threads

</details>
<details>
<summary>leaves out CoreScripts</summary>

**Expected:** no entry has the class CoreScript

**How to fix:** CoreScripts run in another global state. Walk only the threads of the state of the caller, and skip the class CoreScript

</details>
<!-- checks:end -->

## See also

- [`getscripts`](getscripts.md): also lists the scripts that do not run
- [`getscriptthread`](getscriptthread.md): gives the thread of a script
- [`getscriptfromthread`](getscriptfromthread.md): gives the script of a thread
- [`getallthreads`](../Threads/getallthreads.md): lists the threads themselves
