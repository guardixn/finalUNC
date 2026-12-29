# getcallingscript

Returns the game script whose code runs now. Call it inside a hook to see which script made the call.

**Standard** | Scripts

## Syntax

```luau
getcallingscript(): (BaseScript | ModuleScript)?
```

## Parameters

This function has no parameters.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `(BaseScript \| ModuleScript)?` | The game script that runs now, or `nil` if the executor made the call |

## Behavior

- The running thread decides. If a game script calls a function of yours, the result is the game script.
- On a thread of the executor the result is `nil`.
- A game script that removed its global `script` is still found.
- If one script calls a function of another module, executors can differ about which of the two is the caller.

## Errors

`getcallingscript` raises no errors.

## Example

```luau
print(getcallingscript()) -- nil

local Original
Original = hookmetamethod(game, "__namecall", function(Self, ...)
    if not checkcaller() and getnamecallmethod() == "FireServer" then
        warn(getcallingscript(), "fired", Self)
    end

    return Original(Self, ...)
end)
```

## Notes for executor developers

This is the work of `getscriptfromthread` for the thread `L` of the call. Share the code.

> [!WARNING]
> Do not read `script` from the environment of the calling function. In a hook, that function is your own code, so the result is wrong for each game call.

- Do not read `script` from `L->gt` either. A game script can empty it to stay hidden.
- If your executor runs its code under a hidden `LocalScript`, return `nil` for that script.

## What finalUNC checks

A game script calls `getcallingscript`, and it also makes a coroutine that runs only this function. In the finalUNC lobby this is the script `Caller`. In other games, finalUNC replaces a function in a loaded module of the PlayerModule for one frame.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| finds the game script that calls | Core | in a function that a game script calls, the result is this game script | Read the script reference in the data behind lua_State.userdata of the running thread. Do not use the environment of the function that calls, because in a hook that is your own function |
| knows a new coroutine of the game script | Core | a game script makes a coroutine that runs getcallingscript itself. This thread has no Luau function on its stack, and the result is still the game script | Read the script reference in the data behind lua_State.userdata. A new thread copies it from its parent. A search for a game function on the stack finds nothing here |
| gives nil on an executor thread | Core | a call from this check gives nil | If the running thread belongs to the executor, return nil. If your executor uses a hidden LocalScript, do not return it |
| gives nil on new executor threads | Strict | a coroutine and a task.defer thread of the executor give nil | A new thread copies the script reference of its parent. Make sure that the parent thread of the executor has none |
| ignores a false script global | Strict | executor code whose global script is a LocalScript still gets nil | Do not read the global script from lua_State.gt or from the environment of the caller. Any code can write that global |
| works when the script global is nil | Strict | a game script that has no script global is still found | The global script is a normal value that game code can remove to hide itself. Use the reference that the engine stores for each thread |
<!-- checks:end -->

## See also

- [`getscriptfromthread`](getscriptfromthread.md): the same question for any thread
- [`checkcaller`](../Closures/checkcaller.md): asks only if the executor made the call
- [`hookmetamethod`](../Closures/hookmetamethod.md): makes the hook of the example
- [`getnamecallmethod`](../Metatable/getnamecallmethod.md): tells which method the hook got
