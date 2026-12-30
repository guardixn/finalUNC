# debug.setsafeenv

Turns the `safeenv` flag of an environment table on or off. With the flag off, Luau looks up each global again, so a script sees changes of globals at once.

**Optional** | [Debug](../README.md#debug) | Also named `debug.setuntouched`, `setuntouched`

## Syntax

```luau
debug.setsafeenv(Target: {[any]: any} | (...any) -> ...any | thread, Enabled: boolean): ()
```

## Example

```luau
local Space = {}

debug.setsafeenv(Space, true)
print(debug.getsafeenv(Space)) --> true

setfenv(function() end, Space)
print(debug.getsafeenv(Space)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | table, function or thread | A table is its own environment. A function stands for its environment, and a thread for its globals. Some executors accept only tables under the `untouched` names. |
| `Enabled` | boolean | The new value of the flag. |

## Behavior

- All functions with this environment see the change.
- With the flag on, Luau uses the values of globals that it saved when it loaded the script, and it calls functions such as `math.abs` without a lookup.
- `setfenv` with the table turns the flag off again.

> [!WARNING]
> Do not turn the flag on for an environment in which you replaced such functions. Scripts would use the old ones.

## Errors

| When | What happens |
| --- | --- |
| `Enabled` is not a boolean | The function raises an error. |

## How to build it

1. Find the table, as in `debug.getsafeenv`.
2. Check argument 2 with `luaL_checktype(L, 2, LUA_TBOOLEAN)`. `lua_toboolean` alone accepts each value.
3. Write the `safeenv` field, or call `lua_setsafeenv`.

**Common mistakes**

- A list of flags of your own. Luau reads only the byte in the table.
- The flag of the global table in place of the table in argument 1.

## What finalUNC checks

finalUNC gives a function its own `math.abs` through `setfenv` and calls it. Luau uses its built-in `math.abs` only while the flag is on, so the result shows the real state of the flag.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.setsafeenv"}}
```

**Core checks (1)**

<details>
<summary>changes what Luau does with the table</summary>

**Expected:** after true, a function with this environment calls the built-in math.abs, and after false it looks up math.abs in the environment

**How to fix:** Write argument 2 to the safeenv field of the Luau table, for example with lua\_setsafeenv. The VM reads this byte before it uses a built-in function without a lookup

</details>

**Edge cases (5)**

<details>
<summary>debug.getsafeenv gives the new state</summary>

**Expected:** debug.getsafeenv gives true after true, and false after false

**How to fix:** Read and write the same byte in both functions

</details>
<details>
<summary>each table has its own flag</summary>

**Expected:** a change of one table does not change another table

**How to fix:** Write the flag of the table in argument 1. Do not write the flag of the global table

</details>
<details>
<summary>function stands for its environment</summary>

**Expected:** a change through a function changes the flag of its environment table

**How to fix:** If argument 1 is a function, write safeenv of cl-\>env. A closure has no flag of its own

</details>
<details>
<summary>flag is the one that Luau uses</summary>

**Expected:** after debug.setsafeenv(Table, true), setfenv with that table turns the flag off again

**How to fix:** Read and write the safeenv byte of the real table. Do not keep the flags in a list of your own

</details>
<details>
<summary>value that is not a boolean raises an error</summary>

**Expected:** the text "yes" as argument 2 raises an error

**How to fix:** Check argument 2 with luaL\_checktype(L, 2, LUA\_TBOOLEAN)

</details>
<!-- checks:end -->

## See also

- [`debug.getsafeenv`](debug.getsafeenv.md): reads the flag
- [`getgenv`](../Environment/getgenv.md): explains why script environments need the flag off
- Lynx docs: <https://getlynx.gg/docs/api/debug>
- Luau performance guide: <https://luau.org/performance/>
