# getallthreads

Returns every Luau thread that is alive in the current Lua state. Scripts use it to find threads that no script object shows, such as a coroutine of a script that was destroyed.

**Extended** | Threads | Also named `get_all_threads`

## Syntax

```luau
getallthreads(): {thread}
```

## Parameters

None.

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

## Errors

`getallthreads` raises no errors.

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

## Notes for executor developers

Threads are objects of the garbage collector. Walk its pages with `luaM_visitgco` and keep the objects with the type `LUA_TTHREAD`.

- **Not only the scheduler.** The task scheduler does not know a coroutine that a script holds in a variable.
- **Skip dead objects.** Use `isdead(g, o)`. A push of such an object crashes the client later.
- **Collect first, push later.** A push can allocate memory and start the garbage collector. Save the pointers in a C++ list, stop the collector, make the table, and start the collector again.
- **No fixed size.** A large game has thousands of threads.

finalUNC looks for a coroutine that the `coroutine.create` of a game script made, and for a thread that waits in the code of a game script. In the lobby, this is the thread of the script `Signals`, which waits for an event since before your executor started. A list of the threads that your own functions made has neither.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns only threads | Core | a table that is not empty, and each value in it is a thread | Walk the heap with luaM_visitgco and keep only objects with the type LUA_TTHREAD |
| contains the running thread | Core | the thread that calls the function is in the list | Do not skip the thread of the caller (L). It is a heap object like the others |
| contains a suspended coroutine | Core | a coroutine that waits in coroutine.yield is in the list, also when the coroutine.create of a game script made it | The scheduler of the engine does not know threads from coroutine.create. Walk the garbage collector pages and not a scheduler list, and not a list of the threads that your own functions made |
| contains a coroutine that never ran | Strict | a coroutine that was created but not started is in the list | Do not filter by status or by an empty call stack. Skip only objects that isdead reports |
| contains threads of the game | Core | the list has the thread that calls the function for a game script, and a thread that waits in the code of a game script. In the finalUNC lobby, this is the thread of the script Signals, which waits for an event since the player joined | Walk the garbage collector pages of the Luau state of the game. Do not return only the threads that the executor started |
| leaves out other Luau states | Strict | no thread in the list runs the script of an Actor of the lobby, because each Actor has its own state | Walk only the pages of L->global. A value from another global_State crashes the client when a script uses it |
| has no limit | Strict | 500 suspended coroutines are all in the list | Use a list that grows, not a buffer of fixed size. Collect the pointers first and push them later, because a push can start the garbage collector during the walk |
| returns a new table | Strict | a change to one result does not change the next result | Make a new table for each call. Do not return a table that the executor uses itself |
<!-- checks:end -->

## See also

- [`isexecutorthread`](isexecutorthread.md): tells if a thread belongs to the executor and not to a script of the game
- [`getscriptfromthread`](../Scripts/getscriptfromthread.md): returns the script that a thread belongs to
- [`getscriptthread`](../Scripts/getscriptthread.md): returns the live thread that a running script uses
