# iscclosure

Tells whether a function is native code. Scripts check it before they read constants or upvalues, because a C function has none that they can use.

**Standard** | [Closures](../README.md#closures)

## Syntax

```luau
iscclosure(Target: (...any) -> ...any): boolean
```

## Example

```luau
local function Greet()
    return "hello"
end

print(iscclosure(math.abs)) --> true
print(iscclosure(Greet)) --> false
print(iscclosure(newcclosure(Greet))) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to check |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsNative` | `boolean` | `true` for a C function, `false` for a Luau function |

## Behavior

- `true` for library functions such as `math.abs`, for engine methods such as `game.GetService`, for results of `newcclosure` and for results of `coroutine.wrap`.
- `false` for each function that comes from Luau source, also from `loadstring`.
- The result is always the opposite of `islclosure`.
- The name, the chunk name and the environment of the function do not change the result.

Executors differ for their own functions, because an executor can write some of them in Luau.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error on most executors. `false` is also accepted, `true` is wrong. |

## How to build it

Check the type with `luaL_checktype(L, 1, LUA_TFUNCTION)`, then push `clvalue(luaA_toobject(L, 1))->isC` with `lua_pushboolean`. The API function `lua_iscfunction` reads the same field.

Give the type that the function has, and not the one that it should have. finalUNC compares the answer with the `debug.info` of a game script, also for a function from `newcclosure`. If your `newcclosure` makes a Luau function, `false` is the correct answer here.

Do not compare `debug.info(Target, "s")` with `[C]`. A script can load a chunk with the name `=[C]`, and its functions then show the source `[C]`. Do not test with `setfenv` or with a list of known functions.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"iscclosure"}}
```

**Core checks (4)**

<details>
<summary>true for native functions</summary>

**Expected:** true for math.abs, string.len and the engine method game.GetService

**How to fix:** Read isC of the Closure and push it with lua\_pushboolean. Do not push 1 or 0 as a number

</details>
<details>
<summary>false for Luau functions</summary>

**Expected:** false for a normal function and for a function with a variable number of arguments

**How to fix:** Read isC of the Closure. Return false and not nil

</details>
<details>
<summary>agrees with a game script</summary>

**Expected:** for native functions, functions of the script and a function from newcclosure, the answer is the one that debug.info of a game script gives with the source \[C\]

**How to fix:** Read isC of the Closure that you get. A list of your own wrappers says what a function should be, and not what it is

</details>
<details>
<summary>true for newcclosure functions</summary>

**Expected:** true for a function that newcclosure made, and false for the function inside

**How to fix:** newcclosure must make a real C closure. Then isC is right and iscclosure needs no list of exceptions

</details>

**Edge cases (4)**

<details>
<summary>true for coroutine.wrap functions</summary>

**Expected:** true for the function that coroutine.wrap returns, because the VM makes a C closure for it

**How to fix:** Read isC. A list of known library functions misses C closures that the VM makes later

</details>
<details>
<summary>ignores the chunk name</summary>

**Expected:** false for a Luau function whose source name is \[C\]

**How to fix:** Do not compare the source from debug.info with "\[C\]". A script can load a chunk with the name "=\[C\]". Read isC

</details>
<details>
<summary>ignores the environment</summary>

**Expected:** false for a Luau function after setfenv gave it an empty environment

**How to fix:** Do not use setfenv or getfenv to find the type. Both depend on the environment and not on the type of the closure

</details>
<details>
<summary>never true for other values</summary>

**Expected:** false or an error for nil, a number, a string and a table

**How to fix:** Check the type with luaL\_checktype(L, 1, LUA\_TFUNCTION) before you read the closure. Without the check, you read isC from the memory of another object

</details>
<!-- checks:end -->

## See also

- [`islclosure`](islclosure.md): tells whether a function is Luau code
- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`isnewcclosure`](isnewcclosure.md): tells whether newcclosure made the function
