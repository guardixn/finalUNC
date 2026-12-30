# getgenv

Returns the global table that all scripts of the executor share. A value that one script stores here is a plain global in every other executor script, and it is still there in the next execution.

**Standard** | [Environment](../README.md#environment)

## Syntax

```luau
getgenv(): {[any]: any}
```

## Example

```luau
getgenv().Speed = 50
print(Speed) --> 50

Speed = 10
print(Speed, getgenv().Speed) --> 10 50

Speed = nil
print(Speed) --> 50

getgenv().Speed = nil
print(Speed) --> nil
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Shared` | {[any]: any} | The shared table itself. Each call returns the same one. |

## Behavior

- A write is visible at once in all executor threads and in code from `loadstring`. The value stays until a script sets it to `nil`.
- A plain assignment such as `Speed = 5` does not go into this table. It goes into the globals of that one script.
- A script reads its own globals first, then this table, then the globals of the game.
- The scripts of the game do not see this table.
- `rawget` and `next` work on it. Script hubs use both, for example to list all functions of the executor.
- In an Actor, the function gives the table of that Luau state.

```text
script globals -> getgenv() -> getrenv()
```

> [!WARNING]
> The table has no protection. A script that stores `print` here changes `print` for each executor script.

## Errors

None. A `nil` or NaN key gives the normal Luau table error.

## How to build it

1. Make one table when the executor starts and keep it with `lua_ref`. `getgenv` pushes that reference.
2. Register the executor functions in it as C functions.
3. Give it a metatable with `__index` = the globals of the game.
4. For each new script thread, call `luaL_sandboxthread` while its `gt` is the shared table. The thread gets an empty table that inherits from it.
5. Call `lua_setsafeenv(L, LUA_GLOBALSINDEX, false)` before you load the script.

Step 5 matters because `luaL_sandboxthread` turns `safeenv` on. With that flag, `luau_load` resolves global reads when the code loads and saves the values. A loop such as `while Enabled do` then never sees a change from another script. The cost of step 5 is that built-in functions lose their fast path.

**Common mistakes**

- `LUA_GLOBALSINDEX` as the result. These are the globals of the thread that calls. `LUA_ENVIRONINDEX` is correct only if you created the C closure with the shared table as its environment.
- A new table, or a copy, for each script.
- An empty proxy table with `__index` and `__newindex`. `rawget` and `next` find nothing in it.
- Scripts that run directly in the shared table, so each global of a script is shared.
- Executor functions in Luau that raise an error with level 1. The error then names a file of the executor and not the line of the script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getgenv"}}
```

**Core checks (3)**

<details>
<summary>gives the same table in every thread</summary>

**Expected:** each call returns the same table, also in a coroutine and in a new task

**How to fix:** Keep one table in a registry reference and push that reference. Do not make or copy a table for each call, and do not push the globals of the calling thread

</details>
<details>
<summary>a written value becomes a global</summary>

**Expected:** a value that a script writes to the table is a global of that script at once, and it is gone after the script writes nil

**How to fix:** Give the environment of each script a metatable with \_\_index = the shared table. A copy of the shared table at the start of the script does not see later writes

</details>
<details>
<summary>a loadstring chunk sees a written value</summary>

**Expected:** code from loadstring reads the shared value as a plain global

**How to fix:** Give the function that loadstring returns an environment that inherits from the shared table, not from the globals of the game

</details>

**Edge cases (7)**

<details>
<summary>loaded code sees a changed value</summary>

**Expected:** a function that was loaded while the global had an old value reads the new value after a change

**How to fix:** Clear the safeenv flag of each script environment (lua\_setsafeenv with 0). With the flag on, luau\_load resolves GETIMPORT when the code loads, so a loop such as `while Enabled do` never sees a change that another script makes

</details>
<details>
<summary>globals of a script stay out</summary>

**Expected:** a global that a script sets for itself is not in the shared table

**How to fix:** Do not run scripts directly in the shared table. Call luaL\_sandboxthread on each script thread, so the script writes to its own table and only reads fall through

</details>
<details>
<summary>a script global hides the shared value</summary>

**Expected:** the script reads its own value while it has one, and reads the shared value again after it removes its own

**How to fix:** Resolve globals in this order: the table of the script first, then \_\_index to the shared table. Do not copy a shared value into the script table when the script reads it

</details>
<details>
<summary>has the executor functions and the Roblox globals</summary>

**Expected:** getgenv and game can both be read through the table

**How to fix:** Register the executor functions in the shared table, and give that table a metatable with \_\_index = the globals of the game

</details>
<details>
<summary>is a table that rawget and next can read</summary>

**Expected:** rawget gives a written value, and a loop with next finds its key exactly one time

**How to fix:** Return the table that holds the values. An empty proxy with \_\_index and \_\_newindex works for normal reads, but script hubs also use rawget and next on the result

</details>
<details>
<summary>errors of its functions name the script</summary>

**Expected:** if the error of an executor function starts with a position, it is the position of the script that made the wrong call

**How to fix:** Register C functions, so luaL\_error adds the line of the caller. If a function is written in Luau, check the arguments and call error with level 2, because level 1 shows the file and the line of the executor

</details>
<details>
<summary>game scripts do not see a written value</summary>

**Expected:** a value in the shared table is not a global of the game scripts

**How to fix:** Make a separate table for the executor. If getgenv returns the globals of the main state, each game script can see the values and can detect the executor

</details>
<!-- checks:end -->

## See also

- [`getrenv`](getrenv.md): the globals of the game
- [`getsenv`](getsenv.md): the globals of one script
- [`loadstring`](../Closures/loadstring.md): code that inherits from this table
- sUNC: <https://docs.sunc.io/Environment/getgenv/>
- Luau performance guide: <https://luau.org/performance/>
