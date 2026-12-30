# isexecutorthread

Tells whether a thread belongs to the executor. `checkcaller` answers this only for the running thread. This function answers it for any thread.

**Optional** | [Threads](../README.md#threads) | Also named `is_executor_thread`, `isourthread`, `is_our_thread`

## Syntax

```luau
isexecutorthread(Thread: thread?): boolean
```

## Example

```luau
print(isexecutorthread(coroutine.running())) --> true

local Worker = coroutine.create(function()
end)

print(isexecutorthread(Worker)) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | `thread?` | The thread to test. The default is the running thread. Potassium needs the argument. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsYours` | `boolean` | `true` for a thread of the executor, otherwise `false` |

## Behavior

- The result is `true` for the running thread of an executor script.
- The result is `true` for each thread that an executor script makes, with `coroutine.create` or with the `task` library.
- The result is `false` for the thread of a game script, and for a coroutine that such a thread made.
- The result for a dead thread is not defined. The result for a game thread with a changed identity is also not defined.

## Errors

| When | What happens |
| --- | --- |
| `Thread` is not a thread | An error on Lynx and Saiko. `false` is also accepted. |

## How to build it

Put your own marker in the extra space of each thread that you start. The VM calls `userthread` when it makes a thread. Copy the marker from the parent there, so new threads get it too.

- **Do not use the identity.** Core scripts and plugins also have a high identity, and a script can change its own identity.
- **Do not keep one main thread.** A script can have many threads.
- **Test the argument.** A function that looks only at `L` answers `true` for every thread, because an executor script calls it.
- **Clear the marker** in `userthread` when a thread is freed. Luau can use the same memory for a thread of the game.

finalUNC compares two coroutines that both only run `coroutine.yield`. The script made one of them, and a thread of the game made the other. Their stacks are equal, so only the marker tells them apart. The thread of the game comes from the lobby, and in other games from the default control scripts.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isexecutorthread"}}
```

**Core checks (5)**

<details>
<summary>is true for the running thread</summary>

**Expected:** exactly true for the thread of this check

**How to fix:** Mark each thread that the executor starts, for example in the extra space of the lua\_State, and return that mark as a boolean

</details>
<details>
<summary>is true for threads that an executor script makes</summary>

**Expected:** exactly true for a thread from coroutine.create and for a thread from task.spawn

**How to fix:** Copy the mark from the parent to the new thread in the userthread callback of the VM. Do not compare with one saved main thread

</details>
<details>
<summary>is false for a game script</summary>

**Expected:** exactly false for the thread of a script that belongs to the game

**How to fix:** Read the mark of the lua\_State. The identity number is not enough, because core scripts also have a high identity

</details>
<details>
<summary>looks at the thread in the argument</summary>

**Expected:** exactly true for the thread of this check, also when the call comes from the thread of a game script

**How to fix:** Read the mark of the thread in the argument with lua\_tothread. The mark of L is the one of the thread that asks

</details>
<details>
<summary>a new thread belongs to its maker</summary>

**Expected:** for a coroutine with a function of your script, true if your script made the coroutine, and false if a script of the game made it

**How to fix:** Copy the mark from the parent thread in the callback L-\>global-\>cb.userthread. Do not look for functions of the game on the stack of the thread

</details>

**Edge cases (2)**

<details>
<summary>uses the running thread by default</summary>

**Expected:** exactly true without an argument

**How to fix:** If lua\_isnoneornil is true for the first argument, use L

</details>
<details>
<summary>is never true for another type</summary>

**Expected:** a number and a table give an error or false

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TTHREAD). Do not use the running thread when the type is wrong

</details>
<!-- checks:end -->

## See also

- [`checkcaller`](../Closures/checkcaller.md): tells whether the current code runs on an executor thread, so a hook can separate your calls from game calls
- [`getallthreads`](getallthreads.md): returns every Luau thread that is alive in the current Lua state
- [`getscriptfromthread`](../Scripts/getscriptfromthread.md): returns the script that a thread belongs to
