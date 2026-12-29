# Game globals stay separate

Scripts of the executor and scripts of the game share one Luau VM and many tables. This page is about the border between them.

**Security** | Vulnerabilities | no global function, counted in the Security score

## What this protects

The functions of the executor and the scripts that you run. A game script that gets one executor function can use your files and your network. A change to a shared table also reaches your scripts.

## Behavior

- The globals of the game lead to no executor function: not by name, not in a deeper table, not in a metatable and not in the environment of a function.
- The Luau libraries and the metatables of the basic types stay read-only.
- `shared` and `_G` of your scripts are not the tables of the game. This is a rule of finalUNC.
- finalUNC looks from the side of the game: it takes the globals of a real game script, with the functions of Roblox in them. An imitation from `getrenv` changes nothing here.
- Two checks walk through all tables and need `getrenv` for that. finalUNC first writes a random name into this table and reads it in the globals of the game script. If the name is not there, `getrenv` gives another table, and these two checks are skipped.
- finalUNC also writes one random name into `shared` and `_G` of the executor. It removes both names at once. It does not search the `_G` and `shared` of the game.

> [!TIP]
> A script that ran before can also cause a failure here, for example with a hook. Join the game again and run finalUNC first if a result surprises you.

## Notes for executor developers

1. Make a new table for the executor globals, with the globals of the game as its `__index`. Never link the other way.
2. Copy a library with `table.clone` before you add functions to it.
3. If you call `lua_setreadonly` to install a hook, lock the table again and keep `__metatable`.
4. Wrap each function that you put into the game with `newcclosure`. `getfenv` on a Luau function gives its globals to everybody who can reach it.
5. Set your own `_G` and `shared` in the executor globals.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| the debug library of the game is clean | Core | the debug library of the game has no function that reads or changes other functions | Copy the debug library with table.clone, add your functions to the copy, and put the copy in the executor globals. If you add them to the original table, each game script gets them |
| no path leads to an executor function | Core | a walk through all tables in the globals of the game finds no executor function and not the executor globals | Look for the place that stores the named value in a table of the game, such as a library, a metatable or an alias. Keep executor functions only in the executor globals, and lock each metatable that you add with __metatable |
| no game global carries the executor environment | Strict | no function in the globals of the game has an environment with executor functions | Wrap a function with newcclosure before you put it in the globals or the libraries of the game. getfenv on a Luau function gives the globals of that function, so one Luau function of the executor gives the game all others. getfenv on a C function gives only the globals of the caller |
| the shared libraries stay locked | Core | each Luau library in the globals of the game is still read-only | Do not call lua_setreadonly(L, Index, false) on a library of the game, or lock it again right after your change. Scripts of the executor use the same tables, so a change by a game script would also reach your scripts |
| the shared metatables stay locked | Core | getmetatable gives no table that a script can change for strings, numbers, functions, Instances and other Roblox values | Keep the __metatable field and the read-only flag on each metatable that you hook. If you clear them to install a hook, put both back. All scripts share these metatables, so a change by a game script would also reach your scripts |
| values in shared and _G stay with the executor | Strict | a rule of finalUNC and not of a public standard: a value that a script puts in shared or _G does not appear in the shared or _G of the game | Make two new tables and put them in the executor globals as _G and shared. Scripts keep functions and settings there, so the tables of the game would give them to game scripts |
<!-- checks:end -->

## See also

- [Game scripts stay limited](../Security/Game-scripts-stay-limited.md): names and rights of game scripts
- [getgenv](../Environment/getgenv.md): the globals of the executor
- [getrenv](../Environment/getrenv.md): the globals of the game
