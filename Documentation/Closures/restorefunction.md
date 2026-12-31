# restorefunction

Removes every hook from a function, so it runs its first original code again. Call it when your script stops, so that nothing of it stays in the game.

**Standard** | [Closures](../README.md#closures) | Also named `restorefunc`, `restoreclosure`

## Syntax

```luau
restorefunction(Target: (...any) -> ...any): ()
```

## Example

```luau
local function Greet()
    return "hello"
end

hookfunction(Greet, function()
    return "first hook"
end)
hookfunction(Greet, function()
    return "second hook"
end)

print(Greet()) --> second hook
restorefunction(Greet)
print(Greet()) --> hello
print(pcall(restorefunction, Greet)) --> false, and an error message
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The hooked function. Pass the function that you gave to `hookfunction`, not the original that it returned. |

## Behavior

- One call removes the complete chain of hooks, also when the function was hooked many times.
- Only `Target` changes. Other functions with the same hook stay hooked.
- The function value stays the same. Old references and table keys still work.
- The upvalues are the live ones. If the original changed a counter during the hook, the restored function goes on from that value.
- `debug.info` gives the same values as before the first hook.
- Originals that `hookfunction` returned still run their old behavior.
- A hook that runs or waits at this moment finishes with its own code. A hook can restore its own target.
- You can hook the function again after the restore.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error |
| `Target` has no hook | An error, as the sUNC docs say. Athena and Madium do nothing in this case, so they do not pass this check. |

## How to build it

Save the first state once, when the target has no entry in the hook map. On a restore, write that state back and delete the entry.

- Luau target: put the old proto back. If your hook never touched `uprefs` and `env`, there is nothing else to restore.
- C target: put `c.f` and `c.cont` back together. The client keeps both fields encoded, so use its accessors.
- `newcclosure` target: put the old wrapper entry back too.

finalUNC first proves that `hookfunction` works, and skips the checks if it does not. The proof hooks `string.reverse` and reads `Text:reverse()`, which no Luau code can redirect.

Do not free the stub, the hook or the saved closures in this function. A thread can still run them or wait in them, and a script can still hold an original. Keep a registry reference until no `CallInfo` of a thread uses them. When a thread resumes a C frame, the VM calls the `c.cont` that the closure has now, so that continuation must be able to finish the old frame.

> [!WARNING]
> Common mistakes:
>
> - The function removes only the last hook.
> - It hooks the target with the original and leaves the map entry, so `isfunctionhooked` stays `true`.
> - It returns without an error when there is no hook.
> - It writes old upvalue values back.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"restorefunction"}}
```

**Core checks (7)**

<details>
<summary>the VM runs the original again</summary>

**Expected:** Text:reverse() gives the reversed text again after a hook on string.reverse and a restore

**How to fix:** Write the old c.f and c.cont back into the Closure object. For Text:reverse(), the VM reads the function from the metatable of strings, so a new function in a table does not reach this call

</details>
<details>
<summary>removes a hook</summary>

**Expected:** a Luau function and a C function give their old results again, after a Luau hook and after a C hook

**How to fix:** Write back the entry point that the target had before the first hook. For a C function, put c.f and c.cont back together and leave c.upvals alone

</details>
<details>
<summary>works with newcclosure functions</summary>

**Expected:** a newcclosure target runs its wrapped function again, and each type of target loses a newcclosure hook

**How to fix:** Put the old entry back in the wrapper map, not only c.f. Without its entry, the generic newcclosure handler runs the hook or finds nothing

</details>
<details>
<summary>removes all hooks at once</summary>

**Expected:** one call after three hooks brings back the first original function

**How to fix:** Save the state of the target only when it has no entry in the hook map yet. If each hook overwrites the saved state, one restore goes back only one step

</details>
<details>
<summary>works again and again</summary>

**Expected:** ten rounds of hook and restore on one function give the right result each time

**How to fix:** Delete the entry of the target from the hook map on each restore. An entry that stays makes the next hook save a wrong original

</details>
<details>
<summary>restores only the given function</summary>

**Expected:** a second function with the same hook stays hooked

**How to fix:** Use the Closure pointer of the target as the key of the hook map. A key that comes from the hook, the proto or the C function removes other hooks too

</details>
<details>
<summary>a game script gets the old result back</summary>

**Expected:** a game script calls its own function and gets the text of the hook, and after restorefunction the old text

**How to fix:** Undo the change in the Closure object itself. Then every script that holds the function runs the original again

</details>

**Edge cases (10)**

<details>
<summary>raises an error without a hook</summary>

**Expected:** a function that never had a hook gives an error, as the sUNC docs say, and the function still works

**How to fix:** Look up the target in the hook map first and call luaL\_error when it has no entry. A silent return hides mistakes in scripts

</details>
<details>
<summary>a second restore changes nothing</summary>

**Expected:** a second restore acts like a restore of a function that never had a hook, and the target keeps its old behavior

**How to fix:** Remove the map entry on a restore. If you restore with a hook to the original, the entry stays and the target keeps an extra layer

</details>
<details>
<summary>keeps the live upvalues</summary>

**Expected:** a counter that the original changed during the hook goes on from its last value

**How to fix:** Do not save and write back upvalue values. Leave the UpVal pointers in the target, so all functions that share them see one value

</details>
<details>
<summary>brings back the debug information</summary>

**Expected:** debug.info(Target, "slna") gives the same values as before the hook

**How to fix:** Restore the proto of a Luau target, or c.debugname and isC of a C target. Save these fields once, before the first hook

</details>
<details>
<summary>every original still works</summary>

**Expected:** after the restore, the first original runs the real function and the second original runs the first hook

**How to fix:** Do not free the saved closures on a restore. Scripts can keep the originals, so let the garbage collector decide

</details>
<details>
<summary>works from inside the hook</summary>

**Expected:** a hook that restores its own target still returns its values, and the next call runs the original

**How to fix:** The hook is on the call stack at this moment. Do not free the hook, its stub or its map entry data while a CallInfo uses it, and do not touch its upvalues

</details>
<details>
<summary>a waiting hook can finish</summary>

**Expected:** a thread that waits in the hook during the restore gets its results when it goes on

**How to fix:** On a resume, the VM calls the c.cont that the closure has at that moment. Keep a continuation that can finish the old frame, and keep the hook alive until the frame ends

</details>
<details>
<summary>a builtin is native again</summary>

**Expected:** a copy of math.frexp gives its own results and its own error text again

**How to fix:** Put c.f, c.cont and c.debugname of the target back. luaL\_argerror reads the name in the error text from c.debugname of the running closure

</details>
<details>
<summary>two functions that hook each other go back</summary>

**Expected:** after A gets the hook B and B gets the hook A, a restore of both gives each one its own result

**How to fix:** Save the first code of each closure at its first hook. If the second hook reads the code of A at that moment, it saves the hook as the original of B

</details>
<details>
<summary>rejects values that are not functions</summary>

**Expected:** a number, a string, a table and nil raise an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TFUNCTION)

</details>
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`isfunctionhooked`](isfunctionhooked.md): tells whether a function has a hook at this moment
- [`restoreproto`](restoreproto.md): puts back the original code of a nested function that hookproto changed
