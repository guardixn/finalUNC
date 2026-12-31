# firesignal

Runs all Luau functions that are connected to a signal, with the values that you give. The event does not really happen: the instance does not change, and the server gets nothing.

**Standard** | [Signals](../README.md#signals) | Also named `fire_signal`

## Syntax

```luau
firesignal(Signal: RBXScriptSignal, ...: any): ()
```

## Example

```luau
local Part = Instance.new("Part")

Part.Touched:Connect(function(Other)
    print("Touched by", Other)
end)

firesignal(Part.Touched, "nothing real") --> Touched by nothing real
firesignal(Part.Touched) --> Touched by nil
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal whose functions you want to run |
| `...` | `any` | The values for the functions. You can leave them out |

## Behavior

- Each connected Luau function runs one time, before `firesignal` returns. `Workspace.SignalBehavior` has no effect.
- The functions get exactly your values. A nil value counts, a table stays the same table, and the types can differ from those of the real event.
- Each function runs in its own thread. A yield or an error in one does not stop the others.
- A function from `Signal:Once()` runs one time, then its connection is gone.
- A thread in `Signal:Wait()` continues with your values. Synapse X V3 skips it.
- Functions that code in an `Actor` connected run too, with copies of the values.
- Engine and CoreScript connections do not run. [cfiresignal](cfiresignal.md) runs those too.
- For disabled connections executors differ. The order of the functions is not defined.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is not a signal | An error |
| A connected function raises an error | The error goes to the console, not to the caller |

## How to build it

1. Check the type of argument 1, then find the slot list of the signal.
2. Read the next slot before each call, because a function can disconnect its own slot.
3. Skip slots of the engine and of CoreScripts. For a slot of an Actor, copy the values to its Luau state, make the thread there and resume it. A function or a table of one state never goes on the stack of another one.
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

In the finalUNC lobby, a private function of a game script counts its calls.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"firesignal"}}
```

**Core checks (2)**

<details>
<summary>runs each connected function once</summary>

**Expected:** Sound.DidLoop of a new Sound has three connected functions. Each one runs one time with the random text and the random number of the call

**How to fix:** Walk the whole slot list of the signal. Read the next pointer before each call, because the function can disconnect its own slot. BindableEvent:Fire and a write to a property cannot make this event

</details>
<details>
<summary>runs the function of a game script</summary>

**Expected:** in the lobby, a private function of the script Vault runs one time for each call. The check calls firesignal a random number of times

**How to fix:** Call each function that belongs to the Luau state of the caller, whoever connected it. Do not skip the connections of the game

</details>

**Edge cases (16)**

<details>
<summary>runs a function in an Actor</summary>

**Expected:** code in an Actor connects to the event. It gets the values of BindableEvent:Fire, and then the values of firesignal

**How to fix:** One signal holds the connections of all Luau states. For a slot of another state, copy each value to that state, make the thread there and resume it. Never push a function of one state on another one

</details>
<details>
<summary>runs a Once function one time</summary>

**Expected:** of two firesignal calls, only the first one runs a function from Signal:Once(), with its 3 values

**How to fix:** A Once slot is a normal Luau slot with a flag. Call its function, and disconnect the slot before the call, as the engine does

</details>
<details>
<summary>wakes a thread in Wait</summary>

**Expected:** a thread in Signal:Wait() continues with the 3 values of firesignal

**How to fix:** A slot from Wait has a thread and no function. Resume that thread with the values. A loop over Connection.Function misses it

</details>
<details>
<summary>runs the functions before it returns</summary>

**Expected:** the function already ran on the line after firesignal, also in a game with deferred signals

**How to fix:** Resume each function at once and ignore Workspace.SignalBehavior. Do not send the call through the event queue of the engine

</details>
<details>
<summary>keeps the number of values</summary>

**Expected:** no values give 0 values, and nil values at any position are counted

**How to fix:** Take the count from lua\_gettop minus the signal, or use table.pack with its n field. The # operator stops at a nil value

</details>
<details>
<summary>passes values by reference</summary>

**Expected:** the function gets the same table and the same function that the caller gave

**How to fix:** Push the original values. If you convert them to engine values first, as BindableEvent:Fire does, the function gets copies

</details>
<details>
<summary>accepts values of a different type</summary>

**Expected:** NumberValue.Changed gives the function the text "text" when the caller passes it

**How to fix:** Do not compare the values with the signature of the event. That check belongs to the engine event, and firesignal does not use the engine event

</details>
<details>
<summary>does not wait for a function that yields</summary>

**Expected:** firesignal returns while a function waits, the other function runs, and the first one finishes later

**How to fix:** Give each function its own thread with lua\_newthread, as task.spawn does. With lua\_call or one shared thread, a yield stops the others

</details>
<details>
<summary>an error in one function does not stop the others</summary>

**Expected:** firesignal raises no error, and the functions before and after the bad one run

**How to fix:** Run each function in its own thread. Send the error to the console, as task.spawn does, and continue with the next slot

</details>
<details>
<summary>function keeps the rights of its script</summary>

**Expected:** a function of this script can call Instance:GetDebugId() when firesignal runs it, as it can in a normal thread

**How to fix:** Copy the identity and the capabilities of the thread that connected the function to each new thread. lua\_newthread alone does not do this

</details>
<details>
<summary>the function cannot reach your script</summary>

**Expected:** a connected function has no caller, as with a real event

**How to fix:** Resume each function on its own thread, as the engine does. If you call it from the thread of your script, getfenv(3) gives a script of the game your global table with all executor functions

</details>
<details>
<summary>a signal without connections is fine</summary>

**Expected:** firesignal on a signal that nobody listens to raises no error

**How to fix:** The list of slots is empty then, and its first pointer is null. Test it before you walk the list

</details>
<details>
<summary>changes nothing else</summary>

**Expected:** the property keeps its value, and the same event of a second instance does not fire

**How to fix:** Call the functions of this slot list only. Do not set the property, and do not fire the event descriptor, which all instances of the class share

</details>
<details>
<summary>does not trust the type name of a value</summary>

**Expected:** an Instance that claims to be an RBXScriptSignal raises an error

**How to fix:** Compare the userdata tag, or the pointer of the metatable. typeof reads the field \_\_type, and a script can change it with setreadonly

</details>
<details>
<summary>rejects a value that is not a signal</summary>

**Expected:** a string and an Instance raise an error

**How to fix:** Check that the first argument is an RBXScriptSignal userdata before you read its pointer. Without this check, a wrong value can crash the client

</details>
<details>
<summary>runs 200 functions</summary>

**Expected:** a signal with 200 connected functions runs each of them one time

**How to fix:** Walk the whole list. An array with a fixed size, or a stack that you never clean up between the calls, stops or crashes after some functions

</details>
<!-- checks:end -->

## See also

- [defersignal](defersignal.md): the same, but later
- [replicatesignal](replicatesignal.md): sends an event to the server
- [getconnections](getconnections.md): fires only one connection
