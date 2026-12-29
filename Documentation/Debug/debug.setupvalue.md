# debug.setupvalue

Replaces one upvalue: a variable from outside that a Luau function captures. The function works with the new value from the next read on.

**Standard** | Debug | Also: `setupvalue`

## Syntax

```luau
debug.setupvalue(Target: (...any) -> ...any | number, Index: number, Value: any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. |
| `Index` | number | The index of the upvalue, as in `debug.getupvalues`. |
| `Value` | any | The new value. |

## Returns

Nothing.

## Behavior

- If the script assigns the variable again somewhere, all functions share it. They all see the change, and so does the function that declared the variable.
- If the script never assigns it again, Luau copies the value into each closure. Only the given closure changes.
- Most documents allow each type. Some executors want the type of the old value.
- At optimization level 2, Luau can copy a small local function into its caller. The copy does not see the change.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| The index is out of range | An error is usual. The call must not write. |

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

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| function reads the new value | Core | after the captured number changes, the function returns the new number | Write to uprefs[index - 1] of the closure. If the slot holds an UpVal, write through its v pointer |
| changes a function of the game | Core | in the finalUNC lobby, a game script gets the new value when it calls its own function. In other games, the default function BaseOcclusion.new uses the new value | Write to the upvalue of the closure that you receive. A copy of the closure with a new upvalue changes nothing for the game |
| shared variable stays shared | Core | a second function that uses the same variable sees the new value, and both still share it after that | Keep the UpVal in the slot and write through its v pointer. If you replace the UpVal, the two functions lose their link |
| C function raises an error | Core | debug.setupvalue(math.abs, 1, 0) raises an error | Check isC first and raise an error. The upvalues of a C closure can hold private objects of the engine |
| running owner sees the new value | Strict | the function that declared the variable reads the new value while it still runs | An open UpVal points to the stack of the owner. Write through v, and do not close the UpVal before the write |
| copied variable changes in one closure only | Strict | a second closure that captured the same constant variable keeps the old value | Luau copies a variable that is never assigned again into each closure. Write only to the slot of the given closure |
| keeps the other upvalues | Strict | a change of upvalue 3 does not change upvalues 1, 2 and 4 | Check that the index has exactly one offset of 1 |
| replaces a captured function | Strict | the function calls the new function after the change | Copy the TValue of argument 3 for each type. Do not accept only numbers and strings |
| type change is clean | Strict | a string or nil in place of a table is the new value, or raises an error and keeps the table | Write the value and its type tag together. If you refuse other types, raise an error before you write |
| accepts a stack level | Strict | level 1 changes an upvalue of the function that makes the call | If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function |
| index out of range writes nothing | Strict | index 0 and the index after the last one raise an error or have no effect | Compare the index with nupvalues before you write. A write after the array damages the next object in the heap |
| new value survives a garbage collection | Strict | tables that only the upvalues hold are still correct after three collections | After the write, call luaC_barrier(L, uv, value) if the slot holds an UpVal, or luaC_barrier(L, closure, value) if not. lua_setupvalue makes only the second call |
<!-- checks:end -->

## See also

- [`debug.getupvalues`](debug.getupvalues.md): finds the index
- [`debug.setconstant`](debug.setconstant.md): changes a constant
- sUNC: <https://docs.sunc.io/Debug/setupvalue/>
