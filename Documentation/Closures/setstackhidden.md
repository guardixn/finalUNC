# setstackhidden

Hides a function from the call stack. `debug.info`, `debug.traceback` and error positions skip it, so a function that looks at its callers does not find your hook.

**Extended** | [Closures](../README.md#closures) | Also named `sethiddenstack`

## Syntax

```luau
setstackhidden(Target: ((...any) -> ...any) | number, Hidden: boolean): ()
```

## Example

```luau
local function Inner()
    return debug.info(2, "n")
end

local function Secret()
    local Name = Inner()

    return Name
end

local function Outer()
    local Name = Secret()

    return Name
end

print(Outer()) --> Secret
setstackhidden(Secret, true)
print(Outer()) --> Outer
setstackhidden(Secret, false)
print(Outer()) --> Secret
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `((...any) -> ...any) \| number` | The function to hide, or a stack level. In Luau, level 1 is the function that calls `setstackhidden`. Athena counts this function as level 0. |
| `Hidden` | `boolean` | `true` hides the function, `false` shows it again |

## Behavior

- While the function runs, `debug.info` with a level, `debug.traceback`, `getfenv` with a level and the position in `error(Text, Level)` skip it.
- The next caller takes its level. If `Outer` calls `Hidden` and `Hidden` calls `Inner`, level 2 in `Inner` is `Outer`.
- The function stays hidden after the call ends, until you call `setstackhidden(Function, false)`.
- The function itself does not change. Arguments, results, yields and errors work as before.
- It works for Luau functions and for functions from `newcclosure`.

Executors differ when `Hidden` is missing: Lynx, Real and Volcano use `true`. Copies of a hidden function, and other functions from the same source line, are not defined.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function and not a number | An error |
| `Target` is a negative level | An error |

## How to build it

Use one filter where the VM looks up a level: `lua_getinfo(L, Level, ...)`. `debug.info`, `debug.traceback`, `getfenv`, `setfenv` and `luaL_where` all use it. Walk from `L->ci` down, skip each frame whose closure has the mark, and count only the others. Return 0 when no visible frame is left, because `debug.traceback` goes up one level at a time until it gets 0.

- Store the mark for each `Closure` pointer. This also works for C closures, which have no proto. Remove the mark when the collector frees the closure.
- For a number, find the visible level first and mark the closure of that frame. Do not count the C frame of `setstackhidden` itself.

A changed `debug.info` in the environment of your scripts is not enough, because the scripts of the game have their own. finalUNC reads the stack with the `debug` library of a game script.

> [!WARNING]
> Common mistakes:
>
> - Only `debug.info` has the filter, so a traceback or an error position shows the function.
> - The hidden level gives nothing and the next callers do not move, so a script sees a hole.
> - Only the name changes, and `debug.info(Level, "f")` still gives the function.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setstackhidden"}}
```

**Core checks (3)**

<details>
<summary>debug.info does not find the function</summary>

**Expected:** debug.info of a game script gives the hidden function for no stack level, in the first call and in the next call

**How to fix:** Mark the closure and skip marked frames where lua\_getinfo looks up a level. Keep the mark after the call ends

</details>
<details>
<summary>false shows the function again</summary>

**Expected:** after setstackhidden(Function, false), the function is at level 2 again

**How to fix:** Read the second argument and clear the mark when it is false

</details>
<details>
<summary>debug.traceback does not name the function</summary>

**Expected:** the traceback text has the name of the function before the call and not after it

**How to fix:** Filter in lua\_getinfo and not only in debug.info. debug.traceback walks the levels with lua\_getinfo too

</details>

**Edge cases (8)**

<details>
<summary>the next caller takes its level</summary>

**Expected:** level 1 is the running function and level 2 is the caller of the hidden function

**How to fix:** Count only visible frames when you look up a level. If you return nothing for the hidden level, the hole shows that something is hidden

</details>
<details>
<summary>getfenv skips the function</summary>

**Expected:** getfenv(2) does not give the environment of the hidden function

**How to fix:** getfenv finds its level with lua\_getinfo. Put the filter there and not in a hook on debug.info

</details>
<details>
<summary>error positions skip the function</summary>

**Expected:** error("boom", 2) below the hidden function gives exactly "boom" when pcall is the next caller

**How to fix:** luaL\_where uses lua\_getinfo with the level. With the filter there, level 2 is pcall, which has no line, so the message gets no position

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** setstackhidden(1, true) hides the function that calls it, or the caller of that function in executors that count from 0

**How to fix:** Accept a number as the first argument and find the function with lua\_getinfo. Luau counts the caller of a C function as level 1. Athena counts it as level 0. Say in your docs which rule you use

</details>
<details>
<summary>hides newcclosure functions</summary>

**Expected:** no stack level gives a hidden function that newcclosure made

**How to fix:** Store the mark for each Closure pointer, so it works without a proto. C frames are visible in debug.info too

</details>
<details>
<summary>a hidden function works as before</summary>

**Expected:** arguments, results, yields and errors of a hidden function do not change

**How to fix:** Change only the code that looks up stack levels. Do not remove the CallInfo of the function and do not wrap the function

</details>
<details>
<summary>returns nothing</summary>

**Expected:** the call has no return value

**How to fix:** Return 0 from the C function

</details>
<details>
<summary>rejects bad targets</summary>

**Expected:** nil, a string, a table and a negative level raise an error

**How to fix:** Accept only LUA\_TFUNCTION and LUA\_TNUMBER, and check that the level is not negative and exists

</details>
<!-- checks:end -->

## See also

- [`isstackhidden`](isstackhidden.md): tells whether setstackhidden hides a function
- [`trampoline_call`](trampoline_call.md): calls a function with a fake call stack and a chosen thread context
- [`debug.getcallstack`](../Debug/debug.getcallstack.md): returns the functions that run now, from the inner one to the outer one
- [`debug.info`](../Debug/debug.info.md): returns facts about a function or about a level of the call stack
