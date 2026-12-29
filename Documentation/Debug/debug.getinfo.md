# debug.getinfo

Returns a table of facts about a function or about a level of the call stack. It has more facts than `debug.info`, with the field names of Lua 5.1.

**Standard** | Debug | Also: `getinfo`

## Syntax

```luau
debug.getinfo(Target: (...any) -> ...any | number, Fields: string?): {[string]: any}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, a C function, or a level. Level 1 is the function that makes the call. |
| `Fields` | string? | Letters that select the fields, such as `"nf"`. Potassium, Athena, Lynx and Madium document it. Others ignore it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `func` | function | The function |
| `what` | string | `"Lua"` or `"C"`. Some executors give `"main"` for the main function of a script. |
| `name` | string | The name, or an empty string |
| `source` | string | The full chunk name with its `=` or `@` mark |
| `short_src` | string | The short name, equal to `debug.info(Target, "s")` |
| `currentline` | number | For a level: the line that runs now |
| `nups` | number | The number of captured variables |
| `numparams` | number | The number of fixed parameters |
| `is_vararg` | number or boolean | 1 if the function accepts `...`, else 0. Volcano documents a boolean. |

## Behavior

- For a function argument, UNC says that `currentline` is -1. Some executors give the line of the definition.
- Some executors add fields such as `linedefined`. Madium writes `nparams` in place of `numparams`, the name in UNC.
- C functions work here. This function does not need a Proto.

## Errors

| When | What happens |
| --- | --- |
| The level does not exist | `nil` in Athena, an error in Lynx. |
| `Target` is not a function and not a level | An error is usual. No document gives a rule. |

## Example

```luau
local function Add(A, B)
    return A + B
end

local Info = debug.getinfo(Add)

print(Info.what, Info.name) --> Lua Add
print(Info.numparams, Info.nups) --> 2 0
print(Info.func == Add) --> true
print(debug.getinfo(math.abs).what) --> C
```

## Notes for executor developers

1. For a level, call `lua_getinfo(L, Level, "slnauf", &ar)`. For a function, push it and use a negative index as the level.
2. Check the return value. 0 means that the level does not exist, and `ar` holds old memory.
3. Copy the fields. `ar.isvararg`, `ar.nparams` and `ar.nupvals` become `is_vararg`, `numparams` and `nups`.
4. Pop the function that the `f` option pushed into the field `func`.

**Common mistakes**

- A Luau wrapper without a correction of the level. Level 1 is then the wrapper.
- The text of the script as `source`. The field holds the chunk name.
- An error for a second argument.

## What finalUNC checks

One check reads a game function with a known number of captured variables: one of the finalUNC lobby, or `BaseOcclusion.new` of the default camera scripts of Roblox.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| describes a Luau function | Core | what is "Lua", name is the name that debug.info gives and func is the same function | Call lua_getinfo with "slnauf" and copy what, name and func. The "f" option pushes the function on the stack |
| describes a C function | Core | what is "C", short_src is "[C]" and func is the same function | Accept C closures here. Unlike getconstants, this function does not need a proto |
| level 1 is the caller | Core | debug.getinfo(1).func is the function that runs now | If the argument is a number, call lua_getinfo(L, level, ...). A Luau wrapper adds one frame, so it must add 1 to the level |
| short_src is the source that debug.info gives | Core | short_src is the same text as debug.info(Function, "s") | Copy ar.short_src. Do not return the full source or the script name |
| level 2 is the caller of the caller | Strict | debug.getinfo(2).func is the function that called the current function | Pass the level to lua_getinfo without a change. Level 0 is the C function, level 1 is its caller |
| currentline of a level is the running line | Strict | currentline is the line of the call, the same as debug.info(1, "l") on that line | Copy ar.currentline after lua_getinfo with the level. Do not return linedefined for a level |
| currentline of a function has a known value | Strict | for a function argument, currentline is -1 (UNC) or the line of the definition | A function that does not run has no current line. Return -1, or the linedefined that lua_getinfo gives |
| counts the parameters | Strict | numparams counts the fixed parameters, and is_vararg is 1 or 0 (UNC), or true or false | Copy ar.nparams to numparams and ar.isvararg to is_vararg. Prefer the number: a script that compares is_vararg with 1 fails with a boolean |
| counts the upvalues | Strict | nups is the number of captured variables, 4 for one function and 1 for another | The Luau field is ar.nupvals, but the key in the table is nups |
| source holds the full chunk name | Strict | source is a string, and it contains the chunk name that loadstring got | Copy ar.source, the chunk name with its = or @ mark. It is not the text of the script |
| accepts letters for the fields | Strict | debug.getinfo(Function, "nf") has the same name and func as the call without letters | Pass argument 2 to lua_getinfo as the list of options, or ignore it. An error stops scripts that ask for a few fields only |
| describes a function of the game | Strict | in the finalUNC lobby, a game function with 2 captured variables has nups 2 and the source that debug.info gives. In other games, the default function BaseOcclusion.new has nups 1 | Read the same Proto fields for game functions. If only this check fails, you use an encoding that fits the scripts of the executor and not the ones that Roblox loaded |
| level past the end has no result | Strict | level 10000 gives nil or an error, and never a table | Check that lua_getinfo returns 1 before you build the table. Without the check the fields hold old memory |
| table as target gives no result | Strict | a value that is not a function and not a level gives an error or nil | Check the type of argument 1 and call luaL_typeerror for all other types |
<!-- checks:end -->

## See also

- [`debug.info`](debug.info.md): the Roblox function, with single results
- [`debug.setinfo`](debug.setinfo.md): changes the facts
- [`debug.getcallstack`](debug.getcallstack.md): all levels at once
- Volt docs: <https://volt.rs/docs/debug/getinfo>
- Athena docs: <https://getathena.gg/docs/debug/getinfo>
