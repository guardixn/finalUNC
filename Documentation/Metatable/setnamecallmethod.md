# setnamecallmethod

Changes the method name of the `__namecall` call that runs now. A hook can turn one method into another before it calls the original.

**Extended** | [Metatable](../README.md#metatable) | Also named `set_namecall_method`

## Syntax

```luau
setnamecallmethod(Method: string): ()
```

## Example

```luau
local Folder = Instance.new("Folder")
local Original = getrawmetatable(game).__namecall
local Proxy = newproxy(true)

Folder.Name = "Sample"

getmetatable(Proxy).__namecall = function()
    setnamecallmethod("GetFullName")

    return Original(Folder)
end

print(Proxy:Anything()) --> Sample
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Method` | string | The new method name. |

## Behavior

- Use it inside a `__namecall` metamethod, before you call the original one. The engine then runs the method with the new name.
- `getnamecallmethod` gives the new name for the rest of the same call.
- Only the running thread changes, and the next colon call sets its own name.
- Outside of a metamethod, executors differ. Real ignores the call, and Athena raises an error.

## Errors

| When | What happens |
| --- | --- |
| `Method` is not a string | Athena documents an error. The other public pages do not name one. |
| No method call is active | An error in Athena, no effect in Real. |

## How to build it

Write the string to the `namecall` field of the state that calls you. The C API has no function for this:

```cpp
static int setnamecallmethod(lua_State* L)
{
    luaL_checktype(L, 1, LUA_TSTRING);
    luaC_threadbarrier(L);
    L->namecall = tsvalue(luaA_toobject(L, 1));
    return 0;
}
```

**Common mistakes**

- A `char*` in the field. The VM expects a `TString*`, and the next read crashes.
- Keeping the name in a variable that only `getnamecallmethod` reads. The engine calls `lua_namecallatom` and still runs the old method.
- No barrier. If the collector already visited the thread, it can free the new string while the thread waits.
- Writing to the wrong state, when the code runs inside a `newcclosure` wrapper that uses another thread.

## What finalUNC checks

finalUNC finds the `__namecall` function that Luau calls for an Instance through the stack of an error, and then lets it run the new method. So a wrapper around `__namecall` has no effect on the result.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setnamecallmethod"}}
```

**Core checks (3)**

<details>
<summary>changes the current method name</summary>

**Expected:** getnamecallmethod returns the new name inside the same metamethod call

**How to fix:** Write the string to L-\>namecall. The field needs a TString, so take the string from the Luau stack or from luaS\_new, and not a char pointer

</details>
<details>
<summary>the engine runs the new method</summary>

**Expected:** after setnamecallmethod("GetFullName"), the \_\_namecall function that Luau itself calls for an Instance runs GetFullName

**How to fix:** Write to L-\>namecall. The engine reads this field with lua\_namecallatom, so a name that only your own getnamecallmethod or a wrapper of \_\_namecall knows does not change the method

</details>
<details>
<summary>the metamethod of game uses the new name</summary>

**Expected:** the \_\_namecall metamethod of game runs GetFullName after setnamecallmethod("GetFullName")

**How to fix:** Change L-\>namecall itself. A saved name that only getnamecallmethod reads does not reach the engine, because the engine calls lua\_namecallatom

</details>

**Edge cases (3)**

<details>
<summary>changes only the current call</summary>

**Expected:** the next colon call has its own method name again

**How to fix:** Do not keep the new name in a variable that has priority over L-\>namecall. The VM writes that field at each colon call

</details>
<details>
<summary>changes only the calling thread</summary>

**Expected:** a thread that changed the name and then yielded still has that name after another thread made a colon call

**How to fix:** Write to the lua\_State that calls you, and call luaC\_threadbarrier(L) before the write, so the collector keeps the string while the thread waits

</details>
<details>
<summary>wrong argument does no damage</summary>

**Expected:** a call with a table raises an error or does nothing, and the method name stays

**How to fix:** Start with luaL\_checktype(L, 1, LUA\_TSTRING). Without it, the pointer of another object goes into L-\>namecall

</details>
<!-- checks:end -->

## See also

- [`getnamecallmethod`](getnamecallmethod.md): reads the name
- [`hookmetamethod`](../Closures/hookmetamethod.md): installs the hook
- Volt docs: <https://volt.rs/docs/metatable/setnamecallmethod>
