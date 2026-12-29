# gettenv

Returns the global table of one thread. Use it when you have a thread, for example from `getallthreads`, and want to see the globals that its code reads.

**Extended** | Environment | Also: `getstateenv`

## Syntax

```luau
gettenv(Thread: thread?): {[any]: any}?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | thread? | The thread. Without it, most executors use the current thread. Some need the argument. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Globals` | {[any]: any}? | The live globals of the thread. `nil` if the thread belongs to the Luau state of an Actor. |

## Behavior

- `gettenv(coroutine.running())` is the same table as `getfenv(0)`.
- A new thread starts with the globals of the thread that made it. `setfenv(0, Table)` inside a thread changes them.
- The environment of the function that the thread runs is something else. `setfenv(Function, Table)` does not change the result.
- For the main thread of a game script, the result is the table that `getsenv` gives.
- The result for a thread that ended is not defined.

## Errors

| When | What happens |
| --- | --- |
| The argument is missing | An error in executors that need it. |
| The thread is from another Luau state | Lynx raises an error. Volt and Athena give `nil`. |

## Example

```luau
local Own = setmetatable({Name = "worker"}, {__index = getfenv(0)})
local Thread = coroutine.create(function()
    setfenv(0, Own)
    coroutine.yield()
end)

coroutine.resume(Thread)

print(gettenv(Thread) == Own) --> true
print(gettenv(Thread).Name) --> worker
print(gettenv(coroutine.running()) == getfenv(0)) --> true
```

## Notes for executor developers

1. Compare `Thread->global` with `L->global`. If they differ, push `nil`.
2. Call `lua_getfenv(L, 1)` with the thread at index 1. It pushes the `gt` field of that thread.
3. If you write the value to the stack yourself, call `luaC_threadbarrier(L)` first.

**Common mistakes**

- Reading the environment from the first call frame. A new thread has no frame, and the frame holds the environment of the closure.
- `L->gt` in place of the `gt` of the argument. Each thread then gives the same table.
- The executor table for each thread that the executor did not make.

## What finalUNC checks

For one check, a game script calls finalUNC. While it runs, another thread asks for its globals.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the globals of the current thread | Core | gettenv(coroutine.running()) is the table that getfenv(0) gives | Push the gt field of the thread. This is the same as lua_getfenv on a thread value |
| gives the globals of another thread | Core | a thread that changed its globals with setfenv(0, Table) gives that table, and the calling thread keeps its own | Read gt from the thread in the first argument (lua_tothread(L, 1)->gt). If you use L->gt or getfenv of the caller, each thread gives the same table |
| gives the globals of a game thread | Core | for a running thread of a game script, the result is the table that getfenv(0) of a game function gives in this thread | Do not replace the result with an executor table for threads that the executor did not make. Return gt of each thread of this Luau state |
| works on a thread that has not started | Core | a new coroutine has the globals of the thread that made it | Do not read the environment from the call stack, because a new thread has no call frame yet. lua_newthread already sets gt |
| ignores the environment of the function | Strict | setfenv on the function of a thread does not change the globals of the thread | Return gt of the thread, not env of the closure that the thread runs. They are two different fields |
| gives the live table | Strict | a value that is written to the result is in the globals of the thread | Push the table itself. A copy with the same content loses each write |
| uses the current thread without an argument | Strict | a call without an argument gives the globals of the current thread. An error is also correct, because some executors need the argument | If the first argument is missing, use L itself. If you want to require it, raise an argument error and do not return nil |
| gives no table from the Luau state of an Actor | Strict | for a thread of an Actor the call returns nil or raises an error | Compare Thread->global with L->global. If they differ, push nil. A table from another Luau state must not get into this one, because the two garbage collectors then damage each other |
<!-- checks:end -->

## See also

- [`getsenv`](getsenv.md): starts from a script
- [`getallthreads`](../Threads/getallthreads.md): lists the threads
- [`getscriptthread`](../Scripts/getscriptthread.md): finds the thread of a script
- Volt docs: <https://volt.rs/docs/environment/gettenv>
