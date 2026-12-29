# restorefunction

Removes every hook from a function, so it runs its first original code again. Call it when your script stops, so that nothing of it stays in the game.

**Standard** | Closures | Also named `restorefunc`, `restoreclosure`

## Syntax

```luau
restorefunction(Target: (...any) -> ...any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The hooked function. Pass the function that you gave to `hookfunction`, not the original that it returned. |

## Returns

Nothing.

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

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| the VM runs the original again | Core | Text:reverse() gives the reversed text again after a hook on string.reverse and a restore | Write the old c.f and c.cont back into the Closure object. For Text:reverse(), the VM reads the function from the metatable of strings, so a new function in a table does not reach this call |
| removes a hook | Core | a Luau function and a C function give their old results again, after a Luau hook and after a C hook | Write back the entry point that the target had before the first hook. For a C function, put c.f and c.cont back together and leave c.upvals alone |
| works with newcclosure functions | Core | a newcclosure target runs its wrapped function again, and each type of target loses a newcclosure hook | Put the old entry back in the wrapper map, not only c.f. Without its entry, the generic newcclosure handler runs the hook or finds nothing |
| removes all hooks at once | Core | one call after three hooks brings back the first original function | Save the state of the target only when it has no entry in the hook map yet. If each hook overwrites the saved state, one restore goes back only one step |
| works again and again | Core | ten rounds of hook and restore on one function give the right result each time | Delete the entry of the target from the hook map on each restore. An entry that stays makes the next hook save a wrong original |
| restores only the given function | Core | a second function with the same hook stays hooked | Use the Closure pointer of the target as the key of the hook map. A key that comes from the hook, the proto or the C function removes other hooks too |
| raises an error without a hook | Strict | a function that never had a hook gives an error, as the sUNC docs say, and the function still works | Look up the target in the hook map first and call luaL_error when it has no entry. A silent return hides mistakes in scripts |
| a second restore changes nothing | Strict | a second restore acts like a restore of a function that never had a hook, and the target keeps its old behavior | Remove the map entry on a restore. If you restore with a hook to the original, the entry stays and the target keeps an extra layer |
| keeps the live upvalues | Strict | a counter that the original changed during the hook goes on from its last value | Do not save and write back upvalue values. Leave the UpVal pointers in the target, so all functions that share them see one value |
| brings back the debug information | Strict | debug.info(Target, "slna") gives the same values as before the hook | Restore the proto of a Luau target, or c.debugname and isC of a C target. Save these fields once, before the first hook |
| every original still works | Strict | after the restore, the first original runs the real function and the second original runs the first hook | Do not free the saved closures on a restore. Scripts can keep the originals, so let the garbage collector decide |
| works from inside the hook | Strict | a hook that restores its own target still returns its values, and the next call runs the original | The hook is on the call stack at this moment. Do not free the hook, its stub or its map entry data while a CallInfo uses it, and do not touch its upvalues |
| a waiting hook can finish | Strict | a thread that waits in the hook during the restore gets its results when it goes on | On a resume, the VM calls the c.cont that the closure has at that moment. Keep a continuation that can finish the old frame, and keep the hook alive until the frame ends |
| a builtin is native again | Strict | a copy of math.frexp gives its own results and its own error text again | Put c.f, c.cont and c.debugname of the target back. luaL_argerror reads the name in the error text from c.debugname of the running closure |
| rejects values that are not functions | Strict | a number, a string, a table and nil raise an error | Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION) |
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`isfunctionhooked`](isfunctionhooked.md): tells whether a function has a hook at this moment
- [`restoreproto`](restoreproto.md): puts back the original code of a nested function that hookproto changed
