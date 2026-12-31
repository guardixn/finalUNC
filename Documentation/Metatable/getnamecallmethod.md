# getnamecallmethod

Tells a `__namecall` metamethod which method was called. A hook on `game` needs it to see the difference between `FireServer` and `Destroy`.

**Standard** | [Metatable](../README.md#metatable) | Also named `get_namecall_method`

## Syntax

```luau
getnamecallmethod(): string?
```

## Example

```luau
local Proxy = newproxy(true)

getmetatable(Proxy).__namecall = function(Self, ...)
    return getnamecallmethod(), ...
end

print(Proxy:SayHello("friend")) --> SayHello friend
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"getnamecallmethod"}}
```

**Core checks (3)**

<details>
<summary>returns the method name</summary>

**Expected:** inside a \_\_namecall metamethod the result is the name after the colon, and no hook is needed

**How to fix:** Push the text from lua\_namecallatom(L, nullptr), which reads L-\>namecall. A name that only your own hook of game's \_\_namecall saves is missing for other userdata

</details>
<details>
<summary>follows each call</summary>

**Expected:** two calls with different method names give two different results

**How to fix:** Read L-\>namecall at each call. Do not save the first name

</details>
<details>
<summary>names the method that a game script calls</summary>

**Expected:** in a \_\_namecall hook, the name is GetAttribute while a game script calls this method, and the game script gets the text of the hook

**How to fix:** Read the method name of the thread that runs the hook. In a call of the game, this is the thread of the game script

</details>

**Edge cases (6)**

<details>
<summary>leaves the arguments alone</summary>

**Expected:** the metamethod receives the object and each argument, and a text argument is not taken as the method name

**How to fix:** Read the name from L-\>namecall, not from the stack, and leave the stack of the caller as it is

</details>
<details>
<summary>returns nil without a method</summary>

**Expected:** a new thread that never used a colon call gets nil, and there is no error

**How to fix:** lua\_namecallatom returns NULL when L-\>namecall is empty. Test for NULL and push nil, because luaS\_new and strlen crash on NULL

</details>
<details>
<summary>keeps one name for each thread</summary>

**Expected:** a metamethod that yields still gets its own method name after another thread made a different colon call

**How to fix:** Use the namecall field of the lua\_State that calls you. One C++ global for all threads holds the name of the last call

</details>
<details>
<summary>works in a function that the metamethod calls</summary>

**Expected:** a helper function and pcall inside the metamethod get the same method name

**How to fix:** Read the field of the running lua\_State. Do not search a fixed stack level for the \_\_namecall function

</details>
<details>
<summary>works inside newcclosure</summary>

**Expected:** a \_\_namecall metamethod that newcclosure wrapped gets the method name

**How to fix:** If the wrapper runs the Luau function in another lua\_State, copy the field first with Inner-\>namecall = L-\>namecall. Hooks are usually wrapped in this way

</details>
<details>
<summary>keeps the casing of the script</summary>

**Expected:** for findFirstChild and FindFirstChild, the result has exactly the letters that the script wrote

**How to fix:** Push the text of L-\>namecall as it is. A lookup in the list of the real methods gives the official casing, and a hook that compares names then works in another way

</details>
<!-- checks:end -->

## See also

- [`setnamecallmethod`](setnamecallmethod.md): changes the name
- [`hookmetamethod`](../Closures/hookmetamethod.md): installs the hook that needs it
- [`newcclosure`](../Closures/newcclosure.md): the usual wrapper of a hook
- sUNC: <https://docs.sunc.su/Metatable/getnamecallmethod/>
