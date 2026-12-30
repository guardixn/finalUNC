# filtergc

Searches the live Luau heap for functions or tables that match each given condition. It is faster and safer than a loop over `getgc`, because only the matches reach your script.

**Standard** | [Environment](../README.md#environment)

## Syntax

```luau
filtergc(FilterType: "function" | "table", Options: {[string]: any}, ReturnOne: boolean?): any
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"filtergc"}}
```

**Core checks (7)**

<details>
<summary>gives a list of matches</summary>

**Expected:** without ReturnOne the result is a list that has the matching function, and an empty list if nothing matches

**How to fix:** Make the result table before the search and return it in each case, also when it is empty. Skip an object only if isdead(g, o) is true, because a new object is white and still alive

</details>
<details>
<summary>gives the match itself with ReturnOne</summary>

**Expected:** with true as the third argument the result is the matching function or table, or nil if nothing matches

**How to fix:** If ReturnOne is true, push the first match and stop the search. Do not put it into a list, and push nil if the search ends without a match

</details>
<details>
<summary>each function condition must match</summary>

**Expected:** a function is a result only if its exact name and its upvalues match

**How to fix:** Reject the function at the first condition that fails. Compare the whole name, with upper and lower case. Do not accept a function because one of the conditions matches

</details>
<details>
<summary>finds a function of the game</summary>

**Expected:** a search by name finds a function of a game script, without IgnoreExecutor. In the finalUNC lobby it is one that no global and no module leads to

**How to fix:** Search all objects of the Luau state, not only those that executor threads made. If the list is empty, check how you read the name of a Proto

</details>
<details>
<summary>finds a table of the game</summary>

**Expected:** a search by key or by value finds a table that the executor did not see. In the finalUNC lobby only an upvalue of a game script holds it

**How to fix:** Walk the whole heap of the Luau state. A hook on setmetatable or on require sees only a few of the tables

</details>
<details>
<summary>each table option finds a table</summary>

**Expected:** Keys, Values, KeyValuePairs and Metatable each find a table that matches

**How to fix:** Read each option by its documented name. For Values look in the array part and in the hash part of the LuaTable. For Metatable compare its metatable pointer

</details>
<details>
<summary>each table condition must match</summary>

**Expected:** a table is a result only if it has all listed keys and values and matches each other option

**How to fix:** Reject the table at the first item or option that fails. Do not accept a table because one key or one option matches

</details>

**Edge cases (15)**

<details>
<summary>each listed upvalue must match</summary>

**Expected:** a function that has only one of two listed upvalues is not a result

**How to fix:** For each item of Upvalues search all slots of uprefs, and reject the function if one item is missing. Do not stop at the first item that matches

</details>
<details>
<summary>skips executor functions by default</summary>

**Expected:** a function of an executor script is a result only with IgnoreExecutor = false

**How to fix:** Read the option by the name IgnoreExecutor of sUNC. Treat a missing option as true, and use the same test as isexecutorclosure. lua\_toboolean gives false for nil, so check for nil first

</details>
<details>
<summary>finds functions of the engine</summary>

**Expected:** a search for the name of math.noise finds that C function, without IgnoreExecutor

**How to fix:** For a C function read the name from c.debugname. A C function has no Proto, so do not read l.p, and do not skip all functions with isC

</details>
<details>
<summary>reads the current upvalue</summary>

**Expected:** if a captured variable changed, the new value matches and the old value does not

**How to fix:** A captured variable that can change is an UpVal object. If ttype of the slot in uprefs is LUA\_TUPVAL, compare the value at upval-\>v

</details>
<details>
<summary>a key exists while its value is not nil</summary>

**Expected:** a key with the value false matches, and a key that was set to nil does not

**How to fix:** A removed key stays in its LuaNode with a nil value until the next rehash. Require ttisnil to be false for the value, and do not use lua\_toboolean because false is a value

</details>
<details>
<summary>searches raw data without metamethods</summary>

**Expected:** inherited keys do not match, objects are equal only by identity, and no metamethod runs

**How to fix:** Read with luaH\_get and compare with luaO\_rawequalObj. lua\_getfield and lua\_equal call \_\_index and \_\_eq of tables that belong to the game

</details>
<details>
<summary>leaves out its own option tables</summary>

**Expected:** the KeyValuePairs table of the call is not a result, although it has all pairs

**How to fix:** Skip the pointers of the options table and of the tables in it. If not, a search with ReturnOne can return the KeyValuePairs table that the script passed

</details>
<details>
<summary>finds a table from a table literal</summary>

**Expected:** with ReturnOne the result is a table that a script made, not the hidden template that the compiler stores for the literal

**How to fix:** Skip each table in the constants of a Proto (l.p-\>k). LOP\_DUPTABLE copies such a template for each run of the literal, so a script that changes the template changes all later tables

</details>
<details>
<summary>finds a function by its constants</summary>

**Expected:** all listed constants must be in the function, in any order, and the function can have more

**How to fix:** Search each item in l.p-\>k\[0 .. sizek-1\]. Do not compare positions and do not require the same number of constants

</details>
<details>
<summary>finds a function by its hash</summary>

**Expected:** the hash from getfunctionhash finds the function, and a different hash does not

**How to fix:** Compute the hash of each Luau function with the same code as getfunctionhash, and compare the complete text

</details>
<details>
<summary>leaves out functions that do not exist yet</summary>

**Expected:** a function inside a function that never ran is no match for its name. After the outer function ran, it is

**How to fix:** Search the closures in the heap. If you search each Proto and make a closure for a match, scripts get a function without upvalues that the game never made

</details>
<details>
<summary>an empty filter matches every function</summary>

**Expected:** a call with an empty table gives a list that is not empty

**How to fix:** Start with a match and let each given option remove it. If no option is there, nothing removes it

</details>
<details>
<summary>finds a value that is not equal to itself</summary>

**Expected:** a function with NaN as an upvalue, or as a constant, is found by Upvalues and Constants with NaN

**How to fix:** Compare numbers by their bits, or treat two NaN values as equal. luaO\_rawequalObj uses ==, and NaN == NaN is false

</details>
<details>
<summary>rejects wrong arguments</summary>

**Expected:** an unknown filter type and options that are not a table raise an error

**How to fix:** Compare the first argument with the two valid names and call luaL\_checktype(L, 2, LUA\_TTABLE) before the search. An empty result hides a typing mistake from the script author

</details>
<details>
<summary>extra options filter too</summary>

**Expected:** if the executor has UpvalueCount, ConstantCount, ProtoCount, ParameterCount, IsVariadic, IsCClosure, StartLine, Source or Environment, the correct value finds the function

**How to fix:** Compare with isC, nupvalues and env of the closure, and with sizek, sizep, numparams, is\_vararg, linedefined and the short source of its Proto. debug.info(Function, "sla") gives the correct source, start line and parameters

</details>
<!-- checks:end -->

## See also

- [`getgc`](getgc.md): the whole list
- [`getfunctionhash`](../Closures/getfunctionhash.md): makes the value for `Hash`
- [`debug.getconstants`](../Debug/debug.getconstants.md): shows what you can search for
- sUNC: <https://docs.sunc.io/Environment/filtergc/>
- Volt docs: <https://volt.rs/docs/environment/filtergc>
