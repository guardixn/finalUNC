# getcallingscript

Returns the game script whose code runs now. Call it inside a hook to see which script made the call.

**Standard** | [Scripts](../README.md#scripts)

## Syntax

```luau
getcallingscript(): (BaseScript | ModuleScript)?
```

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

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `(BaseScript \| ModuleScript)?` | The game script that runs now, or `nil` if the executor made the call |

## Behavior

- The running thread decides. If a game script calls a function of yours, the result is the game script.
- On a thread of the executor the result is `nil`.
- A game script that removed its global `script` is still found.
- If one script calls a function of another module, executors can differ about which of the two is the caller.

## How to build it

This is the work of `getscriptfromthread` for the thread `L` of the call. Share the code.

> [!WARNING]
> Do not read `script` from the environment of the calling function. In a hook, that function is your own code, so the result is wrong for each game call.

- Do not read `script` from `L->gt` either. A game script can empty it to stay hidden.
- If your executor runs its code under a hidden `LocalScript`, return `nil` for that script.

## What finalUNC checks

A game script calls `getcallingscript`, and it also makes a coroutine that runs only this function. In the finalUNC lobby this is the script `Caller`. In other games, finalUNC replaces a function in a loaded module of the PlayerModule for one frame.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getcallingscript"}}
```

**Core checks (3)**

<details>
<summary>finds the game script that calls</summary>

**Expected:** in a function that a game script calls, the result is this game script

**How to fix:** Read the script reference in the data behind lua\_State.userdata of the running thread. Do not use the environment of the function that calls, because in a hook that is your own function

</details>
<details>
<summary>knows a new coroutine of the game script</summary>

**Expected:** a game script makes a coroutine that runs getcallingscript itself. This thread has no Luau function on its stack, and the result is still the game script

**How to fix:** Read the script reference in the data behind lua\_State.userdata. A new thread copies it from its parent. A search for a game function on the stack finds nothing here

</details>
<details>
<summary>gives nil on an executor thread</summary>

**Expected:** a call from this check gives nil

**How to fix:** If the running thread belongs to the executor, return nil. If your executor uses a hidden LocalScript, do not return it

</details>

**Edge cases (3)**

<details>
<summary>gives nil on new executor threads</summary>

**Expected:** a coroutine and a task.defer thread of the executor give nil

**How to fix:** A new thread copies the script reference of its parent. Make sure that the parent thread of the executor has none

</details>
<details>
<summary>ignores a false script global</summary>

**Expected:** executor code whose global script is a LocalScript still gets nil

**How to fix:** Do not read the global script from lua\_State.gt or from the environment of the caller. Any code can write that global

</details>
<details>
<summary>works when the script global is nil</summary>

**Expected:** a game script that has no script global is still found

**How to fix:** The global script is a normal value that game code can remove to hide itself. Use the reference that the engine stores for each thread

</details>
<!-- checks:end -->

## See also

- [`getscriptfromthread`](getscriptfromthread.md): the same question for any thread
- [`checkcaller`](../Closures/checkcaller.md): asks only if the executor made the call
- [`hookmetamethod`](../Closures/hookmetamethod.md): makes the hook of the example
- [`getnamecallmethod`](../Metatable/getnamecallmethod.md): tells which method the hook got
