# gettenv

Returns the global table of one thread. Use it when you have a thread, for example from `getallthreads`, and want to see the globals that its code reads.

**Standard** | [Environment](../README.md#environment) | Also named `getstateenv`

## Syntax

```luau
gettenv(Thread: thread?): {[any]: any}?
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"gettenv"}}
```

**Core checks (5)**

<details>
<summary>gives the globals of the current thread</summary>

**Expected:** gettenv(coroutine.running()) is the table that getfenv(0) gives

**How to fix:** Push the gt field of the thread. This is the same as lua\_getfenv on a thread value

</details>
<details>
<summary>gives the globals of another thread</summary>

**Expected:** a thread that changed its globals with setfenv(0, Table) gives that table, and the calling thread keeps its own

**How to fix:** Read gt from the thread in the first argument (lua\_tothread(L, 1)-\>gt). If you use L-\>gt or getfenv of the caller, each thread gives the same table

</details>
<details>
<summary>gives the globals of a game thread</summary>

**Expected:** for a running thread of a game script, the result is the table that getfenv(0) of a game function gives in this thread

**How to fix:** Do not replace the result with an executor table for threads that the executor did not make. Return gt of each thread of this Luau state

</details>
<details>
<summary>works on a thread that has not started</summary>

**Expected:** a new coroutine has the globals of the thread that made it

**How to fix:** Do not read the environment from the call stack, because a new thread has no call frame yet. lua\_newthread already sets gt

</details>
<details>
<summary>has a secret global of a game script</summary>

**Expected:** in the finalUNC lobby, the globals of the waiting thread of a game script have a random text that only this script and the server know

**How to fix:** Read gt from the thread in argument 1. For a thread of the game this is the global table of its script, and not the table of the executor

</details>

**Edge cases (4)**

<details>
<summary>ignores the environment of the function</summary>

**Expected:** setfenv on the function of a thread does not change the globals of the thread

**How to fix:** Return gt of the thread, not env of the closure that the thread runs. They are two different fields

</details>
<details>
<summary>gives the live table</summary>

**Expected:** a value that is written to the result is in the globals of the thread

**How to fix:** Push the table itself. A copy with the same content loses each write

</details>
<details>
<summary>uses the current thread without an argument</summary>

**Expected:** a call without an argument gives the globals of the current thread. An error is also correct, because some executors need the argument

**How to fix:** If the first argument is missing, use L itself. If you want to require it, raise an argument error and do not return nil

</details>
<details>
<summary>gives no table from the Luau state of an Actor</summary>

**Expected:** for a thread of an Actor the call returns nil or raises an error

**How to fix:** Compare Thread-\>global with L-\>global. If they differ, push nil. A table from another Luau state must not get into this one, because the two garbage collectors then damage each other

</details>
<!-- checks:end -->

## See also

- [`getsenv`](getsenv.md): starts from a script
- [`getallthreads`](../Threads/getallthreads.md): lists the threads
- [`getscriptthread`](../Scripts/getscriptthread.md): finds the thread of a script
- Volt docs: <https://volt.rs/docs/environment/gettenv>
