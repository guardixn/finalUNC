# restoreproto

Puts back the original code of a nested function that `hookproto` changed.

**Optional** | [Closures](../README.md#closures) | Also named `restore_proto`

## Syntax

```luau
restoreproto(Proto: ProtoProxy | (...any) -> ...any): ()
```

## Example

```luau
local function Outer(Value)
    return function()
        return Value
    end
end

local First = Outer(1)
local Proto = debug.getproto(Outer, 1)

hookproto(Proto, function()
    return "hooked"
end)

print(First()) --> hooked

restoreproto(Proto)
print(First()) --> 1
print(Outer(2)()) --> 2
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Proto` | `ProtoProxy` or `(...any) -> ...any` | The handle from `debug.getproto` or `debug.getprotos` |

## Behavior

- New and existing closures of the function run the original code again.
- Each closure still has its own captured values.
- After two hooks, one restore gives the original code. It does not go back to the first hook.
- Other hooked functions stay hooked.

## Errors

| When | What happens |
| --- | --- |
| `Proto` has no hook | An error. Volt, Saiko and Athena document it. Madium does not say what happens. |
| `Proto` is not a proto | An error |

## How to build it

- **Write back every field** that `hookproto` changed, and also `stacksize` in the living closures.
- **Save the original once.** If a second `hookproto` call saves the fields again, it saves the first hook. The original is then lost.
- **Release the hook last.** First swap the arrays back, then drop the registry reference to the hook. In the other order, the garbage collector can free arrays that the target still uses.
- **Never write fields that you did not save.** Raise an error for a proto without a hook.

The checks also use a function of the game: one of the finalUNC lobby, or the default script `FlagUtil` of Roblox. They need a `debug.getproto` that can read it.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"restoreproto"}}
```

**Core checks (2)**

<details>
<summary>new closures run the original again</summary>

**Expected:** a closure that is made after the restore gives the original results

**How to fix:** Save every proto field that hookproto changes, and write all of them back

</details>
<details>
<summary>restores a function of the game</summary>

**Expected:** a nested function of a game script gives its old result again after hookproto and a restore

**How to fix:** Write the saved fields back into the same Proto object. The game made its closures long before the hook, so a new proto does not reach them

</details>

**Edge cases (4)**

<details>
<summary>existing closures keep their captured values</summary>

**Expected:** a closure from before the hook gives its own captured value after the restore

**How to fix:** Do not touch the upvalue references or nups of a closure. Only the proto fields change

</details>
<details>
<summary>removes only the hook of this proto</summary>

**Expected:** a second hooked function of the same outer function stays hooked

**How to fix:** Remove one entry from the hook list. Do not clear the whole list

</details>
<details>
<summary>goes back to the original after two hooks</summary>

**Expected:** one restore gives the original function and not the first hook

**How to fix:** Save the original fields only when the proto has no hook yet. A second hook must not overwrite the saved fields

</details>
<details>
<summary>refuses a proto without a hook</summary>

**Expected:** a restore of a function that is not hooked raises an error

**How to fix:** Raise an error if the proto is not in the hook list. Never write fields back that you did not save

</details>
<!-- checks:end -->

## See also

- [`hookproto`](hookproto.md): replaces the code of a nested Luau function, for every closure that is made from it
- [`isprotohooked`](isprotohooked.md): tells if the code of a nested function is replaced by hookproto
- [`restorefunction`](restorefunction.md): removes every hook from a function, so it runs its first original code again
