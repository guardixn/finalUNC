# debug.setproto

Replaces a function that is defined inside another function. The next call of the outer function makes the new one.

**Optional** | [Debug](../README.md#debug)

## Syntax

```luau
debug.setproto(Target: (...any) -> ...any | number, Index: number, New: (...any) -> ...any): ()
```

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

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | The outer function, or a level. |
| `Index` | number | The position of the inner function, as in `debug.getprotos`. |
| `New` | function | The new inner function. |

## Behavior

- The effect on closures that exist already is not defined. Expect that they do not change, and use `hookfunction` or `hookproto` for them.
- An inner function that captures nothing can be a saved closure at optimization levels 1 and 2. A change of the proto list alone has no effect on it, so the executor must replace the saved closure too.

> [!WARNING]
> The new function must capture the same number of variables as the old one. The outer function copies them with its own instructions, and these do not change. A different number can crash the game.

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.setproto"}}
```

**Core checks (2)**

<details>
<summary>outer function makes the new function</summary>

**Expected:** the next call of the outer function gives the new inner function

**How to fix:** Write the Proto of the replacement to p\[index - 1\] of the outer Proto and call luaC\_objbarrier. NEWCLOSURE reads the Proto from this array

</details>
<details>
<summary>changes a function of the game</summary>

**Expected:** in the finalUNC lobby, a game function makes the new inner function when a game script calls it. In other games, a default function of Roblox does the same

**How to fix:** Write to the array p of the Proto that Roblox loaded. A change that only your own compiled functions know has no effect here

</details>

**Edge cases (3)**

<details>
<summary>replaces an inner function that captures nothing</summary>

**Expected:** after the outer function ran one time, its inner function without captured variables is replaced too

**How to fix:** Luau saves the closure of such a function in k, and DUPCLOSURE does not read the array p. Replace this constant too

</details>
<details>
<summary>other inner functions stay</summary>

**Expected:** a change of index 2 replaces the second inner function and not the first one

**How to fix:** Subtract 1 from the index exactly one time before you use it in the array p

</details>
<details>
<summary>debug.getproto gives the replacement</summary>

**Expected:** getconstants of proto 1 has the new text and not the old text

**How to fix:** Change the same array p that debug.getproto reads. A hook on the outer function is not enough

</details>
<!-- checks:end -->

## See also

- [`debug.getproto`](debug.getproto.md): reads the inner function
- [`hookproto`](../Closures/hookproto.md): also changes closures that exist
- Copy of the Kawaii docs: <https://github.com/afkar-gg/silly-little-docs>
