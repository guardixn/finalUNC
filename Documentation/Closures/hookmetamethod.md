# hookmetamethod

Replaces one metamethod of an object and gives you a function that still runs the original. Scripts use it mostly on `game`, to see or change the property reads and the method calls of all Instances.

**Standard** | Closures | Also named `hook_meta_method`

## Syntax

```luau
hookmetamethod(Object: {[any]: any} | Instance | userdata, Metamethod: string, Hook: (...any) -> ...any, ArgumentGuard: boolean?, Filter: Filter?): (...any) -> ...any
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `{[any]: any}`, `Instance` or `userdata` | An object with a metatable |
| `Metamethod` | `string` | The full name with both underscores, such as `"__index"` |
| `Hook` | `(...any) -> ...any` | The function that runs in place of the metamethod |
| `ArgumentGuard` | `boolean?` | `true` sends calls with wrong arguments straight to the original. Lynx and Madium have it, with `true` as the default. Athena accepts it and ignores it. |
| `Filter` | `Filter?` | A [call filter](getfilter.md). Only calls that it matches run the hook. Athena, Lynx and Madium have this parameter. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Original` | `(...any) -> ...any` | A function with the behavior from before this call. Call it in the hook to continue, and pass it to `hookmetamethod` later to restore. |

## Behavior

- The operation that triggers the metamethod runs the hook, and the result of the hook is the result of the operation.
- The hook gets the same arguments that Luau gives to the metamethod. For `__namecall` and `__call`, all arguments and all results are kept, also `nil`.
- A `__metatable` field does not stop the hook.
- All Instances share one metatable. A hook on `game` sees every Instance, in every script of the same Lua state. Compare the first argument with `rawequal` and pass all other calls to the original.
- `__index` and `__newindex` of a table run only for keys that the table does not have.
- In a `__namecall` hook, `getnamecallmethod` gives the method name.
- A `__namecall` hook on `game` runs for each method call of the game. A filter keeps the calls that you do not want out of your Luau code.
- To restore, call `hookmetamethod` again with the returned function. If you stacked hooks, restore the newest one first.
- For a Luau metamethod, the hook must not have more upvalues than the metamethod. Wrap the hook in `newcclosure` if it needs more.

Executors differ in some details. Madium documents only userdata and Instances as the object. sUNC documents tables, Instances and userdata, and finalUNC follows sUNC.

## Errors

| When | What happens |
| --- | --- |
| `Object` has no metatable | An error, or `nil` on some executors |
| `Hook` is not a function | An error, or `nil` on some executors |

## Example

```luau
local Folder = Instance.new("Folder")
Folder.Name = "Real"

local Original
Original = hookmetamethod(game, "__index", function(Self, Key)
    if rawequal(Self, Folder) and Key == "Name" then
        return "Hooked"
    end

    return Original(Self, Key)
end)

print(Folder.Name) --> Hooked
print(Folder.ClassName) --> Folder

hookmetamethod(game, "__index", Original)
print(Folder.Name) --> Real
```

## Notes for executor developers

You can write this function in Luau if `hookfunction` and `getrawmetatable` are correct. Get the raw metatable, read the field with `rawget`, and call `hookfunction` on the closure that you find.

- **Patch the closure and not the table.** If you write a new function into the metatable, old references to the metamethod still run the original. The `==` operator also stops working between objects of two metatables that shared one `__eq` function.
- **Read the real metatable.** `lua_getmetatable` gives it. The global `getmetatable` gives the `__metatable` field.
- **Copy before you patch.** The returned function must be a clone of the old closure. If you return the closure that you patched, the hook calls itself until the stack is full.
- **Direct userdata access.** `luau_load` turns a property read, a property write or a method call into `GETUDATAKS`, `SETUDATAKS` or `NAMECALLUDATA` if its name has an atom. These instructions call the functions in `global_State.udatadirect[tag]` and never enter the metamethod. `GETTABLEKS` also asks the table in `udatadirectfields[tag]` first. If the client registers such functions, clear both while a hook is active.
- **Yields.** `BindableFunction:Invoke` and `WaitForChild` yield inside `__namecall`. The C function that you install needs a continuation, and it must return the yield status.
- **Method name.** The name is in `L->namecall`. Every namecall replaces it. Do not make one between the call and the hook, or between the hook and the original.
- **Call sites that are warm.** Code that already ran many times must also see the hook. finalUNC runs a read and a method call 200 times before it hooks them.

finalUNC does not trust the script side alone. In the lobby, a script of the game reads a property and tells the server which value it got. In other games, finalUNC waits until a script of the game runs the hook.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| runs the hook of a table | Core | a read of a missing field calls the hook, and the read gives the result of the hook | Find the closure in the raw metatable under the full name, such as __index, and run hookfunction on that closure |
| returns the original metamethod | Core | the returned function gives the result of the old metamethod while the hook is active | Clone the closure before you patch it, and return the clone. The patched closure itself runs the hook, so a call of it from the hook never ends |
| restores with the returned function | Core | a second hookmetamethod call with the returned function brings the old behavior back | Accept your own clone of the original as a hook. Check that the clone does not lead back to the patched closure |
| works on a locked metatable | Core | a __metatable field does not stop the hook, also if a game script made the object. getmetatable still gives that field | Read the metatable pointer of the object with lua_getmetatable or getrawmetatable. The getmetatable function of the script gives the __metatable field and not the real table |
| hooks __index of all Instances through game | Core | a hook on game sees the property read of another Instance, and all other reads give the real value | All Instances share one metatable. Hook the C closure in its __index field, and keep the C function, the continuation and the upvalues of that closure in the clone |
| hooks __namecall of all Instances through game | Core | a method call on the filtered Instance gives the result of the hook, and another Instance gives the real result | The colon syntax uses __namecall and not __index. Hook the closure in the __namecall field in the same way as for __index |
| keeps the method name for the hook and the original | Strict | getnamecallmethod gives the method name in the hook, and the original runs the same method | The method name is in L->namecall. Do not make a namecall before the hook or before the original, and copy the field if you run the hook on another thread |
| hooks a call site that is already in use | Strict | code that already read the property and called the method many times also sees the hook | luau_load can turn property reads and method calls into GETUDATAKS, SETUDATAKS and NAMECALLUDATA. They call the functions in global_State.udatadirect of the userdata tag and never enter the metamethod. Clear these pointers while a hook is active |
| keeps all arguments and results | Strict | nil values and the exact number of values stay the same for __call and for __namecall | Forward lua_gettop values to the hook and return LUA_MULTRET results. Do not stop at the first nil and do not remove nil values at the end |
| works for every other metamethod | Strict | operators, comparisons, loops, tostring and field writes give their operands to the hook and use its result | Accept each metamethod name, not only __index and __namecall. The metatable field with that name holds a normal closure |
| changes the function and not the metatable | Strict | a frozen metatable works and keeps the same function, and an older reference to that function also runs the hook | Do not write the hook into the metatable with lua_setfield. Patch the closure in place, as hookfunction does. A new function in the field also breaks == between objects of two metatables |
| stacks two hooks | Strict | the second hook gets the first hook as its original, and each restore removes one layer | Clone the present behavior for each new hook. Do not keep one original for each function, because the second hook then skips the first |
| accepts Luau and C functions on both sides | Strict | a newcclosure result works as the metamethod and as the hook | For a C target, replace c.f and c.cont. For a Luau target with a C hook, make a small Luau closure that calls the hook. Never copy fields between the l and c parts of a Closure |
| lets the original yield | Core | a method that waits for a frame returns all its results through a hook that only calls the original | Give the C function that you install a continuation (cont), and return the yield status of the call. Without it, methods such as Invoke and WaitForChild fail or return too early |
| a copied hook goes on and off | Strict | three rounds with a clone of one newcclosure hook, and then with the original, run the hook three times | Remote spies turn their hook on and off like this. Do not keep a layer when a script puts the original back, and let the clone find the wrapped function |
| a game script runs the hook | Core | a property that a game script reads enters the hook. In the lobby, the script tells the server which value it got: the one of the hook, and the real one after the restore | Hook the closure in the metatable that the game uses. If your scripts have their own copy of the metatable, the game never runs the hook |
| a game script runs hooks for writes and methods | Strict | a script of the lobby writes a property and calls GetAttribute, and the server confirms that both went through the hook | Treat __newindex and __namecall like __index. All three are C closures in the one metatable of all Instances |
| a call filter limits the hook | Strict | with a filter as the fifth argument, only Folder:IsA() runs the hook, and Folder:GetChildren() does not. An executor without filters skips the check | Install the function that getfilter would make from the filter, the original and the hook. The filter then answers in native code for the thousands of method calls that do not match |
| refuses a hook that it cannot install | Strict | an object without a metatable or a hook that is not a function gives an error or nil, never a function | Check with luaL_checktype that the hook is a function, and raise an error if lua_getmetatable finds nothing |
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`checkcaller`](checkcaller.md): tells whether the current code runs on an executor thread, so a hook can separate your calls from game calls
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`NamecallFilter.new`](NamecallFilter.new.md): makes a call filter that matches when a method with a given name is called
- [`getnamecallmethod`](../Metatable/getnamecallmethod.md): returns the name of the method that called the __namecall metamethod
- [`getrawmetatable`](../Metatable/getrawmetatable.md): returns the real metatable of a value, even when a __metatable field locks it
