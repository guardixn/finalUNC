# debug.setstack

Changes a local value of a function that runs now. The function continues with the new value, so a hook can change a decision of its caller.

**Standard** | Debug | Also: `setstack`

## Syntax

```luau
debug.setstack(Level: number, Index: number, Value: any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Level` | number | Level 1 is the function that makes the call, level 2 is its caller. Several executors accept a thread before it. |
| `Index` | number | The slot to change, as in `debug.getstack`. |
| `Value` | any | The new value. Use the type of the old value. |

## Returns

Nothing.

## Behavior

- Parameter N is slot N. Find the slot of a local variable with `debug.getstack`.
- A closure that shares the variable sees the new value too.
- For a value of another type, UNC says that the call raises an error. sUNC accepts any value.

> [!WARNING]
> Write only to a slot that you found by its value. Another slot can hold the function that is called next.

## Errors

| When | What happens |
| --- | --- |
| The level is a C function, also level 0 | The function raises an error. |
| The level does not exist | An error is usual. |
| The index is out of range | The call must not write. An error is usual. |

## Example

```luau
local function Poke(...)
    debug.setstack(2, 1, "new")

    return true
end

local function Show(Text, ...)
    Poke()
    print(Text) --> new
end

Show("old")
```

## Notes for executor developers

1. Find the frame and check `isLua(ci)`, as in `debug.getstack`.
2. Compare `Index - 1` with the size of the frame as unsigned numbers.
3. Write to `ci->base + Index - 1` in the live stack.
4. For another thread, call `luaC_threadbarrier` for that thread first.

**Common mistakes**

- Writing to a copy of the frame. An open `UpVal` points to the live slot.
- A write past the frame. It damages the values of another function.
- A frame that runs native code. The machine code trusts the types of its registers, so refuse it.
- A result. The call must return zero values.

## What finalUNC checks

In the finalUNC lobby, a script of the game uses its own function after the change and tells the server what it got. In other games this check is skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| changes a parameter | Core | after debug.setstack(1, 1, Value), the first parameter has the new value | Write to ci->base + index - 1. ci->func + index is wrong in a variadic function, because Luau moves its parameters |
| changes a function of the game | Core | in the finalUNC lobby, a game function that calls this check has the new value in its local variable after that | Write to the live registers of the CallInfo at the level, whoever compiled the function. Level 1 is the caller of debug.setstack, and level 2 is the game function here |
| changes the caller at level 2 | Core | a helper function changes the first parameter of the function that called it | Use L->ci - level. Level 0 is your C function, level 1 is its caller and level 2 is the next one |
| C function level raises an error | Core | level 0 raises an error, and level 1 raises an error when pcall calls the function | Check isLua(ci) before you write. A write to the frame of a C function damages the engine |
| changes a local variable | Strict | a local table is replaced at the index that debug.getstack shows | Use the same base and the same 1-based index as debug.getstack |
| keeps the other slots | Strict | a change of slot 2 does not change parameters 1 and 3 | Write one TValue. Check that the index has exactly one offset of 1 |
| closures see the new value | Strict | a closure that shares the variable with the running function returns the new value | Write into the live stack slot. An open UpVal points to this slot, so a copy of the frame is not enough |
| returns nothing | Strict | the call gives zero results | Return 0 from the C function. Code such as return "text", debug.setstack(1, 1, "new") adds each result to its own results |
| changes a suspended thread | Strict | if the executor accepts a thread as first argument, the suspended function continues with the new value | Write to the stack of the given thread, then call luaC_threadbarrier for that thread |
| index out of range writes nothing | Strict | index 0 and an index past the frame raise an error or have no effect | Compare index - 1 with the size of the frame as unsigned numbers. A write past the frame damages the stack of another function |
<!-- checks:end -->

## See also

- [`debug.getstack`](debug.getstack.md): finds the slot
- [`debug.setupvalue`](debug.setupvalue.md): changes a captured variable
- sUNC: <https://docs.sunc.su/Debug/setstack/>
