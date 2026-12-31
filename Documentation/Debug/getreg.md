# getreg

Returns the registry of the Luau VM: the private table in which the engine keeps references to threads, functions and other values. Scripts search it for threads of the game that wait.

**Standard** | [Debug](../README.md#debug) | Also named `debug.getregistry`, `getregistry`, `debug.getreg`

## Syntax

```luau
getreg(): {[any]: any}
```

## Example

```luau
local Thread = task.spawn(function()
    task.wait(60)
end)

for _, Value in getreg() do
    if rawequal(Value, Thread) then
        print("found") --> found
        break
    end
end

task.cancel(Thread)
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Registry` | {[any]: any} | The registry, or a copy of it. See below. |

## Behavior

- A thread that waits in `task.wait` is a value in it.
- Most keys are numbers. Free slots also hold numbers, so many values are plain numbers.
- The order and the other contents are not defined.
- Actors have their own VM, so their threads are in another registry.
- Executors differ. Volt, Real and Lynx document the registry itself. Volcano and Synapse V3 return a read-only copy, and in Athena `getreg` gives a copy and `debug.getregistry` the live table. Call the function again to see new threads.

> [!WARNING]
> Do not write to the table and do not remove entries. The engine uses them, and a wrong value crashes the game.

## How to build it

`lua_pushvalue(L, LUA_REGISTRYINDEX)` and `return 1` is the full function. If you prefer a copy, clone the table at each call.

**Common mistakes**

- `LUA_GLOBALSINDEX`. It is another pseudo index and gives the globals.
- A copy that is made one time. It never shows the threads that start later.
- A new empty table with only the references of the executor.

## What finalUNC checks

One check starts a thread with the `task` library of a game script. Your own functions do not see that call, so only the real registry has the thread. In the finalUNC lobby, the check also looks for the thread of the script `Waiting`, which waits in `task.wait` since before your executor started.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getreg"}}
```

**Core checks (2)**

<details>
<summary>registry holds a waiting thread</summary>

**Expected:** the result is a table, and a thread that waits in task.wait is a value in it

**How to fix:** Push the value at LUA\_REGISTRYINDEX, or a copy of it. Roblox keeps each waiting thread there with lua\_ref, so an empty table is wrong

</details>
<details>
<summary>registry holds a thread that the game started</summary>

**Expected:** a thread that waits after task.spawn and task.wait of a game script is a value in it too. In the finalUNC lobby, so is the thread of the script Waiting, which runs since the player joined

**How to fix:** Return the registry of the VM. A list of the threads that your own task library started does not have the threads of the game

</details>

**Edge cases (3)**

<details>
<summary>each call shows the current content</summary>

**Expected:** a thread that starts after the first call is in the result of a later call

**How to fix:** Return the registry itself. If you return a copy to protect the engine, make a new copy for each call and never save one

</details>
<details>
<summary>registry is not a table of globals</summary>

**Expected:** the result is not getgenv() and not shared

**How to fix:** LUA\_REGISTRYINDEX and LUA\_GLOBALSINDEX are two different pseudo indexes. Use the first one

</details>
<details>
<summary>has the waiting thread of a game script</summary>

**Expected:** one of the threads is the main thread of a script of the finalUNC lobby, with a random text in a local variable

**How to fix:** Give back the threads of the whole VM. The threads of the game are in the same registry as yours

</details>
<!-- checks:end -->

## See also

- [`getgc`](../Environment/getgc.md): all objects, also those without a reference here
- [`getallthreads`](../Threads/getallthreads.md): only the threads
- sUNC: <https://docs.sunc.io/Environment/getreg/>
- Athena docs: <https://getathena.gg/docs/environment/getreg>
