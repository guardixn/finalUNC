# getscriptglobals

Returns a small new table with the `_G` and `shared` of the current global environment. It is a short way to pass both tables to other code.

**Optional** | [Environment](../README.md#environment)

## Syntax

```luau
getscriptglobals(): {_G: any, shared: any}
```

## Example

```luau
_G.Counter = 1

local Globals = getscriptglobals()

print(type(Globals._G), type(Globals.shared)) --> table table
print(Globals.print) --> nil
print(getscriptglobals() == Globals) --> false

_G.Counter = nil
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Globals` | {_G: any, shared: any} | A new table. Its two fields hold the existing tables. |

## Behavior

- Each call makes a new outer table. The tables inside it are not copies.
- No other global is in it.
- The values are the globals of the thread that calls, so an executor script gets the tables of the executor. finalUNC also accepts those of the game.

> [!NOTE]
> Only Real documents this function.

## How to build it

1. Call `lua_createtable` for each call.
2. Read `_G` and `shared` with `lua_getglobal` from the thread that calls, and store both with `lua_setfield`.

**Common mistakes**

- Returning the whole globals table.
- One saved result for all calls. A script that changes it then changes the result of all others.
- A wrapped Luau function that reads its own environment. It can differ from the environment of the caller.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getscriptglobals"}}
```

**Core checks (1)**

<details>
<summary>has _G and shared</summary>

**Expected:** \_G and shared are the tables of the executor environment or of the game environment

**How to fix:** Read \_G and shared from the globals of the calling state (LUA\_GLOBALSINDEX) and set both on the new table. Do not put new empty tables there

</details>

**Edge cases (2)**

<details>
<summary>gives a new table for each call</summary>

**Expected:** two calls return two different tables

**How to fix:** Call lua\_createtable for each call. Do not return a stored table, because one script can then change the result of all others

</details>
<details>
<summary>has no other globals</summary>

**Expected:** the result holds only \_G and shared, so print is not in it

**How to fix:** Return a small new table with two fields. Do not return the whole globals table

</details>
<!-- checks:end -->

## See also

- [`getgenv`](getgenv.md): all globals of the executor
- [`getrenv`](getrenv.md): all globals of the game
- Real docs: <https://docs.projectreal.gg/en/reference/environment/getscriptglobals>
