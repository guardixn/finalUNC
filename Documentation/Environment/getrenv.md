# getrenv

Returns the global table of the game. All LocalScripts and ModuleScripts of the main Luau state inherit from it, so a script can reach the `_G` of the game through it.

**Standard** | [Environment](../README.md#environment)

## Syntax

```luau
getrenv(): {[any]: any}
```

## Example

```luau
getrenv()._G.FromExecutor = "hello"

print(_G.FromExecutor) --> nil
print(getrenv()._G.FromExecutor) --> hello
print(getrenv().game == game) --> true
print(getrenv().getgenv) --> nil

getrenv()._G.FromExecutor = nil
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"getrenv"}}
```

**Core checks (4)**

<details>
<summary>gives the game globals</summary>

**Expected:** game and workspace in the table are the real ones

**How to fix:** Return the globals table of the main Luau state: global\_State.mainthread-\>gt. A view with \_\_index and \_\_newindex to that table is fine too

</details>
<details>
<summary>is not the executor table</summary>

**Expected:** the table is a different table from the result of getgenv

**How to fix:** Do not push LUA\_GLOBALSINDEX of the executor thread, because that is an environment of the executor. Read gt from the main thread of the game state

</details>
<details>
<summary>has the Roblox globals</summary>

**Expected:** the table has the globals that each Roblox script can use, such as Enum, task and require

**How to fix:** Do not build the table by hand. The engine already has a complete one: the gt field of the main thread

</details>
<details>
<summary>a new value reaches game scripts</summary>

**Expected:** a value that is written to the table is a global in all scripts of the game, and it is not in the own table of one script

**How to fix:** Return the real table that the script threads have as \_\_index. A copy, or the environment of one script, looks correct but changes nothing for the others. If the write itself fails, clear the readonly flag of the table

</details>

**Edge cases (4)**

<details>
<summary>a new value reaches executor code</summary>

**Expected:** a value that is written to the table is a global in executor scripts too

**How to fix:** Set \_\_index of the executor table to the game table. A copy of the game globals at the start misses each later change

</details>
<details>
<summary>has _G and shared of the game</summary>

**Expected:** \_G and shared are the same tables that a game script has

**How to fix:** Do not put new \_G and shared tables into the game globals. Put the tables of the executor into the getgenv table instead

</details>
<details>
<summary>keeps the executor _G apart</summary>

**Expected:** \_G in the table is not the \_G of the executor

**How to fix:** Set new \_G and shared tables in the getgenv table. If executor scripts inherit \_G from the game, each game script can read what they store there

</details>
<details>
<summary>has no executor functions</summary>

**Expected:** getgenv, getrenv, hookfunction and readfile are not globals of the game

**How to fix:** Register executor functions only in the getgenv table. With lua\_setglobal on the main state each game script can find them and detect the executor

</details>
<!-- checks:end -->

## See also

- [`getgenv`](getgenv.md): the globals of the executor
- [`getsenv`](getsenv.md): the globals of one game script
- [`getoriginalenv`](getoriginalenv.md): the globals before any hook
- sUNC: <https://docs.sunc.io/Environment/getrenv/>
