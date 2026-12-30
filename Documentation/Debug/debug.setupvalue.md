# debug.setupvalue

Replaces one upvalue: a variable from outside that a Luau function captures. The function works with the new value from the next read on.

**Standard** | [Debug](../README.md#debug) | Also named `setupvalue`

## Syntax

```luau
debug.setupvalue(Target: (...any) -> ...any | number, Index: number, Value: any): ()
```

## Example

```luau
local Speed = 16

local function SetSpeed(Value)
    Speed = Value
end

local function GetSpeed(...)
    return Speed
end

SetSpeed(20)
debug.setupvalue(GetSpeed, 1, 100)
print(GetSpeed()) --> 100
print(Speed) --> 100
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. |
| `Index` | number | The index of the upvalue, as in `debug.getupvalues`. |
| `Value` | any | The new value. |

## Behavior

- If the script assigns the variable again somewhere, all functions share it. They all see the change, and so does the function that declared the variable.
- If the script never assigns it again, Luau copies the value into each closure. Only the given closure changes.
- Most documents allow each type. Some executors want the type of the old value.
- At optimization level 2, Luau can copy a small local function into its caller. The copy does not see the change.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| The index is after the last upvalue | An error, and the upvalues stay the same |
| The index can never exist, such as 0 or 2^31 | An error |
| The stack level is 0 or does not exist | An error |

## How to build it

1. Check `isC` and compare the index with `nupvalues`.
2. If the slot holds an `UpVal`, write through its `v` pointer and call `luaC_barrier(L, uv, value)`, as the `SETUPVAL` instruction does.
3. If not, write to the slot and call `luaC_barrier(L, closure, value)`.

> [!NOTE]
> `lua_setupvalue` writes to both kinds of slots, but its barrier covers only the closure. For an `UpVal`, add the barrier of step 2 yourself.

**Common mistakes**

- Replacing the `UpVal` in the slot. The functions that shared the variable lose their link.
- Closing an open `UpVal` before the write. The function that declared the variable then keeps the old value.
- No error when `lua_setupvalue` returns NULL.

## What finalUNC checks

In the finalUNC lobby, a script of the game uses its own function after the change and tells the server what it got. In other games, the check changes the upvalue of `BaseOcclusion.new` in the default camera scripts for one call, and looks at the metatable of the result.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.setupvalue"}}
```

**Core checks (4)**

<details>
<summary>function reads the new value</summary>

**Expected:** after the captured number changes, the function returns the new number

**How to fix:** Write to uprefs\[index - 1\] of the closure. If the slot holds an UpVal, write through its v pointer

</details>
<details>
<summary>changes a function of the game</summary>

**Expected:** in the finalUNC lobby, a game script gets the new value when it calls its own function. In other games, the default function BaseOcclusion.new uses the new value

**How to fix:** Write to the upvalue of the closure that you receive. A copy of the closure with a new upvalue changes nothing for the game

</details>
<details>
<summary>shared variable stays shared</summary>

**Expected:** a second function that uses the same variable sees the new value, and both still share it after that

**How to fix:** Keep the UpVal in the slot and write through its v pointer. If you replace the UpVal, the two functions lose their link

</details>
<details>
<summary>C function raises an error</summary>

**Expected:** debug.setupvalue(math.abs, 1, 0) raises an error

**How to fix:** Check isC first and raise an error. The upvalues of a C closure can hold private objects of the engine

</details>

**Edge cases (10)**

<details>
<summary>running owner sees the new value</summary>

**Expected:** the function that declared the variable reads the new value while it still runs

**How to fix:** An open UpVal points to the stack of the owner. Write through v, and do not close the UpVal before the write

</details>
<details>
<summary>copied variable changes in one closure only</summary>

**Expected:** a second closure that captured the same constant variable keeps the old value

**How to fix:** Luau copies a variable that is never assigned again into each closure. Write only to the slot of the given closure

</details>
<details>
<summary>keeps the other upvalues</summary>

**Expected:** a change of upvalue 3 does not change upvalues 1, 2 and 4

**How to fix:** Check that the index has exactly one offset of 1

</details>
<details>
<summary>replaces a captured function</summary>

**Expected:** the function calls the new function after the change

**How to fix:** Copy the TValue of argument 3 for each type. Do not accept only numbers and strings

</details>
<details>
<summary>type change is clean</summary>

**Expected:** a string or nil in place of a table is the new value, or raises an error and keeps the table

**How to fix:** Write the value and its type tag together. If you refuse other types, raise an error before you write

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 changes an upvalue of the function that makes the call

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<details>
<summary>an impossible level raises an error</summary>

**Expected:** the stack levels 0 and 2^31 raise an error

**How to fix:** Compare the number before you cast it to int, then call lua\_getinfo and raise an error when it returns 0. Level 0 is debug.setupvalue itself, a C function

</details>
<details>
<summary>an impossible index raises an error</summary>

**Expected:** index 0 and 2^31 of a function without upvalues raise an error

**How to fix:** Compare the index with nupvalues as unsigned numbers before you write. Without this test the write lands in the object next to the closure

</details>
<details>
<summary>index out of range raises an error</summary>

**Expected:** index 0 and the index after the last one each raise an error, and the captured values stay the same

**How to fix:** Compare the index with nupvalues before you write, and call luaL\_argerror. A write after the array damages the next object in the heap, and lua\_setupvalue only returns NULL

</details>
<details>
<summary>new value survives a garbage collection</summary>

**Expected:** tables that only the upvalues hold are still correct after three collections

**How to fix:** After the write, call luaC\_barrier(L, uv, value) if the slot holds an UpVal, or luaC\_barrier(L, closure, value) if not. lua\_setupvalue makes only the second call

</details>
<!-- checks:end -->

## See also

- [`debug.getupvalues`](debug.getupvalues.md): finds the index
- [`debug.setconstant`](debug.setconstant.md): changes a constant
- sUNC: <https://docs.sunc.io/Debug/setupvalue/>
