# setnamecallmethod

Changes the method name of the `__namecall` call that runs now. A hook can turn one method into another before it calls the original.

**Extended** | Metatable | Also: `set_namecall_method`

## Syntax

```luau
setnamecallmethod(Method: string): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Method` | string | The new method name. |

## Returns

Nothing.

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

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| changes the current method name | Core | getnamecallmethod returns the new name inside the same metamethod call | Write the string to L->namecall. The field needs a TString, so take the string from the Luau stack or from luaS_new, and not a char pointer |
| the engine runs the new method | Core | after setnamecallmethod("GetFullName"), the __namecall function that Luau itself calls for an Instance runs GetFullName | Write to L->namecall. The engine reads this field with lua_namecallatom, so a name that only your own getnamecallmethod or a wrapper of __namecall knows does not change the method |
| the metamethod of game uses the new name | Core | the __namecall metamethod of game runs GetFullName after setnamecallmethod("GetFullName") | Change L->namecall itself. A saved name that only getnamecallmethod reads does not reach the engine, because the engine calls lua_namecallatom |
| changes only the current call | Strict | the next colon call has its own method name again | Do not keep the new name in a variable that has priority over L->namecall. The VM writes that field at each colon call |
| changes only the calling thread | Strict | a thread that changed the name and then yielded still has that name after another thread made a colon call | Write to the lua_State that calls you, and call luaC_threadbarrier(L) before the write, so the collector keeps the string while the thread waits |
| wrong argument does no damage | Strict | a call with a table raises an error or does nothing, and the method name stays | Start with luaL_checktype(L, 1, LUA_TSTRING). Without it, the pointer of another object goes into L->namecall |
<!-- checks:end -->

## See also

- [`getnamecallmethod`](getnamecallmethod.md): reads the name
- [`hookmetamethod`](../Closures/hookmetamethod.md): installs the hook
- Volt docs: <https://volt.rs/docs/metatable/setnamecallmethod>
