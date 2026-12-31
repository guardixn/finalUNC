# getallthreads

Returns every Luau thread that is alive in the current Lua state. Scripts use it to find threads that no script object shows, such as a coroutine of a script that was destroyed.

**Extra** | [Threads](../README.md#threads) | Also named `get_all_threads`

## Syntax

```luau
getallthreads(): {thread}
```

## Example

```luau
local Worker = coroutine.create(function()
    coroutine.yield()
end)

coroutine.resume(Worker)

local Found = false

for _, Thread in next, getallthreads() do
    if Thread == Worker then
        Found = true
    end
end

print(Found) --> true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Threads` | `{thread}` | A new list in no fixed order |

## Behavior

- The list contains the thread of the caller.
- It contains threads that wait in `task.wait` or in an event, and coroutines from `coroutine.create`, also if they never ran.
- It contains only threads of the same Lua state. Actors with their own state are not in it.
- Each call gives a new table.

In Volt and Saiko, the list has weak values. A thread can disappear from it later and leave a hole. Use `for _, Thread in next, List do` and not `#List`. It is not defined if dead coroutines are in the list.

## How to build it

Threads are objects of the garbage collector. Walk its pages with `luaM_visitgco` and keep the objects with the type `LUA_TTHREAD`.

- **Not only the scheduler.** The task scheduler does not know a coroutine that a script holds in a variable.
- **Skip dead objects.** Use `isdead(g, o)`. A push of such an object crashes the client later.
- **Collect first, push later.** A push can allocate memory and start the garbage collector. Save the pointers in a C++ list, stop the collector, make the table, and start the collector again.
- **No fixed size.** A large game has thousands of threads.

finalUNC looks for a coroutine that the `coroutine.create` of a game script made, and for a thread that waits in the code of a game script. In the lobby, this is the thread of the script `Signals`, which waits for an event since before your executor started. A list of the threads that your own functions made has neither.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getallthreads"}}
```

**Core checks (4)**

<details>
<summary>returns only threads</summary>

**Expected:** a table that is not empty, and each value in it is a thread

**How to fix:** Walk the heap with luaM\_visitgco and keep only objects with the type LUA\_TTHREAD

</details>
<details>
<summary>contains the running thread</summary>

**Expected:** the thread that calls the function is in the list

**How to fix:** Do not skip the thread of the caller (L). It is a heap object like the others

</details>
<details>
<summary>contains a suspended coroutine</summary>

**Expected:** a coroutine that waits in coroutine.yield is in the list, also when the coroutine.create of a game script made it

**How to fix:** The scheduler of the engine does not know threads from coroutine.create. Walk the garbage collector pages and not a scheduler list, and not a list of the threads that your own functions made

</details>
<details>
<summary>contains threads of the game</summary>

**Expected:** the list has the thread that calls the function for a game script, and a thread that waits in the code of a game script. In the finalUNC lobby, this is the thread of the script Signals, which waits for an event since the player joined

**How to fix:** Walk the garbage collector pages of the Luau state of the game. Do not return only the threads that the executor started

</details>

**Edge cases (5)**

<details>
<summary>contains a coroutine that never ran</summary>

**Expected:** a coroutine that was created but not started is in the list

**How to fix:** Do not filter by status or by an empty call stack. Skip only objects that isdead reports

</details>
<details>
<summary>leaves out other Luau states</summary>

**Expected:** no thread in the list runs the script of an Actor of the lobby, because each Actor has its own state

**How to fix:** Walk only the pages of L-\>global. A value from another global\_State crashes the client when a script uses it

</details>
<details>
<summary>has no limit</summary>

**Expected:** 500 suspended coroutines are all in the list

**How to fix:** Use a list that grows, not a buffer of fixed size. Collect the pointers first and push them later, because a push can start the garbage collector during the walk

</details>
<details>
<summary>returns a new table</summary>

**Expected:** a change to one result does not change the next result

**How to fix:** Make a new table for each call. Do not return a table that the executor uses itself

</details>
<details>
<summary>has the waiting thread of a game script</summary>

**Expected:** one of the threads is the main thread of a script of the finalUNC lobby, with a random text in a local variable

**How to fix:** Give back the threads of the whole VM. The threads of the game are in the same registry as yours

</details>
<!-- checks:end -->

## See also

- [`isexecutorthread`](isexecutorthread.md): tells if a thread belongs to the executor and not to a script of the game
- [`getscriptfromthread`](../Scripts/getscriptfromthread.md): returns the script that a thread belongs to
- [`getscriptthread`](../Scripts/getscriptthread.md): returns the live thread that a running script uses
