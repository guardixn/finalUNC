# debug.getupvalue

Returns one upvalue: a variable from outside that a Luau function captures. Use it when you know the index and need the current value again and again.

**Standard** | Debug | Also: `getupvalue`

## Syntax

```luau
debug.getupvalue(Target: (...any) -> ...any | number, Index: number): any
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. |
| `Index` | number | The index of the upvalue. It starts at 1. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | any | The current value of the variable. It is `nil` if the variable is `nil`. |

## Behavior

- The index is the order of the first use in the function, not the order of the declarations.
- A local variable with a constant value that never changes is not an upvalue at optimization levels 1 and 2. Its value is a constant, and the later indexes move down.

## Errors

| When | What happens |
| --- | --- |
| The index is 0 or past the last upvalue | The function raises an error. This is different from `debug.getconstant`. |
| `Target` is a C function | sUNC raises an error. Athena and Lynx read its upvalues. |
| `Target` is not a function and not a level | An error is usual. No document gives a rule. |

## Example

```luau
local Settings = {Speed = 16}

local function GetSpeed()
    return Settings.Speed
end

print(debug.getupvalue(GetSpeed, 1) == Settings) --> true
print((pcall(debug.getupvalue, GetSpeed, 2))) --> false
```

## Notes for executor developers

1. Check `isC` before anything else.
2. Call `lua_getupvalue`. It returns NULL for a wrong index, so raise an error then.
3. Return only the value. The name that `lua_getupvalue` gives is not a result.

**Common mistakes**

- Testing the value and not the name pointer. `nil` is a legal value of an upvalue.
- Reading `uprefs` without a look at the type. A slot can hold a plain value or an `UpVal`, and for an `UpVal` the value is `*uv->v`.
- Reading `uv->u.value`. While the function that declared the variable runs, the value is on its stack, and only `v` points there.

## What finalUNC checks

In the finalUNC lobby, a script of the game holds a random number in an upvalue, and only the server can tell if your answer is right. In other games, the check reads `BaseOcclusion.new` of the default camera scripts. Its upvalue 1 is the table that the module returns.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| reads the captured value at the index | Core | indexes 1 to 4 give the captured table, number, text and function in the order in which the function uses them | Read uprefs[index - 1] of the closure. The index starts at 1, and the first variable that the function uses has index 1 |
| reads a function of the game | Core | in the finalUNC lobby, upvalue 1 of a game function is the number that the server knows. In other games, upvalue 1 of the default function BaseOcclusion.new is the table BaseOcclusion | Read the uprefs of closures that Roblox loaded in the same way as those of the executor. If only this check fails, the offsets of your own closures are different, for example because of another compiler option |
| gives the current value | Core | after another function adds 1 to the shared variable, the result is also higher by 1 | If the slot holds an UpVal, read the value through its v pointer. Read it at each call and do not keep a copy |
| index out of range raises an error | Core | index 5 of a function with 4 upvalues, index 0, and index 1 of a function without upvalues raise an error | Compare the index with nupvalues of the closure and raise an error. lua_getupvalue returns NULL in this case |
| C function raises an error | Core | debug.getupvalue(math.abs, 1) raises an error | Check isC first and raise an error. lua_getupvalue accepts C closures, but their upvalues can hold private objects of the engine |
| C function with upvalues is refused or read | Strict | index 1 of a coroutine.wrap function raises an error (sUNC) or gives the thread that this C closure holds | Check isC before the range check and raise an error. If you accept C closures, read upvals of the C part of the Closure, because uprefs belongs to Luau closures |
| reads a variable while its owner runs | Strict | a variable that still lives on the stack of the function that declared it gives its value, and not nil | An open UpVal has its value on the stack of the owner. Read through the v pointer in both states, and do not read u.value |
| nil upvalue gives nil | Strict | an upvalue that exists and is nil gives nil without an error | Test the name pointer that lua_getupvalue returns, or the index. Do not raise an error because the value is nil |
| returns only the value | Strict | the call gives exactly one result | Do not return the name of lua_getupvalue before the value. The name is empty in Roblox |
| accepts a stack level | Strict | level 1 reads an upvalue of the function that makes the call | If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function |
<!-- checks:end -->

## See also

- [`debug.getupvalues`](debug.getupvalues.md): all upvalues
- [`debug.setupvalue`](debug.setupvalue.md): changes the value
- sUNC: <https://docs.sunc.io/Debug/getupvalue/>
