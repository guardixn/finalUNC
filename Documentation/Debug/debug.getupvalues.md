# debug.getupvalues

Returns all upvalues of a Luau function: the variables from outside that it captures. This is how a script reaches the local tables of a game script.

**Standard** | [Debug](../README.md#debug) | Also named `getupvalues`

## Syntax

```luau
debug.getupvalues(Target: (...any) -> ...any | number): {[number]: any}
```

## Example

```luau
local Items, Owner = {}, {}

local function Count()
    return #Items, Owner
end

local List = debug.getupvalues(Count)

print(List[1] == Items, List[2] == Owner) --> true true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Upvalues` | {[number]: any} | A new table. Key `i` holds upvalue `i`. A function without upvalues gives an empty table. |

## Behavior

- An upvalue that is `nil` leaves a hole, and the later ones keep their index. Use `for ... in` and not `#`.
- The index is the same as in `debug.getupvalue`.
- The values are the real objects, so a change inside a table reaches the function. A new value in the result does not. Use `debug.setupvalue` for that.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | sUNC raises an error. Athena and Lynx return the upvalues of the C function. |
| `Target` is not a function and not a level | An error is usual. No document gives a rule. |

## How to build it

1. Check `isC` and raise an error for a C function.
2. Loop over `nupvalues` of the closure.
3. If a slot holds an `UpVal`, read the value through its `v` pointer.
4. Store each value with `lua_rawseti` and its real index.

**Common mistakes**

- `table.insert`. A `nil` value moves the later entries down.
- Giving out the upvalues of C functions. They can hold private objects of the engine.
- A saved copy from the time when the closure was made.

## What finalUNC checks

In the finalUNC lobby, a script of the game holds a random number and a random text in upvalues, and only the server can tell if your answer is right. In other games, the check reads `BaseOcclusion.new` of the default camera scripts. Its only upvalue is the table that the module returns.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.getupvalues"}}
```

**Core checks (4)**

<details>
<summary>returns every captured value</summary>

**Expected:** keys 1 to 4 are the captured table, number, text and function in the order in which the function uses them

**How to fix:** Copy uprefs\[0\] to uprefs\[nupvalues - 1\] to the keys 1 to nupvalues. If a slot holds an UpVal, read through its v pointer

</details>
<details>
<summary>reads a function of the game</summary>

**Expected:** in the finalUNC lobby, the two upvalues of a game function are the number and the text that the server knows. In other games, the default function BaseOcclusion.new gives only the table BaseOcclusion

**How to fix:** Read the uprefs of closures that Roblox loaded in the same way as those of the executor. The count is nupvalues of the closure

</details>
<details>
<summary>function without upvalues gives an empty table</summary>

**Expected:** the table has no entries

**How to fix:** Return a new empty table when nupvalues is 0. Do not return nil

</details>
<details>
<summary>gives the current value</summary>

**Expected:** after another function adds 1 to the shared variable, entry 1 is also higher by 1

**How to fix:** Read the UpVal at each call. Do not keep a copy from the time when the closure was made

</details>

**Edge cases (6)**

<details>
<summary>C function gives no values</summary>

**Expected:** debug.getupvalues(math.abs) raises an error (sUNC) or gives an empty table

**How to fix:** Check isC first and raise an error. The upvalues of a C closure can hold private objects of the engine

</details>
<details>
<summary>reads a variable while its owner runs</summary>

**Expected:** a variable that still lives on the stack of the function that declared it is in the list

**How to fix:** An open UpVal has its value on the stack of the owner. Read through the v pointer in both states, and do not read u.value

</details>
<details>
<summary>nil upvalue leaves a hole</summary>

**Expected:** key 2 is empty and the values after it keep their index

**How to fix:** Use lua\_rawseti with the real index. A list made with table.insert moves the later entries down

</details>
<details>
<summary>indexes match debug.getupvalue</summary>

**Expected:** entry i is the same value as debug.getupvalue(Function, i)

**How to fix:** Use the same order and the same 1-based index in both functions

</details>
<details>
<summary>handles many upvalues</summary>

**Expected:** a function that captures 100 tables gives all of them in order

**How to fix:** Use nupvalues as the limit, and make space on the stack with lua\_checkstack if you push more than one value

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 gives the upvalues of the function that makes the call

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<!-- checks:end -->

## See also

- [`debug.getupvalue`](debug.getupvalue.md): one upvalue
- [`debug.setupvalue`](debug.setupvalue.md): changes one
- [`filtergc`](../Environment/filtergc.md): finds a function by its upvalues
- sUNC: <https://docs.sunc.io/Debug/getupvalues/>
