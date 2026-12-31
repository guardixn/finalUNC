# setreadonly

Makes a table read-only, or makes it writable again. Scripts need it before they change a metatable of the game, because the engine keeps those locked.

**Standard** | [Metatable](../README.md#metatable)

## Syntax

```luau
setreadonly(Table: {[any]: any}, State: boolean): ()
```

## Example

```luau
local Meta = getrawmetatable(game)
local Before = isreadonly(Meta)

setreadonly(Meta, false)
print(table.isfrozen(Meta)) --> false

setreadonly(Meta, Before)
print(table.isfrozen(Meta)) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Table` | {[any]: any} | The table to change. |
| `State` | boolean | `true` makes the table read-only. `false` makes it writable. |

## Behavior

- Read-only is the same state that `table.freeze` sets and `table.isfrozen` reads.
- A read-only table refuses each write, also from `rawset`, `table.insert` and `table.clear`.
- `false` also unlocks a table that `table.freeze` locked. Luau itself has no function for that.
- A second call with the same state does nothing.
- A `__metatable` field does not matter. `table.freeze` refuses such a table, but this function accepts it.
- Only the given table changes. Tables inside it keep their own state.
- The metatable of `game` is read-only by default. Lock it again after you change it.

## Errors

| When | What happens |
| --- | --- |
| `Table` is not a table | The function raises an error. |
| `State` is missing | Executors differ. Athena raises an error, and Lynx makes the table writable. |

## How to build it

```cpp
static int setreadonly(lua_State* L)
{
    luaL_checktype(L, 1, LUA_TTABLE);
    luaL_checktype(L, 2, LUA_TBOOLEAN);
    lua_setreadonly(L, 1, lua_toboolean(L, 2));
    return 0;
}
```

> [!WARNING]
> Never write the `readonly` byte of the `LuaTable` yourself. In current Luau it is a bit field: 1 means read-only, and 2 means that the table has a metamethod cache in front of its array part.

A frozen table that has a metamethod gets that cache. `luaH_setreadonly` allocates a new block for it and moves the `array` pointer, so only that function can undo it. A plain table has no cache, and a test with plain tables does not show a wrong implementation.

**Common mistakes**

- `readonly = 0`. The `array` pointer stays in the middle of its block. The next resize, or the collector, frees a wrong address, and the crash comes later in another place.
- `readonly &= ~1`. Bit value 2 stays, so the table is still locked.
- A cache that stays after the unlock. The VM calls the old metamethod although the field changed.
- The direct access to userdata (`lua_registeruserdatadirectaccess`). It uses the C functions that the metatable had when the engine registered them. Turn it off for a metatable that you unlock, or a new `__index` does not reach code that is compiled for it.
- `table.freeze` for `true`. It raises an error for a frozen table and for a table with a locked metatable.

## What finalUNC checks

finalUNC freezes a table with `table.freeze` of a game script, and asks `table.isfrozen` and `rawset` of a game script after a lock. Only the real state of the table has an effect there.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setreadonly"}}
```

**Core checks (6)**

<details>
<summary>true locks the table</summary>

**Expected:** writes to old and new keys fail, and table.isfrozen returns true

**How to fix:** Call lua\_setreadonly(L, 1, lua\_toboolean(L, 2)). A proxy with \_\_newindex is not enough, because the readonly byte of the LuaTable must change

</details>
<details>
<summary>false unlocks a frozen table</summary>

**Expected:** a table from table.freeze can be changed again, and table.isfrozen returns false

**How to fix:** Read argument 2 and pass false to lua\_setreadonly. If the result is inverted, or if only true works, check how you read the State argument

</details>
<details>
<summary>unlocks a table that the game froze</summary>

**Expected:** after table.freeze of a game script, the table can be changed, and table.isfrozen of a game script gives false

**How to fix:** Clear the read-only state of the LuaTable with lua\_setreadonly. Luau has no function for that, so a list of the tables that your own table.freeze got cannot work

</details>
<details>
<summary>the game sees the lock</summary>

**Expected:** after true, table.isfrozen of a game script gives true, and rawset of a game script fails

**How to fix:** Set the read-only state of the LuaTable with lua\_setreadonly. If your own table library only remembers that the table is locked, the game can still write to it

</details>
<details>
<summary>unlocks and locks the metatable of game</summary>

**Expected:** the metatable of game is not frozen after false and is frozen after true

**How to fix:** Use lua\_setreadonly for each table. The metatable of game has a metamethod cache (bit value 2 in the readonly byte), so readonly &= ~1 leaves it locked

</details>
<details>
<summary>the game reads a value that was written after the unlock</summary>

**Expected:** in the finalUNC lobby, a table that a game script froze before the executor started gets a random text, and the game script reads this text

**How to fix:** Clear the read-only state of the LuaTable with lua\_setreadonly. A clone, or a list of the tables that your own table.freeze got, leaves the table of the game locked

</details>

**Edge cases (7)**

<details>
<summary>allows the same state twice</summary>

**Expected:** a second call with the same state raises no error and changes nothing

**How to fix:** Do not use table.freeze for true, because it raises an error for a frozen table. lua\_setreadonly returns at once when the state is already correct

</details>
<details>
<summary>ignores a locked metatable</summary>

**Expected:** a table whose metatable has a \_\_metatable field can be locked and unlocked

**How to fix:** Do not use table.freeze, because it refuses a table with a \_\_metatable field. lua\_setreadonly does not look at the metatable

</details>
<details>
<summary>blocks raw writes</summary>

**Expected:** rawset, table.insert and table.clear fail on the locked table

**How to fix:** Set the read-only state of the LuaTable. A \_\_newindex metamethod does not stop rawset or the table library

</details>
<details>
<summary>keeps the content and the metamethods correct</summary>

**Expected:** array values stay, and an object uses the metamethod that was set between unlock and lock

**How to fix:** Never write the readonly byte. luaH\_setreadonly also builds or removes the metamethod cache in front of the array part, and a direct write leaves an old cache and a wrong array pointer

</details>
<details>
<summary>a new metamethod works at once</summary>

**Expected:** after the unlock, a function in \_\_index of the metatable of game answers also for code that already read a property

**How to fix:** Luau keeps the C functions of a frozen metatable for direct access (lua\_registeruserdatadirectaccess). If the engine uses that, turn it off for this metatable before you unlock it, because scripts replace \_\_index after setreadonly(Meta, false)

</details>
<details>
<summary>array can grow after the unlock</summary>

**Expected:** an unlocked metatable grows from 3 to 200 array values, and its first values stay

**How to fix:** Never write the readonly byte. A frozen metatable has its metamethod cache in front of the array part, and only luaH\_setreadonly moves the array pointer back. With the old pointer, the next resize frees a wrong address

</details>
<details>
<summary>leaves inner tables alone</summary>

**Expected:** a table inside the locked table can still be changed

**How to fix:** Change only the given table. Do not walk through its values

</details>
<!-- checks:end -->

## See also

- [`isreadonly`](isreadonly.md): reads the state
- [`getrawmetatable`](getrawmetatable.md): gets the metatable that you want to unlock
- [`makewritable`](makewritable.md): the short form for `false`
- sUNC: <https://docs.sunc.su/Metatable/setreadonly/>
