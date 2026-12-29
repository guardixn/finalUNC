# getthreadidentity

Returns the identity number of the running thread. Save it before you change the identity, because each executor starts its scripts at another number.

**Standard** | Reflection | Also: `getidentity`, `getthreadcontext`, `get_thread_identity`, `get_thread_context`, `getthreadcaps`

## Syntax

```luau
getthreadidentity(): number
```

## Parameters

None.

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

## Errors

None.

## Example

```luau
task.spawn(function()
    setthreadidentity(2)
    print(getthreadidentity()) --> 2
end)

setthreadidentity(3)
print(getthreadidentity()) --> 3
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a whole number | Core | the result is a number without a fraction, and it is not negative | Push the identity from the engine data of the running lua_State with lua_pushinteger. A huge or strange number is a sign of a wrong offset |
| returns the identity that was set | Core | the result is the number that setthreadidentity got, for 2, 3 and 8 in a random order | Read the same field that setthreadidentity writes, at each call. A constant such as 8 fails here |
| agrees with printidentity of the game | Core | printidentity of a game script prints the same number in the same thread, after each of 2, 3 and 8 was set | Read the identity that the engine uses. printidentity is a function of Roblox that reads it from the running thread. If it prints another number, you return a value that only your own code writes |
| belongs to the running thread | Core | the number of this thread stays the same when another thread sets a different one | Read the data of the lua_State that calls you. Do not use one C++ global or the main thread of the VM |
| stays the same after a wait | Strict | a thread that set identity 2 still gets 2 after task.wait() | Keep the identity in the data of the thread, because the scheduler loads it again each time that it resumes the thread |
<!-- checks:end -->

## See also

- [`setthreadidentity`](setthreadidentity.md): changes the identity
- [`checkcaller`](../Closures/checkcaller.md): asks who made the thread
- sUNC: <https://docs.sunc.su/Reflection/getthreadidentity/>
- Capabilities of each identity: <https://github.com/Pseudoreality/Roblox-Identities>
