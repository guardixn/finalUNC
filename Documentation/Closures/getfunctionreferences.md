# getfunctionreferences

Returns every living table, function and thread that holds a function. Use it to find out who can call a function.

**Optional** | [Closures](../README.md#closures) | Also named `get_function_references`

## Syntax

```luau
getfunctionreferences(Target: (...any) -> ...any): {any}
```

## Example

```luau
local function Target()
end

local Holder = {
    Callback = Target
}

local References = getfunctionreferences(Target)

print(table.find(References, Holder) ~= nil) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to look for |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Holders` | `{any}` | A list of tables, functions and threads in no fixed order |

## Behavior

- A table is in the list if the function is one of its values.
- A Luau function is in the list if the target is one of its upvalues.
- A thread is in the list if the target is on its stack, such as in a local of a suspended coroutine.
- The function that calls `getfunctionreferences` can be in the list too, because it holds the target.

The function walks the whole heap, so it is slow in a large game. Call it once and keep the result.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error |
| The heap changes during the walk | Madium can raise an error. A new call usually works, and finalUNC tries five times. |

## How to build it

Walk the garbage collector pages with `luaM_visitgco`. Skip objects that `isdead` reports.

- **Tables:** compare the array part up to `sizearray` and each node.
- **Luau closures:** compare each entry in `uprefs`. If the entry is an `UpVal`, follow its `v` pointer. A captured variable that changes is stored this way.
- **C closures:** compare `upvals`.
- **Threads:** compare the values from `stack` to `top`.
- **Compare pointers.** Two closures of one proto are different functions.

Collect the pointers first and make the Luau table later. A push can allocate memory and start the garbage collector during the walk.

finalUNC also asks for the holders of `string.reverse`. The `string` library of Roblox must be one of them, and no script of the executor made it.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfunctionreferences"}}
```

**Core checks (3)**

<details>
<summary>finds a table that holds the function</summary>

**Expected:** a table with the function as a value is in the list

**How to fix:** Walk the heap with luaM\_visitgco. For each table, compare the array part and the node values with the closure pointer

</details>
<details>
<summary>finds a table of Roblox</summary>

**Expected:** the string library is in the list for string.reverse

**How to fix:** Walk all pages of the heap. A list of the tables that your scripts made misses the tables of Roblox and of the game

</details>
<details>
<summary>leaves out objects without the function</summary>

**Expected:** a table that holds another function is not in the list

**How to fix:** Return only the objects with a reference to the argument, not the whole heap. Compare the closure pointer and not the proto

</details>

**Edge cases (3)**

<details>
<summary>finds a closure that captured the function</summary>

**Expected:** a Luau function with the target as an upvalue is in the list

**How to fix:** For each Luau closure, compare uprefs, and follow the v pointer if the slot holds an UpVal. For each C closure, compare upvals

</details>
<details>
<summary>finds a thread that holds the function</summary>

**Expected:** a suspended coroutine with the function in a local is in the list

**How to fix:** For each thread, compare the values from stack up to top. A suspended thread keeps its locals there

</details>
<details>
<summary>refuses a value that is not a function</summary>

**Expected:** a table raises an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TFUNCTION)

</details>
<!-- checks:end -->

## See also

- [`getobjectreferences`](getobjectreferences.md): returns every living table, function and thread that holds an object
- [`getgc`](../Environment/getgc.md): returns a list of the live objects that the Luau garbage collector tracks
- [`filtergc`](../Environment/filtergc.md): searches the live Luau heap for functions or tables that match each given condition
