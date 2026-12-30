# debug.getstack

Reads the local values of a function that runs now. In a hook, a script can read the variables of the game function that made the call.

**Standard** | [Debug](../README.md#debug) | Also named `getstack`

## Syntax

```luau
debug.getstack(Level: number, Index: number?): any
```

## Example

```luau
local function Show(Name, Age, ...)
    print(debug.getstack(1, 1)) --> Ada
    print(debug.getstack(1)[2]) --> 36

    return Name, Age
end

Show("Ada", 36)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Level` | number | Level 1 is the function that makes the call, level 2 is its caller. Several executors accept a thread before it. |
| `Index` | number? | The slot to read. It starts at 1. Without it, the result is a table of all slots. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | any | With `Index`: the value in the slot. |
| `Slots` | {[number]: any} | Without `Index`: a table with slot `i` at key `i`. |

## Behavior

- Parameter N is always slot N. The slot of a local variable depends on the compiler, so find it by its value.
- A `nil` leaves a hole, and the later slots keep their index.
- The table can also have temporary values, such as the function that is called now.
- A local variable with a constant value often has no slot, and a variable that is not used again can lose its slot to another one.
- The values are the real objects. In a coroutine, only its own levels exist.

## Errors

| When | What happens |
| --- | --- |
| The level is a C function | The function raises an error. This includes level 0, and level 1 in `pcall(debug.getstack, 1)`. |
| The level does not exist | An error. Athena gives `nil`. |
| The index is 0 or past the frame | An error |

## How to build it

1. Compare the level with `L->ci - L->base_ci`, then take `L->ci - Level`.
2. Check `isLua(ci)`. The slots of a C function are private values of the engine.
3. Read from `ci->base`. The end is the smaller of `ci->base + maxstacksize` and the `func` of the next `CallInfo`.
4. Store each value with `lua_rawseti` and its slot number.

**Common mistakes**

- `ci->func + 1` as slot 1. In a function with `...`, Luau moves the fixed parameters to a new base.
- Only the parameters. Scripts look for local variables.
- Reading past the frame. Those values belong to another function.

## What finalUNC checks

In the finalUNC lobby, a script of the game holds a random text in a local variable while it calls the check, and only the server can tell if your answer is right. In other games this check is skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.getstack"}}
```

**Core checks (6)**

<details>
<summary>reads a parameter by index</summary>

**Expected:** slots 1 and 2 of level 1 are the first and the second parameter

**How to fix:** Read ci-\>base + index - 1. ci-\>func + index is wrong in a variadic function, because Luau moves its parameters

</details>
<details>
<summary>reads a secret text of the game</summary>

**Expected:** in the finalUNC lobby, level 2 is a game function that calls this check, and one of its local values is the text that the server knows

**How to fix:** Read the CallInfo of the level and copy its registers, whoever compiled the function. A value that you saved when the function was compiled is not on the stack of the game

</details>
<details>
<summary>returns all slots without an index</summary>

**Expected:** the result is a table, with parameter 1 at key 1 and parameter 2 at key 2

**How to fix:** If argument 2 is missing, make a table and copy each slot from ci-\>base to the end of the frame

</details>
<details>
<summary>contains the local variables</summary>

**Expected:** a table in a local variable is in the list, and it is the same table

**How to fix:** Copy all registers of the frame, not only the numparams parameters. Do not clone the values

</details>
<details>
<summary>reads the caller at level 2</summary>

**Expected:** slot 1 of level 2 is the first parameter of the function that called the current function

**How to fix:** Use L-\>ci - level. Level 0 is your C function, level 1 is its caller and level 2 is the next one

</details>
<details>
<summary>C function level raises an error</summary>

**Expected:** level 0 raises an error, and level 1 raises an error when pcall calls the function

**How to fix:** Check isLua(ci) before you read the frame. The slots of a C function are private values of the engine

</details>

**Edge cases (6)**

<details>
<summary>nil does not move the later slots</summary>

**Expected:** if parameter 1 is nil, key 1 is empty and key 2 is still parameter 2

**How to fix:** Use lua\_rawseti with the real slot number. A list made with table.insert moves the later entries down

</details>
<details>
<summary>level past the end has no values</summary>

**Expected:** level 10000 raises an error, or gives nil in some executors

**How to fix:** Compare the level with L-\>ci - L-\>base\_ci before you use it. Without the check you read memory before the CallInfo array

</details>
<details>
<summary>index out of range raises an error</summary>

**Expected:** index 0 and an index past the frame each raise an error

**How to fix:** Compare index - 1 with L-\>top - ci-\>base as unsigned numbers, and call luaL\_argerror. In a normal frame, the slot before ci-\>base holds the running function

</details>
<details>
<summary>coroutine has its own levels</summary>

**Expected:** in a new coroutine, level 1 is its body, and level 2 raises an error or gives nil

**How to fix:** Walk the CallInfo list of the thread that calls (L), not the list of the thread that resumed it

</details>
<details>
<summary>each call of a recursion has its own values</summary>

**Expected:** three calls deep, levels 1, 2 and 3 give the arguments of the last three calls

**How to fix:** Read the registers of the CallInfo at the level, and not the registers of the last call of the same function

</details>
<details>
<summary>reads a suspended thread</summary>

**Expected:** if the executor accepts a thread as first argument, slot 1 of level 1 is the parameter of its suspended function

**How to fix:** Read the CallInfo list of the given thread, and take the level and the index from arguments 2 and 3

</details>
<!-- checks:end -->

## See also

- [`debug.setstack`](debug.setstack.md): writes a slot
- [`debug.isvalidlevel`](debug.isvalidlevel.md): asks if the level exists
- [`debug.getupvalues`](debug.getupvalues.md): the captured variables
- sUNC: <https://docs.sunc.io/Debug/getstack/>
