# firesignal

Runs all Luau functions that are connected to a signal, with the values that you give. The event does not really happen: the instance does not change, and the server gets nothing.

**Standard** | Signals | Alias: `fire_signal`

## Syntax

```luau
firesignal(Signal: RBXScriptSignal, ...: any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal whose functions you want to run |
| `...` | `any` | The values for the functions. You can leave them out |

## Returns

Nothing.

## Behavior

- Each connected Luau function runs one time, before `firesignal` returns. `Workspace.SignalBehavior` has no effect.
- The functions get exactly your values. A nil value counts, a table stays the same table, and the types can differ from those of the real event.
- Each function runs in its own thread. A yield or an error in one does not stop the others.
- A function from `Signal:Once()` runs one time, then its connection is gone.
- A thread in `Signal:Wait()` continues with your values. Synapse X V3 skips it.
- Engine and CoreScript connections do not run. [cfiresignal](cfiresignal.md) runs those too.
- For disabled connections executors differ. The order of the functions is not defined.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is not a signal | An error |
| A connected function raises an error | The error goes to the console, not to the caller |

## Example

```luau
local Part = Instance.new("Part")

Part.Touched:Connect(function(Other)
    print("Touched by", Other)
end)

firesignal(Part.Touched, "nothing real") --> Touched by nothing real
firesignal(Part.Touched) --> Touched by nil
```

## Notes for executor developers

1. Check the type of argument 1, then find the slot list of the signal.
2. Read the next slot before each call, because a function can disconnect its own slot.
3. Skip slots of the engine and of other Luau states.
4. For a `Once` slot, disconnect it first. For a `Wait` slot, resume its thread.
5. For all others, make a thread with `lua_newthread`, give it the identity of the connected thread, move the function and the values to it, and resume it.

Common mistakes:

- The event descriptor of the engine is fired. That path checks and copies the values, uses the deferred queue and runs engine connections.
- `lua_call` runs the functions. A yield then raises an error.
- One thread runs all functions, so a yield stops those after it.
- The values are counted with `#`. A nil value gives a wrong count.
- The function loops over `getconnections` and calls `Entry.Function`. A waiting thread has no function, so it never wakes.

## What finalUNC checks

The first check fires `Sound.DidLoop` of a new `Sound` with a random text and a random number. Nothing in Luau can cause this event with these values, so the function must really call what is connected.

In the finalUNC lobby, a private function of a game script counts its calls. The server picks how often finalUNC calls `firesignal` and compares the count.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| runs each connected function once | Core | Sound.DidLoop of a new Sound has three connected functions. Each one runs one time with the random text and the random number of the call | Walk the whole slot list of the signal. Read the next pointer before each call, because the function can disconnect its own slot. BindableEvent:Fire and a write to a property cannot make this event |
| runs the function of a game script | Core | in the lobby, a private function of the script Vault runs one time for each call. The server picks how often this check calls firesignal, and compares the count | Call each function that belongs to the Luau state of the caller, whoever connected it. Do not skip the connections of the game |
| runs a Once function one time | Strict | of two firesignal calls, only the first one runs a function from Signal:Once(), with its 3 values | A Once slot is a normal Luau slot with a flag. Call its function, and disconnect the slot before the call, as the engine does |
| wakes a thread in Wait | Strict | a thread in Signal:Wait() continues with the 3 values of firesignal | A slot from Wait has a thread and no function. Resume that thread with the values. A loop over Connection.Function misses it |
| runs the functions before it returns | Strict | the function already ran on the line after firesignal, also in a game with deferred signals | Resume each function at once and ignore Workspace.SignalBehavior. Do not send the call through the event queue of the engine |
| keeps the number of values | Strict | no values give 0 values, and nil values at any position are counted | Take the count from lua_gettop minus the signal, or use table.pack with its n field. The # operator stops at a nil value |
| passes values by reference | Strict | the function gets the same table and the same function that the caller gave | Push the original values. If you convert them to engine values first, as BindableEvent:Fire does, the function gets copies |
| accepts values of a different type | Strict | NumberValue.Changed gives the function the text "text" when the caller passes it | Do not compare the values with the signature of the event. That check belongs to the engine event, and firesignal does not use the engine event |
| does not wait for a function that yields | Strict | firesignal returns while a function waits, the other function runs, and the first one finishes later | Give each function its own thread with lua_newthread, as task.spawn does. With lua_call or one shared thread, a yield stops the others |
| an error in one function does not stop the others | Strict | firesignal raises no error, and the functions before and after the bad one run | Run each function in its own thread. Send the error to the console, as task.spawn does, and continue with the next slot |
| function keeps the rights of its script | Strict | a function of this script can call Instance:GetDebugId() when firesignal runs it, as it can in a normal thread | Copy the identity and the capabilities of the thread that connected the function to each new thread. lua_newthread alone does not do this |
| changes nothing else | Strict | the property keeps its value, and the same event of a second instance does not fire | Call the functions of this slot list only. Do not set the property, and do not fire the event descriptor, which all instances of the class share |
| rejects a value that is not a signal | Strict | a string and an Instance raise an error | Check that the first argument is an RBXScriptSignal userdata before you read its pointer. Without this check, a wrong value can crash the client |
<!-- checks:end -->

## See also

- [defersignal](defersignal.md): the same, but later
- [replicatesignal](replicatesignal.md): sends an event to the server
- [getconnections](getconnections.md): fires only one connection
