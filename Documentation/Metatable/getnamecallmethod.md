# getnamecallmethod

Tells a `__namecall` metamethod which method was called. A hook on `game` needs it to see the difference between `FireServer` and `Destroy`.

**Standard** | Metatable | Also: `get_namecall_method`

## Syntax

```luau
getnamecallmethod(): string?
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Method` | string? | The name after the colon, such as `FireServer`. `nil` if the thread has no method name. |

## Behavior

- `Object:Method(...)` on a userdata runs `__namecall` of its metatable. The method name is not an argument, so this function is the way to get it.
- It works in each `__namecall` metamethod, with or without a hook, and also in the functions that the metamethod calls.
- Each thread has its own method name, and it stays after a yield.
- A table never uses `__namecall`. `Table:Method()` is a normal index and a call.
- After the metamethod returned, some executors give `nil` and others the last name.

> [!TIP]
> Save the name on the first line of your hook. A colon call on another Instance inside the hook replaces it.

## Errors

None. Without a method name, the function returns `nil`.

## Example

```luau
local Proxy = newproxy(true)

getmetatable(Proxy).__namecall = function(Self, ...)
    return getnamecallmethod(), ...
end

print(Proxy:SayHello("friend")) --> SayHello friend
```

## Notes for executor developers

For each colon call on a userdata, the VM stores the name in `L->namecall`. The C API can read that field:

```cpp
static int getnamecallmethod(lua_State* L)
{
    if (const char* Name = lua_namecallatom(L, nullptr))
        lua_pushstring(L, Name);
    else
        lua_pushnil(L);
    return 1;
}
```

**Common mistakes**

- A C++ global that your hook of `game` fills. It is wrong for each other userdata, and wrong as soon as two threads make calls.
- No test for `NULL`. A new thread has no name, and the string functions crash.
- A `newcclosure` wrapper that runs the Luau function in another `lua_State`. That state has an empty field, so copy it first: `Inner->namecall = L->namecall`.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the method name | Core | inside a __namecall metamethod the result is the name after the colon, and no hook is needed | Push the text from lua_namecallatom(L, nullptr), which reads L->namecall. A name that only your own hook of game's __namecall saves is missing for other userdata |
| follows each call | Core | two calls with different method names give two different results | Read L->namecall at each call. Do not save the first name |
| leaves the arguments alone | Strict | the metamethod receives the object and each argument, and a text argument is not taken as the method name | Read the name from L->namecall, not from the stack, and leave the stack of the caller as it is |
| returns nil without a method | Strict | a new thread that never used a colon call gets nil, and there is no error | lua_namecallatom returns NULL when L->namecall is empty. Test for NULL and push nil, because luaS_new and strlen crash on NULL |
| keeps one name for each thread | Strict | a metamethod that yields still gets its own method name after another thread made a different colon call | Use the namecall field of the lua_State that calls you. One C++ global for all threads holds the name of the last call |
| works in a function that the metamethod calls | Strict | a helper function and pcall inside the metamethod get the same method name | Read the field of the running lua_State. Do not search a fixed stack level for the __namecall function |
| works inside newcclosure | Strict | a __namecall metamethod that newcclosure wrapped gets the method name | If the wrapper runs the Luau function in another lua_State, copy the field first with Inner->namecall = L->namecall. Hooks are usually wrapped in this way |
<!-- checks:end -->

## See also

- [`setnamecallmethod`](setnamecallmethod.md): changes the name
- [`hookmetamethod`](../Closures/hookmetamethod.md): installs the hook that needs it
- [`newcclosure`](../Closures/newcclosure.md): the usual wrapper of a hook
- sUNC: <https://docs.sunc.su/Metatable/getnamecallmethod/>
