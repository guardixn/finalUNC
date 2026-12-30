# getoriginalenv

Returns the globals without the hooks that scripts installed later. A script that needs the real `string.reverse` can take it from here.

**Optional** | [Environment](../README.md#environment)

## Syntax

```luau
getoriginalenv(Target: any?): any
```

## Example

```luau
local Old

Old = hookfunction(string.reverse, newcclosure(function(Text)
    return "hooked"
end))

print(string.reverse("abc")) --> hooked
print(getoriginalenv().string.reverse("abc")) --> cba

hookfunction(string.reverse, Old)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | any? | A table or an object. The result is then its version without hooks. finalUNC checks only the call without it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Original` | {[any]: any} | Without `Target`: a table with the original globals and library tables. |

## Behavior

- The table has the Luau libraries and the Roblox globals, such as `string` and `game`.
- A function in it runs its original code, also while the normal function has a hook.
- Hooks that the executor installs when it starts can still be there.

> [!NOTE]
> The only public source is one sentence in a copy of the Madium docs. It does not say if the table is read-only or if it shows globals that a script adds later, so finalUNC does not check these points.

## How to build it

1. Make the copy when the executor starts, before any script runs.
2. Clone each function: a new C closure with the same C function pointer, or a new Luau closure with its own Proto.
3. Copy the library tables too. If all scripts share one copy, lock each table with `lua_setreadonly`, so no script can change the originals for the others.

**Common mistakes**

- Making the copy at the first call. It already has the hooks of earlier scripts.
- Storing the same closure. A hook changes the closure, so your copy changes with it.
- A metatable with `__index` = the shared table. A replaced global then shows through.

## What finalUNC checks

One check puts a hook on `string.packsize`, calls the copy and removes the hook, all in one frame. It is skipped if `hookfunction` does not work, because the copy then has nothing to prove.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getoriginalenv"}}
```

**Core checks (1)**

<details>
<summary>functions run without a later hook</summary>

**Expected:** string.packsize from the result runs its original code while the normal string.packsize has a hook

**How to fix:** Clone each function when the executor starts, before any script runs. If the copy holds the same closure as the normal globals, a hook changes both

</details>

**Edge cases (1)**

<details>
<summary>gives usable globals</summary>

**Expected:** the result has the Luau libraries and the real game object

**How to fix:** Clone the globals of the executor, with each library table in it, and return that copy

</details>
<!-- checks:end -->

## See also

- [`getgenv`](getgenv.md): the globals as they are now
- [`restorefunction`](../Closures/restorefunction.md): removes a hook from one function
- [`clonefunction`](../Closures/clonefunction.md): the copy that this needs
- Copy of the Madium docs: <https://github.com/afkar-gg/silly-little-docs>
