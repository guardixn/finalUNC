# getthreadidentity

Returns the identity number of the running thread. Save it before you change the identity, because each executor starts its scripts at another number.

**Standard** | [Reflection](../README.md#reflection) | Also named `getidentity`, `getthreadcontext`, `get_thread_identity`, `get_thread_context`, `getthreadcaps`

## Syntax

```luau
getthreadidentity(): number
```

## Example

```luau
task.spawn(function()
    setthreadidentity(2)
    print(getthreadidentity()) --> 2
end)

setthreadidentity(3)
print(getthreadidentity()) --> 3
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Identity` | number | The identity of the running thread. |

## Behavior

- The identity decides which protected members a thread can use. A LocalScript of a game runs at 2, a CoreScript at 3, and executor scripts higher.
- After `setthreadidentity(Number)`, the result is that number in the same thread, also after `task.wait()`.
- Each thread has its own number.
- A higher number does not always give more access. Identity 5 can do less than identity 3.
- Real also accepts a thread as an argument. Other executors do not document that.

## How to build it

The engine keeps its data for a thread in memory that the `userdata` pointer of the `lua_State` finds. Read the identity there, from the state that calls you. The offset can move with each Roblox update.

> [!TIP]
> Compare the result with the Roblox function `printidentity`. It prints the number that the engine uses, so a difference shows a wrong offset at once.

**Common mistakes**

- A constant, such as 8.
- One C++ global that `setthreadidentity` writes. All threads then have the same number.
- Reading the data of the main thread in place of the running one.

## What finalUNC checks

finalUNC compares the number with `printidentity` of a game script. The engine prints its own number, so a number that only your functions know does not fit.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getthreadidentity"}}
```

**Core checks (4)**

<details>
<summary>returns a whole number</summary>

**Expected:** the result is a number without a fraction, and it is not negative

**How to fix:** Push the identity from the engine data of the running lua\_State with lua\_pushinteger. A huge or strange number is a sign of a wrong offset

</details>
<details>
<summary>returns the identity that was set</summary>

**Expected:** the result is the number that setthreadidentity got, for 2, 3 and 8 in a random order

**How to fix:** Read the same field that setthreadidentity writes, at each call. A constant such as 8 fails here

</details>
<details>
<summary>agrees with printidentity of the game</summary>

**Expected:** printidentity of a game script prints the same number in the same thread, after each of 2, 3 and 8 was set

**How to fix:** Read the identity that the engine uses. printidentity is a function of Roblox that reads it from the running thread. If it prints another number, you return a value that only your own code writes

</details>
<details>
<summary>belongs to the running thread</summary>

**Expected:** the number of this thread stays the same when another thread sets a different one

**How to fix:** Read the data of the lua\_State that calls you. Do not use one C++ global or the main thread of the VM

</details>

**Edge cases (1)**

<details>
<summary>stays the same after a wait</summary>

**Expected:** a thread that set identity 2 still gets 2 after task.wait()

**How to fix:** Keep the identity in the data of the thread, because the scheduler loads it again each time that it resumes the thread

</details>
<!-- checks:end -->

## See also

- [`setthreadidentity`](setthreadidentity.md): changes the identity
- [`checkcaller`](../Closures/checkcaller.md): asks who made the thread
- sUNC: <https://docs.sunc.su/Reflection/getthreadidentity/>
- Capabilities of each identity: <https://github.com/Pseudoreality/Roblox-Identities>
