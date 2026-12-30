# runonthread

Compiles source text and runs it in the Lua state and the context of a given thread. Scripts use it to run code inside an Actor, which has a Lua state of its own.

**Optional** | [Threads](../README.md#threads) | Also named `run_on_thread`

## Syntax

```luau
runonthread(Thread: thread | LuaStateProxy | userdata, Source: string, ...: any): ()
```

## Example

```luau
local Thread = coroutine.create(function()
    coroutine.yield()
end)

coroutine.resume(Thread)

runonthread(Thread, [[
    local Name, Number = ...
    print(Name, Number) --> Hello 5
]], "Hello", 5)

print(coroutine.status(Thread)) --> suspended
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | `thread`, `LuaStateProxy` or `userdata` | Where the source runs. See below for each executor. |
| `Source` | `string` | Luau source text |
| `...` | `any` | Values that the source gets in `...` |

## Behavior

- The source runs once. It can run during the call or a short time later.
- The source does not see the locals of the caller, because it is compiled from text.
- The given thread does not change. A suspended coroutine stays suspended.

Executors differ in the first argument:

| Executor | First argument |
| --- | --- |
| Athena | Only a thread from `getactorthreads` or `getdeletedactors` |
| Madium | A thread, such as a result of `getactorthreads` |
| Potassium | A value from `getactorthreads`, documented as userdata |
| Saiko | A `LuaStateProxy` from `getactorstates`, `getgamestate` or `getluastate` |

finalUNC tries a thread of its own first, then the state objects and an Actor thread, and it uses the first one that works. The report says which one that was. If all of them raise an error and the game has no Actor, finalUNC skips the checks. It is not defined which coroutine runs the source.

## Errors

| When | What happens |
| --- | --- |
| The first argument has a wrong type | An error |
| `Source` is not a string | An error |
| `Source` has a syntax error | An error on Madium. Other executors do not say. |

## How to build it

Make a new thread with `lua_newthread` in the state of the given thread. Copy the extra space and the globals (`gt`) of the given thread to it. Then compile, load and start the source there.

- **Never resume the given thread.** It waits at its own yield. A resume gives it your values, and the script of the game continues in the wrong place.
- **Load in the target state.** An Actor can have its own `global_State`. A closure or a string from another state crashes the client. Compile to bytecode first, then call `luau_load` in the target state.
- **Move the arguments with care.** `lua_xmove` works only inside one `global_State`. For another state, copy numbers, strings and booleans, and push Instances again.
- **Use the correct time.** An Actor state can run in parallel. Start the source when the state is not in use.

In the finalUNC lobby, the script of an Actor puts a value into its `shared` table. finalUNC runs source on the threads of `getactorthreads` or the states of `getactorstates`, reads the value, and asks the server if it is right. In other games, the source must reach a parallel phase, which only code in an Actor can do.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"runonthread"}}
```

**Core checks (2)**

<details>
<summary>runs the source</summary>

**Expected:** the source runs and sets an attribute on a Folder in less than 2 seconds

**How to fix:** Compile the source, load it into a new thread of the given state, copy the context of the given thread, and start it

</details>
<details>
<summary>reaches the Luau state of an Actor</summary>

**Expected:** with the thread of an Actor, the source can enter a parallel phase. In the finalUNC lobby it also reads the value that the script of the Actor put into shared, and the server knows this value

**How to fix:** Load the bytecode into a new thread of the given state with luau\_load. A loadstring in the state of the caller sees another shared table

</details>

**Edge cases (4)**

<details>
<summary>gives the extra arguments to the source</summary>

**Expected:** the values after the source arrive in ... with their types, and nil keeps its place

**How to fix:** Push every value after the source on the new thread before you resume it. Use lua\_gettop to count, because nil is a valid value

</details>
<details>
<summary>runs the source once</summary>

**Expected:** one call runs the source exactly once

**How to fix:** Resume the new thread directly or give it to the scheduler, but not both

</details>
<details>
<summary>leaves the given thread alone</summary>

**Expected:** a coroutine that waits in coroutine.yield is still suspended and continues with its own values

**How to fix:** Do not resume the given thread and do not push values on its stack. Make a new thread from its state and copy the context

</details>
<details>
<summary>refuses wrong types</summary>

**Expected:** a number as the thread and a table as the source each raise an error

**How to fix:** Check both arguments before you compile. A silent return hides the mistake from the user

</details>
<!-- checks:end -->

## See also

- [`getallthreads`](getallthreads.md): returns every Luau thread that is alive in the current Lua state
- [`runonactor`](../Actors/runonactor.md): runs Luau source in the Luau state of an Actor, with extra values as its arguments
- [`getactorthreads`](../Actors/getactorthreads.md): returns one handle for each Actor state, for use with runonthread
