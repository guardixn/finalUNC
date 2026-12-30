# setthreadidentity

Sets the identity of the running thread and the capabilities that belong to it. Scripts go down to 2 before they call `require`, and up again to use protected members.

**Standard** | [Reflection](../README.md#reflection) | Also named `setidentity`, `setthreadcontext`, `set_thread_identity`, `set_thread_context`, `setthreadcaps`

## Syntax

```luau
setthreadidentity(Identity: number): ()
```

## Example

```luau
local Surface = Instance.new("SurfaceAppearance")
local Old = getthreadidentity()

local function Read()
    return Surface.ColorMap
end

setthreadidentity(2)
print((pcall(Read))) --> false

setthreadidentity(8)
print((pcall(Read))) --> true

setthreadidentity(Old)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Identity` | number | The new identity, from 1 to 8. |

## Returns

Nothing. Seliware documents a number as the result, so do not depend on it.

## Behavior

- The change works on the next line and stays after a yield.
- Only the running thread changes. A thread that it starts later gets a copy, and a change in one of the two does not reach the other.
- You can go down and up again in the same thread.
- The engine checks the capabilities and not the number:

| Member | Needs | At 2 | At 3 | At 8 |
| --- | --- | --- | --- | --- |
| `SurfaceAppearance.ColorMap` | Plugin | error | works | works |
| `Instance.DataCost` | LocalUser | error | works | works |
| `SurfaceAppearance.TexturePack` | RobloxScript | error | works | works |

> [!TIP]
> At a high identity, `require` cannot load normal ModuleScripts of the game. Set 2, call `require`, and then restore the number that `getthreadidentity` gave before.

## Errors

| When | What happens |
| --- | --- |
| `Identity` is not a number | An error is usual. The identity must not change. |
| The number is outside of 0 to 8 | Not defined. Real accepts 0 to 12 and moves other numbers into this range. |

## How to build it

Two places matter: the data of the thread, and the security context that the engine uses for the current resume. Both have an identity and a capability mask. The names of these structures are not public, and their layout changes with Roblox updates.

1. Check the argument with `luaL_checkinteger`.
2. Get the capability mask of the new identity from the engine's own table.
3. Write the number and the mask to the data of the running thread.
4. Write both to the active security context, so the next line has the new access.

**Common mistakes**

- Only the number changes. `getthreadidentity` looks right, but the engine still checks the old mask.
- Only the data of the thread changes. The new access works after the next yield and not before.
- Only the active context changes. The access is lost after the next yield.
- One record for a thread and its children. A child from `task.defer` then changes its parent at a later moment.
- A mask with full access for each number. Code that needs identity 2 fails, for example `require`.
- `lua_tointeger` without a check. It gives 0 for a wrong argument, and identity 0 has no access.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setthreadidentity"}}
```

**Core checks (5)**

<details>
<summary>changes the identity number</summary>

**Expected:** getthreadidentity returns the number that was set, for 2, 3 and 8 in a random order

**How to fix:** Write the number to the identity field in the engine data of the running lua\_State, which getthreadidentity reads

</details>
<details>
<summary>identity 2 removes access</summary>

**Expected:** ColorMap, TexturePack and DataCost cannot be read at identity 2, on the line after the call

**How to fix:** Also write the capability mask that belongs to the identity, for the thread and for the security context that is active now. The number alone changes nothing in the engine

</details>
<details>
<summary>identity 8 gives access</summary>

**Expected:** ColorMap, TexturePack and DataCost can be read at identity 8, on the line after the call

**How to fix:** Take the capability mask for identity 8 from the engine's own table of identities, and write it to the thread and to the active security context

</details>
<details>
<summary>goes down and up again</summary>

**Expected:** one thread loses access at 2, gets it back at 8 and loses it again at 2

**How to fix:** Replace the whole capability mask at each call. A mask that is only combined with OR never loses access, and one that is only combined with AND never gets it back

</details>
<details>
<summary>changes only the running thread</summary>

**Expected:** the number of this thread stays the same when another thread sets a different one

**How to fix:** Write to the data of the lua\_State that calls you. A C++ global, or the main thread of the VM, changes every script

</details>

**Edge cases (8)**

<details>
<summary>a new thread starts with the identity of its maker</summary>

**Expected:** after setthreadidentity(5), threads from task.spawn, task.defer and coroutine.create have identity 5

**How to fix:** The engine copies the data of the parent thread in its userthread callback. Write the identity where this callback reads it, and not into a map of your own

</details>
<details>
<summary>identity 6 has fewer rights than identity 8</summary>

**Expected:** Instance.new makes a Player at identity 8, and raises an error at identity 6

**How to fix:** Take the capability mask of each number from the table of the engine. If each number above 2 gets the mask of 8, a script cannot give up only a part of its rights

</details>
<details>
<summary>a finished thread does not take access away</summary>

**Expected:** a thread at identity 8 keeps its access after it started a thread that set identity 2

**How to fix:** Change the active security context only for the current resume. The scheduler must restore the context of the parent when the child stops

</details>
<details>
<summary>a deferred thread does not change its parent</summary>

**Expected:** a thread at identity 3 still has 3 after a thread from its task.defer set 2

**How to fix:** Give each new thread its own copy of the identity. task.defer runs the child later, when the parent waits, so a shared record changes the parent at a moment that no script expects

</details>
<details>
<summary>keeps the access after a wait</summary>

**Expected:** a thread at identity 2 still has no access after task.wait(), and a thread at identity 8 still has it

**How to fix:** Write the mask to the data of the thread too. The scheduler loads it at each resume, so a change of the active context alone is lost after a yield

</details>
<details>
<summary>two waiting threads do not mix</summary>

**Expected:** a thread at 2 and a thread at 8 wait at the same time, and each one has its own access after the wait

**How to fix:** Keep one mask for each thread. A shared mask gives the thread that runs first the access of the thread that called last

</details>
<details>
<summary>keeps each number from 0 to 8</summary>

**Expected:** getthreadidentity returns exactly the number that was set, for 0 to 8

**How to fix:** Store the number that you received. Do not replace it with the nearest number that has the same access

</details>
<details>
<summary>a wrong argument changes nothing</summary>

**Expected:** a call with a table raises an error or does nothing, and the identity stays 3

**How to fix:** Read the argument with luaL\_checkinteger. lua\_tointeger gives 0 for a table, and identity 0 removes the access of the thread

</details>
<!-- checks:end -->

## See also

- [`getthreadidentity`](getthreadidentity.md): reads the number
- [`require`](../Scripts/require.md): needs identity 2 for game modules
- sUNC: <https://docs.sunc.su/Reflection/setthreadidentity/>
- Capabilities of each identity: <https://github.com/Pseudoreality/Roblox-Identities>
