# filtergc

Searches the live Luau heap for functions or tables that match each given condition. It is faster and safer than a loop over `getgc`, because only the matches reach your script.

**Standard** | Environment

## Syntax

```luau
filtergc(FilterType: "function" | "table", Options: {[string]: any}, ReturnOne: boolean?): any
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `FilterType` | `"function"` or `"table"` | The type of object to search. |
| `Options` | {[string]: any} | The conditions. See the two tables below. |
| `ReturnOne` | boolean? | `true` returns the first match and not a list. The default is `false`. |

Options for `"function"`:

| Option | Type | A function matches if |
| --- | --- | --- |
| `Name` | string | its name is exactly this text |
| `IgnoreExecutor` | boolean | it is not a function of the executor. The default is `true`. Set `false` to include them. |
| `Constants` | {any} | it has all of these constants |
| `Upvalues` | {any} | it has all of these upvalues now |
| `Hash` | string | `getfunctionhash` gives this hash |
| `UpvalueCount`, `ConstantCount`, `ProtoCount`, `ParameterCount` | number | it has exactly this many. Only in some executors. |
| `IsCClosure`, `IsVariadic` | boolean | it is a C function, or it takes extra arguments. Only in some executors. |
| `StartLine`, `Source` | number, string | `debug.info` gives this line and this source. Only in some executors. |
| `Environment` | table | its environment is this table. Only in some executors. |

Options for `"table"`:

| Option | Type | A table matches if |
| --- | --- | --- |
| `Keys` | {any} | it has all of these keys |
| `Values` | {any} | it has all of these values, under any key |
| `KeyValuePairs` | {[any]: any} | it has all of these keys with these values |
| `Metatable` | {[any]: any} | its metatable is this table |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Matches` | {any} | Without `ReturnOne`: a new list with all matches, or an empty list. |
| `Match` | any | With `ReturnOne`: the object itself, or `nil`. If more than one object matches, you get any one of them. |

## Behavior

- All options must match, and inside a list all items must match. The object can have more than you ask for, in any order.
- The search is raw. Keys from `__index` do not count, and no metamethod runs. Another table with the same content is not equal.
- A key with the value `false` exists. A key that was set to `nil` does not.
- The option tables of your call are never results.
- `ReturnOne` never gives a hidden table template of compiled code. In a list, finalUNC reports a template as a note.
- The result for an empty `Options` table and for an unknown option is not defined.

> [!NOTE]
> `IgnoreExecutor` hides your own functions by default. In Volcano the option has the name `IgnoreVolcano`, and Synapse V3 called it `IgnoreSyn`. finalUNC uses the name that works, so with these names only one check fails.

## Errors

| When | What happens |
| --- | --- |
| `FilterType` is not `"function"` or `"table"` | The function raises an error. |
| `Options` is not a table | The function raises an error. |

## Example

```luau
local Id = tostring(math.random())
local Player = {[Id] = true, Health = 100}
local function GetPlayer()
    return Player
end

local Search = {Name = "GetPlayer", Upvalues = {Player}}

print(filtergc("table", {Keys = {Id, "Health"}}, true) == Player) --> true
print(#filtergc("table", {Keys = {Id, "Mana"}})) --> 0
print(filtergc("function", Search, true)) --> nil

Search.IgnoreExecutor = false
print(filtergc("function", Search, true) == GetPlayer) --> true
```

## Notes for executor developers

1. Read and check all options before the walk.
2. Walk the heap once with `luaM_visitgco` and compare `tt` first. Skip an object only if `isdead(g, o)` is true.
3. Stop at the first condition that fails. Test the cheap ones (`Name`, counts, `Metatable`) before the lists.
4. Skip the option tables of the call and the table templates in the constants of each Proto.

| Condition | Field |
| --- | --- |
| `Name` | `cl->l.p->debugname`, or `cl->c.debugname` for a C function |
| `Constants` | `cl->l.p->k[0 .. sizek - 1]` |
| `Upvalues` | `cl->l.uprefs[0 .. nupvalues - 1]`. If the slot has the type `LUA_TUPVAL`, read `upval->v`. |
| `Keys`, `KeyValuePairs` | `luaH_get` on the `LuaTable`. The value must not be nil. |
| `Values` | `array[0 .. sizearray - 1]` and all hash nodes |
| `Metatable` | the `metatable` pointer. `getmetatable` stops at a lock. |
| `Environment` | `cl->env` |

**Common mistakes**

- Reading `l.p` of a C function. It has no Proto, and the read crashes, so test `isC` first.
- `lua_toboolean` for `IgnoreExecutor`. A missing option means `true`, but `lua_toboolean` gives false for `nil`.
- `lua_equal` for the comparison. It runs `__eq` of game objects. Use `luaO_rawequalObj`.
- Returning a table template. A literal such as `{Health = 100}` keeps one in the constants (`LOP_DUPTABLE`), and a script that changes it breaks each later table from that code.

## What finalUNC checks

In the finalUNC lobby, a game script hides one function and one table. Each of them holds a random text that only this script and the server know, and the server says if the found text is right.

A search by name needs function names in the bytecode. If the executor loads scripts without them, the checks that use a name are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives a list of matches | Core | without ReturnOne the result is a list that has the matching function, and an empty list if nothing matches | Make the result table before the search and return it in each case, also when it is empty. Skip an object only if isdead(g, o) is true, because a new object is white and still alive |
| gives the match itself with ReturnOne | Core | with true as the third argument the result is the matching function or table, or nil if nothing matches | If ReturnOne is true, push the first match and stop the search. Do not put it into a list, and push nil if the search ends without a match |
| each function condition must match | Core | a function is a result only if its exact name and its upvalues match | Reject the function at the first condition that fails. Compare the whole name, with upper and lower case. Do not accept a function because one of the conditions matches |
| finds a function of the game | Core | a search by name finds a function of a game script, without IgnoreExecutor. In the finalUNC lobby it is one that no global and no module leads to | Search all objects of the Luau state, not only those that executor threads made. If the list is empty, check how you read the name of a Proto |
| finds a table of the game | Core | a search by key or by value finds a table that the executor did not see. In the finalUNC lobby only an upvalue of a game script holds it | Walk the whole heap of the Luau state. A hook on setmetatable or on require sees only a few of the tables |
| each listed upvalue must match | Strict | a function that has only one of two listed upvalues is not a result | For each item of Upvalues search all slots of uprefs, and reject the function if one item is missing. Do not stop at the first item that matches |
| skips executor functions by default | Strict | a function of an executor script is a result only with IgnoreExecutor = false | Read the option by the name IgnoreExecutor of sUNC. Treat a missing option as true, and use the same test as isexecutorclosure. lua_toboolean gives false for nil, so check for nil first |
| finds functions of the engine | Strict | a search for the name of math.noise finds that C function, without IgnoreExecutor | For a C function read the name from c.debugname. A C function has no Proto, so do not read l.p, and do not skip all functions with isC |
| each table option finds a table | Core | Keys, Values, KeyValuePairs and Metatable each find a table that matches | Read each option by its documented name. For Values look in the array part and in the hash part of the LuaTable. For Metatable compare its metatable pointer |
| each table condition must match | Core | a table is a result only if it has all listed keys and values and matches each other option | Reject the table at the first item or option that fails. Do not accept a table because one key or one option matches |
| reads the current upvalue | Strict | if a captured variable changed, the new value matches and the old value does not | A captured variable that can change is an UpVal object. If ttype of the slot in uprefs is LUA_TUPVAL, compare the value at upval->v |
| a key exists while its value is not nil | Strict | a key with the value false matches, and a key that was set to nil does not | A removed key stays in its LuaNode with a nil value until the next rehash. Require ttisnil to be false for the value, and do not use lua_toboolean because false is a value |
| searches raw data without metamethods | Strict | inherited keys do not match, objects are equal only by identity, and no metamethod runs | Read with luaH_get and compare with luaO_rawequalObj. lua_getfield and lua_equal call __index and __eq of tables that belong to the game |
| leaves out its own option tables | Strict | the KeyValuePairs table of the call is not a result, although it has all pairs | Skip the pointers of the options table and of the tables in it. If not, a search with ReturnOne can return the KeyValuePairs table that the script passed |
| finds a table from a table literal | Strict | with ReturnOne the result is a table that a script made, not the hidden template that the compiler stores for the literal | Skip each table in the constants of a Proto (l.p->k). LOP_DUPTABLE copies such a template for each run of the literal, so a script that changes the template changes all later tables |
| finds a function by its constants | Strict | all listed constants must be in the function, in any order, and the function can have more | Search each item in l.p->k[0 .. sizek-1]. Do not compare positions and do not require the same number of constants |
| finds a function by its hash | Strict | the hash from getfunctionhash finds the function, and a different hash does not | Compute the hash of each Luau function with the same code as getfunctionhash, and compare the complete text |
| rejects wrong arguments | Strict | an unknown filter type and options that are not a table raise an error | Compare the first argument with the two valid names and call luaL_checktype(L, 2, LUA_TTABLE) before the search. An empty result hides a typing mistake from the script author |
| extra options filter too | Strict | if the executor has UpvalueCount, ConstantCount, ProtoCount, ParameterCount, IsVariadic, IsCClosure, StartLine, Source or Environment, the correct value finds the function | Compare with isC, nupvalues and env of the closure, and with sizek, sizep, numparams, is_vararg, linedefined and the short source of its Proto. debug.info(Function, "sla") gives the correct source, start line and parameters |
<!-- checks:end -->

## See also

- [`getgc`](getgc.md): the whole list
- [`getfunctionhash`](../Closures/getfunctionhash.md): makes the value for `Hash`
- [`debug.getconstants`](../Debug/debug.getconstants.md): shows what you can search for
- sUNC: <https://docs.sunc.io/Environment/filtergc/>
- Volt docs: <https://volt.rs/docs/environment/filtergc>
