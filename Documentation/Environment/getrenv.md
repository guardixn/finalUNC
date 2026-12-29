# getrenv

Returns the global table of the game. All LocalScripts and ModuleScripts of the main Luau state inherit from it, so a script can reach the `_G` of the game through it.

**Standard** | Environment

## Syntax

```luau
getrenv(): {[any]: any}
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Globals` | {[any]: any} | The live table, or a view that passes each read and write on to it. |

## Behavior

- The table has the Luau and Roblox globals, such as `game`, `task`, `Enum` and `require`.
- Its `_G` and `shared` belong to the game. The executor has its own two tables.
- A write changes the game. A new key is a global in each game script, and also in executor scripts.
- The functions of the executor are not in it.
- `getrenv().print == print` is true in some executors and false in others, because some give their scripts copies of the functions.

> [!WARNING]
> Do not replace an existing global such as `warn` in a live game. Each game script that reads it gets your value.

## Errors

None.

## Example

```luau
getrenv()._G.FromExecutor = "hello"

print(_G.FromExecutor) --> nil
print(getrenv()._G.FromExecutor) --> hello
print(getrenv().game == game) --> true
print(getrenv().getgenv) --> nil

getrenv()._G.FromExecutor = nil
```

## Notes for executor developers

1. Take `mainthread->gt` of the Luau state that runs the game scripts, and push that table.
2. Clear its `readonly` flag with `lua_setreadonly`. `luaL_sandbox` sets it, and scripts expect to write.
3. Put new `_G` and `shared` tables into the `getgenv` table, so the executor does not inherit those of the game.

**Common mistakes**

- A copy, or a table that you fill by hand. It does not change the game, and it misses globals.
- `lua_setglobal` on the main state for the executor functions. Each game script can then find `hookfunction` and detect the executor.
- A copy of the game globals inside the `getgenv` table. It misses each later change, so use `__index`.

## What finalUNC checks

One check writes a new global. A game script and the loaded modules must see it, and it must not be in the own table of one script. In the finalUNC lobby the value comes from the server, and the server asks a running game script what it reads.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the game globals | Core | game and workspace in the table are the real ones | Return the globals table of the main Luau state: global_State.mainthread->gt. A view with __index and __newindex to that table is fine too |
| is not the executor table | Core | the table is a different table from the result of getgenv | Do not push LUA_GLOBALSINDEX of the executor thread, because that is an environment of the executor. Read gt from the main thread of the game state |
| has the Roblox globals | Core | the table has the globals that each Roblox script can use, such as Enum, task and require | Do not build the table by hand. The engine already has a complete one: the gt field of the main thread |
| a new value reaches game scripts | Core | a value that is written to the table is a global in all scripts of the game, and it is not in the own table of one script | Return the real table that the script threads have as __index. A copy, or the environment of one script, looks correct but changes nothing for the others. If the write itself fails, clear the readonly flag of the table |
| a new value reaches executor code | Strict | a value that is written to the table is a global in executor scripts too | Set __index of the executor table to the game table. A copy of the game globals at the start misses each later change |
| has _G and shared of the game | Strict | _G and shared are the same tables that a game script has | Do not put new _G and shared tables into the game globals. Put the tables of the executor into the getgenv table instead |
| keeps the executor _G apart | Strict | _G in the table is not the _G of the executor | Set new _G and shared tables in the getgenv table. If executor scripts inherit _G from the game, each game script can read what they store there |
| has no executor functions | Strict | getgenv, getrenv, hookfunction and readfile are not globals of the game | Register executor functions only in the getgenv table. With lua_setglobal on the main state each game script can find them and detect the executor |
<!-- checks:end -->

## See also

- [`getgenv`](getgenv.md): the globals of the executor
- [`getsenv`](getsenv.md): the globals of one game script
- [`getoriginalenv`](getoriginalenv.md): the globals before any hook
- sUNC: <https://docs.sunc.io/Environment/getrenv/>
