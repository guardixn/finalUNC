# islclosure

Tells whether a function is Luau code. It is the opposite of `iscclosure`, and the usual guard before `debug.getconstants` and `debug.getprotos`.

**Standard** | [Closures](../README.md#closures)

## Syntax

```luau
islclosure(Target: (...any) -> ...any): boolean
```

## Example

```luau
local function Greet()
    return "hello"
end

print(islclosure(Greet)) --> true
print(islclosure(math.abs)) --> false
print(islclosure(newcclosure(Greet))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to check |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsLuau` | `boolean` | `true` for a Luau function, `false` for a C function |

## Behavior

- `true` for each function that comes from Luau source, also from `loadstring`.
- `false` for library functions such as `math.abs`, for engine methods such as `game.GetService`, for results of `newcclosure` and for results of `coroutine.wrap`.
- The result is always the opposite of `iscclosure`.
- The name, the chunk name and the environment of the function do not change the result.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error on most executors. `false` is also accepted, `true` is wrong. |

## How to build it

Check the type with `luaL_checktype(L, 1, LUA_TFUNCTION)`, then push the opposite of `isC` with `lua_pushboolean`. The API function `lua_isLfunction` does the same.

Give the type that the function has, and not the one that it should have. finalUNC compares the answer with the `debug.info` of a game script, also for a function from `newcclosure`.

Check the type first. `not iscclosure(Value)` gives `true` for a table or for `nil`, and scripts then read a value that is not a closure.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"islclosure"}}
```

**Core checks (4)**

<details>
<summary>true for Luau functions</summary>

**Expected:** true for a normal function and for a function with a variable number of arguments

**How to fix:** Read isC of the Closure and push the opposite with lua\_pushboolean. Do not push 1 or 0 as a number

</details>
<details>
<summary>false for native functions</summary>

**Expected:** false for math.abs, string.len and the engine method game.GetService

**How to fix:** Read isC of the Closure. Return false and not nil

</details>
<details>
<summary>agrees with a game script</summary>

**Expected:** for native functions, functions of the script and a function from newcclosure, the answer is the one that debug.info of a game script gives with the source \[C\]

**How to fix:** Read isC of the Closure that you get. A list of your own wrappers says what a function should be, and not what it is

</details>
<details>
<summary>false for newcclosure functions</summary>

**Expected:** false for a function that newcclosure made, and true for the function inside

**How to fix:** newcclosure must make a real C closure. Then isC is right and islclosure needs no list of exceptions

</details>

**Edge cases (4)**

<details>
<summary>false for coroutine.wrap functions</summary>

**Expected:** false for the function that coroutine.wrap returns, because the VM makes a C closure for it

**How to fix:** Read isC. A check for "made by this script" gives a wrong result for C closures that the VM makes later

</details>
<details>
<summary>ignores the chunk name</summary>

**Expected:** true for a Luau function whose source name is \[C\]

**How to fix:** Do not compare the source from debug.info with "\[C\]". A script can load a chunk with the name "=\[C\]". Read isC

</details>
<details>
<summary>ignores the environment</summary>

**Expected:** true for a Luau function after setfenv gave it an empty environment

**How to fix:** Do not use setfenv or getfenv to find the type. Both depend on the environment and not on the type of the closure

</details>
<details>
<summary>never true for other values</summary>

**Expected:** false or an error for nil, a number, a string and a table

**How to fix:** Check the type with luaL\_checktype(L, 1, LUA\_TFUNCTION) first. A plain "not iscclosure" gives true for values that are not functions

</details>
<!-- checks:end -->

## See also

- [`iscclosure`](iscclosure.md): tells whether a function is native code
- [`newlclosure`](newlclosure.md): wraps any function in a new Luau closure that calls it
- [`debug.getconstants`](../Debug/debug.getconstants.md): returns the constants of a Luau function by index
