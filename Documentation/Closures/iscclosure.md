# iscclosure

Tells whether a function is native code. Scripts check it before they read constants or upvalues, because a C function has none that they can use.

**Standard** | Closures

## Syntax

```luau
iscclosure(Target: (...any) -> ...any): boolean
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

## Example

```luau
local function Greet()
    return "hello"
end

print(iscclosure(math.abs)) --> true
print(iscclosure(Greet)) --> false
print(iscclosure(newcclosure(Greet))) --> true
```

## Notes for executor developers

Check the type with `luaL_checktype(L, 1, LUA_TFUNCTION)`, then push `clvalue(luaA_toobject(L, 1))->isC` with `lua_pushboolean`. The API function `lua_iscfunction` reads the same field.

Give the type that the function has, and not the one that it should have. finalUNC compares the answer with the `debug.info` of a game script, also for a function from `newcclosure`. If your `newcclosure` makes a Luau function, `false` is the correct answer here.

Do not compare `debug.info(Target, "s")` with `[C]`. A script can load a chunk with the name `=[C]`, and its functions then show the source `[C]`. Do not test with `setfenv` or with a list of known functions.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for native functions | Core | true for math.abs, string.len and the engine method game.GetService | Read isC of the Closure and push it with lua_pushboolean. Do not push 1 or 0 as a number |
| false for Luau functions | Core | false for a normal function and for a function with a variable number of arguments | Read isC of the Closure. Return false and not nil |
| agrees with a game script | Core | for native functions, functions of the script and a function from newcclosure, the answer is the one that debug.info of a game script gives with the source [C] | Read isC of the Closure that you get. A list of your own wrappers says what a function should be, and not what it is |
| true for newcclosure functions | Core | true for a function that newcclosure made, and false for the function inside | newcclosure must make a real C closure. Then isC is right and iscclosure needs no list of exceptions |
| true for coroutine.wrap functions | Strict | true for the function that coroutine.wrap returns, because the VM makes a C closure for it | Read isC. A list of known library functions misses C closures that the VM makes later |
| ignores the chunk name | Strict | false for a Luau function whose source name is [C] | Do not compare the source from debug.info with "[C]". A script can load a chunk with the name "=[C]". Read isC |
| ignores the environment | Strict | false for a Luau function after setfenv gave it an empty environment | Do not use setfenv or getfenv to find the type. Both depend on the environment and not on the type of the closure |
| never true for other values | Strict | false or an error for nil, a number, a string and a table | Check the type with luaL_checktype(L, 1, LUA_TFUNCTION) before you read the closure. Without the check, you read isC from the memory of another object |
<!-- checks:end -->

## See also

- [`islclosure`](islclosure.md): tells whether a function is Luau code
- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`isnewcclosure`](isnewcclosure.md): tells whether newcclosure made the function
