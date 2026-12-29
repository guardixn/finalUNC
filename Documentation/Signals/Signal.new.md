# Signal.new

Makes a signal that scripts can connect to and fire. It works like a `BindableEvent`, but it needs no Instance.

**Extended** | Signals | Aliases: `VoltSignal.new`, `PsmSignal.new`, `MadiumSignal.new`, `SynSignal.new`

## Syntax

```luau
Signal.new(): Signal
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `Signal` | A new signal without connections |

| Method | What it does |
| --- | --- |
| `Connect(Action: (...any) -> ()): Connection` | Runs `Action` for each `Fire` |
| `Once(Action: (...any) -> ()): Connection` | Runs `Action` for the next `Fire` only |
| `Wait(): ...any` | Yields until the next `Fire` and returns its values |
| `Fire(...: any): ()` | Runs all connected functions and wakes all waiting threads |

The connection has the method `Disconnect()`. In Volt it also has the field `Connected`.

## Behavior

- Each function gets all values. A nil value counts.
- Each signal has its own connections. `Fire` without connections does nothing.
- The library has another name in each executor: `VoltSignal`, `PsmSignal` in Potassium, `MadiumSignal`, `SynSignal` in Synapse X V3.
- `SynSignal` has no `Once` in its documents. Athena also has `Destroy`.
- No document says if the functions run before `Fire` returns, so do not depend on it.
- It is not an `RBXScriptSignal`. Functions such as `getconnections` do not have to accept it.

> [!WARNING]
> Do not fire the signal inside a `Once` function. If the executor removes the connection after the call, the function runs again without end.

## Errors

| When | What happens |
| --- | --- |
| `Wait` in a thread that cannot yield | Real raises an error |

## Example

```luau
local Loaded = Signal.new()
local Connection = Loaded:Connect(function(Name, Size)
    print(Name, Size)
end)

Loaded:Fire("map", 12) --> map 12
task.wait()
Connection:Disconnect()
Loaded:Fire("sound", 3)

task.delay(0, function()
    Loaded:Fire("done")
end)
print(Loaded:Wait()) --> done
```

## Notes for executor developers

1. Keep a list in the signal object: a registry reference for each function and for each waiting thread. Without it, the garbage collector removes a thread that only the signal knows.
2. In `Fire`, take the number of values from `lua_gettop` and copy the list, because a function can disconnect itself.
3. Remove a `Once` entry, then run its function.
4. Give each function its own thread, with the identity and the capabilities of the thread that connected it.
5. Move the values to waiting threads with `lua_xmove` and resume them with the full count.

Common mistakes:

- The list is in the metatable, so all signals share it.
- The functions run with the identity of a game script. Real fixed this in version 3.1.0.
- A nil value ends the list of values.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| Fire runs each connected function | Core | Fire(7, "x") runs both connected functions one time with 7 and "x" | Keep a list of registry references in the signal object. Fire calls each function in the list with all values |
| Disconnect stops one function | Core | after Disconnect, Fire runs only the other function | Disconnect removes the entry of its own connection from the list of the signal. Do not clear the whole list |
| Once runs one time | Core | two Fire calls run the Once function one time, with the values of the first call | Remove the connection from the list when its function runs for the first time |
| Wait returns all values of the next Fire | Core | a thread in Wait() continues after Fire(1, "two", 3) with these three values | Yield the thread and keep a registry reference to it. In Fire, move all values with lua_xmove and resume the thread with the full count |
| Fire keeps the number of values | Strict | Fire(nil, 2, nil) gives the function exactly 3 values | Take the count from lua_gettop, or use table.pack with its n field. The # operator gives a wrong count when a value is nil |
| function keeps the rights of its script | Strict | a function that Fire runs can call Instance:GetDebugId(), as it can in a normal thread | Give each new thread the identity and the capabilities of the thread that called Connect. A signal thread from lua_newthread starts without them |
| two signals are independent | Strict | Fire on one signal does not run a function of a second signal | Store the connection list in each signal object. Do not share one list in the metatable or in a global |
| Fire works without connections | Strict | Fire on a new signal raises no error | Handle an empty list in Fire. A new signal must have a list, not a null pointer |
| the optional field Connected is correct | Strict | if the connection has Connected, it is true for a live connection and false after Disconnect | Read the state of the connection at each index. You can also remove the field, because only some executors have it |
<!-- checks:end -->

## See also

- [firesignal](firesignal.md): fires a signal of Roblox
- [Connection](Connection.md): the object that `getconnections` returns
