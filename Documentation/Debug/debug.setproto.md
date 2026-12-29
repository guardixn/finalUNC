# debug.setproto

Replaces a function that is defined inside another function. The next call of the outer function makes the new one.

**Optional** | Debug

## Syntax

```luau
debug.setproto(Target: (...any) -> ...any | number, Index: number, New: (...any) -> ...any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | The outer function, or a level. |
| `Index` | number | The position of the inner function, as in `debug.getprotos`. |
| `New` | function | The new inner function. |

## Returns

Nothing is documented.

## Behavior

- The effect on closures that exist already is not defined. Expect that they do not change, and use `hookfunction` or `hookproto` for them.
- An inner function that captures nothing can be a saved closure at optimization levels 1 and 2. A change of the proto list alone has no effect on it, so the executor must replace the saved closure too.

> [!WARNING]
> The new function must capture the same number of variables as the old one. The outer function copies them with its own instructions, and these do not change. A different number can crash the game.

## Errors

Errors are not documented.

## Example

```luau
local function Outer(Value, ...)
    local function Inner(...)
        return Value, "old"
    end

    return Inner
end

local function Make(Value, ...)
    local function Replacement(...)
        return Value, "new"
    end

    return Replacement
end

debug.setproto(Outer, 1, Make(0))
print(select(2, Outer(5)())) --> new
```

## Notes for executor developers

1. Compare `nups` of the two protos and raise an error if they differ.
2. Write the `Proto` of the new function to `p[Index - 1]` of the outer `Proto`.
3. Call `luaC_objbarrier`.
4. For an inner function without captured variables, also replace the closure constant that `DUPCLOSURE` reads.

**Common mistakes**

- An index with two offsets of 1, or with none.
- A hook on the outer function. `debug.getproto` then still gives the old one.

## What finalUNC checks

In the finalUNC lobby, a script of the game calls its own outer function after the change, and the check runs the inner function that comes back. In other games, the check replaces the inner function of `FlagUtil.getUserFlag`, a default script of Roblox, for one call.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| outer function makes the new function | Core | the next call of the outer function gives the new inner function | Write the Proto of the replacement to p[index - 1] of the outer Proto and call luaC_objbarrier. NEWCLOSURE reads the Proto from this array |
| changes a function of the game | Core | in the finalUNC lobby, a game function makes the new inner function when a game script calls it. In other games, a default function of Roblox does the same | Write to the array p of the Proto that Roblox loaded. A change that only your own compiled functions know has no effect here |
| replaces an inner function that captures nothing | Strict | after the outer function ran one time, its inner function without captured variables is replaced too | Luau saves the closure of such a function in k, and DUPCLOSURE does not read the array p. Replace this constant too |
| other inner functions stay | Strict | a change of index 2 replaces the second inner function and not the first one | Subtract 1 from the index exactly one time before you use it in the array p |
| debug.getproto gives the replacement | Strict | getconstants of proto 1 has the new text and not the old text | Change the same array p that debug.getproto reads. A hook on the outer function is not enough |
<!-- checks:end -->

## See also

- [`debug.getproto`](debug.getproto.md): reads the inner function
- [`hookproto`](../Closures/hookproto.md): also changes closures that exist
- Copy of the Kawaii docs: <https://github.com/afkar-gg/silly-little-docs>
