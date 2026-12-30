# getconnections

Returns one [Connection](Connection.md) object for each connection of a signal. With it you can see which functions an event calls, and call, disable or disconnect them.

**Standard** | [Signals](../README.md#signals) | Also named `get_signal_cons`, `get_connections`, `getsignals`

## Syntax

```luau
getconnections(Signal: RBXScriptSignal): {Connection}
```

## Example

```luau
local Folder = Instance.new("Folder")

local function OnChild(Child)
    print("Added", Child)
end

Folder.ChildAdded:Connect(OnChild)

for _, Entry in getconnections(Folder.ChildAdded) do
    print(Entry.Function == OnChild) --> true
    Entry:Fire("a test value") --> Added a test value
    Entry:Disconnect()
end

print(#getconnections(Folder.ChildAdded)) --> 0
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to inspect, such as `Part.Touched` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Connections` | [{Connection}](Connection.md) | An array, which is empty for a signal without connections |

## Behavior

- The list has only the connections of this event on this instance.
- Connections from `Connect` and `Once` are in it, and so are threads in `Wait`.
- A disabled connection is in the list. A disconnected one is not, and neither is a `Once` connection after its event.
- `Instance:Destroy()` closes all connections, so the list of a saved signal becomes empty.
- Signals from `GetPropertyChangedSignal` work too.
- Engine and CoreScript connections are in the list, but `Function` and `Thread` are nil. In Lynx, `Thread` can be a handle. Do not call their methods.

> [!TIP]
> Search for a connection by its `Function`. The order is not defined, and two calls can return different objects for one connection.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is not a signal, such as an Instance | An error in most executors. Others give an empty table |

## How to build it

1. Identify the signal by its instance pointer and its event descriptor. Two reads of `Part.Touched` can give two userdata objects.
2. Make the result table. A signal that nobody used has a null slot list, so return the empty table then.
3. Walk the slot list and skip slots whose connected flag is clear.
4. Make an object for each slot. The notes on the [Connection page](Connection.md) say how.

Common mistakes:

- A cached list is returned. It keeps closed connections.
- A buffer with a fixed size loses connections on busy signals.
- An engine slot is read as a Luau slot. This is the usual crash, so check the C++ type of each slot first.

## What finalUNC checks

In the finalUNC lobby, the function of one connection writes a secret into a table, and only the server knows if the secret is right. Another signal has two private functions. finalUNC stops one of them for some events, and the server compares how often each one ran.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getconnections"}}
```

**Core checks (15)**

<details>
<summary>lists each connection once</summary>

**Expected:** a signal with two connections gives a table with two entries

**How to fix:** Walk the slot list of the signal and add one Connection object for each slot that is connected

</details>
<details>
<summary>lists only the given signal</summary>

**Expected:** connections of a second instance and of a second event are not in the list

**How to fix:** Find the slot list from the instance pointer and the event descriptor in the signal userdata, not from the event name or the class

</details>
<details>
<summary>reads the connections of a game script</summary>

**Expected:** in the lobby, one entry whose Function belongs to the script Vault. It writes a secret into a table, and the server knows the secret. Three has 3 entries, Disconnected and None have none

**How to fix:** Push the function of each slot that belongs to the Luau state of the caller. Do not list only the connections that your own scripts made

</details>
<details>
<summary>stops one connection of a game script</summary>

**Expected:** in the lobby, the signal Pair has two private functions of the script Vault. Disable on one entry stops only that function, and Enable starts it again. The server compares both counts

**How to fix:** Change the slot itself, whoever made the connection. A flag in your own object does not stop the function of another script

</details>
<details>
<summary>Function is the connected function</summary>

**Expected:** each entry has the same function object that the script gave to Connect

**How to fix:** Push the closure from the registry reference in the slot with lua\_getref. A clone or a new C closure is not equal to the original

</details>
<details>
<summary>Thread is a thread</summary>

**Expected:** the Thread field of a connection that this script made is a thread

**How to fix:** The Luau slot stores a reference to the thread that called Connect. Push it with lua\_getref, and do not return the lua\_State pointer as a number or userdata

</details>
<details>
<summary>LuaConnection is true for a script connection</summary>

**Expected:** LuaConnection is exactly true when a script called Connect

**How to fix:** Set the field from the C++ type of the slot: true for the slot type that calls Luau functions, false for engine slots

</details>
<details>
<summary>ForeignState is false for your own connection</summary>

**Expected:** ForeignState is exactly false for a connection that this script made

**How to fix:** Compare the global\_State (L-\>global) of the slot with the global\_State of the caller. Return true only if they differ or if there is no Luau state

</details>
<details>
<summary>Enabled follows Disable and Enable</summary>

**Expected:** Enabled is true for a new connection, false after Disable and true again after Enable

**How to fix:** Read the current state of the slot when a script indexes Enabled. A value that you copy into a table one time becomes wrong

</details>
<details>
<summary>Fire calls only this connection</summary>

**Expected:** Fire with a random number runs the function of the entry one time with this number, and no other function of the signal

**How to fix:** Call the function of this one slot. Do not fire the signal, because that also runs all other connections

</details>
<details>
<summary>Defer calls the function with its values</summary>

**Expected:** Defer with a random number and a random text runs the function of the entry one time with both values

**How to fix:** Give the function and all values to task.defer. Keep a reference to them until the call, so that the garbage collector does not free them

</details>
<details>
<summary>Disable stops events for this connection</summary>

**Expected:** a real event does not run the disabled function, and still runs the other one

**How to fix:** Mark this one slot so that the signal skips its call, for example with a function pointer that does nothing. Do not change other slots

</details>
<details>
<summary>Enable starts events again</summary>

**Expected:** after Disable and Enable, one real event runs the function one time with the event value

**How to fix:** Save the original call pointer of the slot in Disable and write it back in Enable. Do not connect the function a second time

</details>
<details>
<summary>Disconnect removes the connection</summary>

**Expected:** the native connection is closed, the entry leaves the list and only the other function gets events

**How to fix:** Call the native disconnect of the slot, the same function that RBXScriptConnection:Disconnect() uses. It is not enough to forget the Connection object

</details>
<details>
<summary>forgets a natively disconnected connection</summary>

**Expected:** after RBXScriptConnection:Disconnect(), only the other connection is in the list

**How to fix:** Do not cache the list for a signal. Read the slots at each call, and skip each slot whose connected flag is clear

</details>

**Edge cases (26)**

<details>
<summary>gives an empty table for a signal without connections</summary>

**Expected:** a table with no entries, not nil

**How to fix:** Create the result table before you read the slot list. A signal that nobody used has no slot list at all, so handle that null pointer

</details>
<details>
<summary>Thread is the thread that made the connection</summary>

**Expected:** for each connection, Thread is the coroutine that called Connect, and not the thread that calls getconnections

**How to fix:** sUNC and UNC define Thread like this. Push the thread reference that the slot stores, and do not push the lua\_State of the caller or the main thread

</details>
<details>
<summary>handles a connected C function</summary>

**Expected:** Connect(print) gives Function == print, LuaConnection == true and ForeignState == false

**How to fix:** LuaConnection tells who called Connect, not which kind of closure was connected. Do not fill it with isLfunction or iscclosure

</details>
<details>
<summary>Fire runs the function before it returns</summary>

**Expected:** the function already ran on the line after Fire, also in a game with deferred signals

**How to fix:** Resume the function at once, as task.spawn does. Do not send the call through the deferred event queue. Defer is the method that waits

</details>
<details>
<summary>Fire keeps the number of values</summary>

**Expected:** Fire(7, nil, "x", nil) gives the function exactly 4 values

**How to fix:** Take the count from lua\_gettop, or use table.pack with its n field. The # operator on a table with nil values gives a wrong count

</details>
<details>
<summary>Fire supports a function that yields</summary>

**Expected:** a function that calls task.wait() continues after the wait and finishes

**How to fix:** Make a new thread with lua\_newthread, move the function and the values to it with lua\_xmove, then resume it. With lua\_call the function cannot yield across the C call

</details>
<details>
<summary>Fire keeps the rights of the function</summary>

**Expected:** a function of this script can call Instance:GetDebugId() when Fire runs it, as it can in a normal thread

**How to fix:** Copy the identity and the capabilities of the thread that connected the function to the new thread

</details>
<details>
<summary>Fire does not change the instance</summary>

**Expected:** Fire(7) on NumberValue.Changed leaves Value at 0

**How to fix:** Call the connected function directly. Do not set the property to cause the event

</details>
<details>
<summary>Defer waits for the current thread</summary>

**Expected:** the function did not run yet on the line after Defer, and runs later

**How to fix:** Use the queue of task.defer. Defer must not be a second name for Fire

</details>
<details>
<summary>one Enable undoes two Disable calls</summary>

**Expected:** after Disable, Disable and Enable, a real event runs the function

**How to fix:** The state is a flag, not a counter. If Disable saves the original call pointer, it must not save the replacement on the second call

</details>
<details>
<summary>a new list shows and controls the same state</summary>

**Expected:** after Disable, a new getconnections call gives Enabled == false, and Enable on that new entry works

**How to fix:** Keep the state in the slot, or in one record for each slot pointer. Do not keep it in the Connection object, because each call can make a new object

</details>
<details>
<summary>Disable does not disconnect</summary>

**Expected:** RBXScriptConnection.Connected stays true and the connection stays in the list

**How to fix:** Do not clear the connected flag of the slot and do not unlink the slot. Skip only its call

</details>
<details>
<summary>lists a Once connection until it fires</summary>

**Expected:** one entry before the event and no entry after it

**How to fix:** Treat a Once slot as a normal slot. Roblox clears its connected flag when the event fires, so check the flag at each call

</details>
<details>
<summary>the function cannot reach your script</summary>

**Expected:** a function that Fire runs has no caller, as with a real event

**How to fix:** Resume the function on its own thread, as the engine does. If Fire calls it from the thread of your script, getfenv(3) gives a script of the game your global table with all executor functions

</details>
<details>
<summary>a connection that is gone is not enabled</summary>

**Expected:** Enabled is false after Disconnect, and after the event of a Once connection and of a waiting thread

**How to fix:** Read the state of the slot each time a script asks for Enabled. If you copy the value into a table, it stays true

</details>
<details>
<summary>Disable and Enable work on a thread that waits</summary>

**Expected:** a thread in Signal:Wait() sleeps through an event while its connection is off, and the next event after Enable wakes it up

**How to fix:** Signal:Wait() uses its own slot type. Skip the slot while it is off, but keep its thread, because the slot is the only thing that can resume it

</details>
<details>
<summary>an Instance has no connections</summary>

**Expected:** getconnections with a Folder in place of a signal raises an error or gives an empty table

**How to fix:** Check that argument 1 is an RBXScriptSignal by its userdata tag before you read its slots

</details>
<details>
<summary>lists a thread that waits</summary>

**Expected:** a thread in Signal:Wait() is one entry, and it still wakes up with the event value

**How to fix:** Signal:Wait() uses its own slot type. Include that type in the walk, and do not change its thread

</details>
<details>
<summary>is empty after Destroy</summary>

**Expected:** the saved signal of a destroyed instance has no entries

**How to fix:** Destroy clears the connected flag of each slot. Check that flag, and do not return slots from a cache

</details>
<details>
<summary>supports GetPropertyChangedSignal</summary>

**Expected:** a second GetPropertyChangedSignal call for the same property gives the same connection

**How to fix:** Property signals live in a separate table of the instance and have no event descriptor. Read the slot list from the signal object itself

</details>
<details>
<summary>a hook on Function changes the event</summary>

**Expected:** after hookfunction on the field Function, the next event runs the hook

**How to fix:** Push the closure that the slot holds. A copy or a wrapper is another function, so a hook on it never runs for a real event

</details>
<details>
<summary>has no small limit</summary>

**Expected:** 2500 connections give 2500 entries with 2500 different functions

**How to fix:** Do not collect the slots in a buffer with a fixed size, and do not stop the walk at a count. Stop at the end of the list

</details>
<details>
<summary>the optional field Connected is correct</summary>

**Expected:** if the object has Connected, it is true for a live or disabled connection and false after Disconnect

**How to fix:** Read the connected flag of the slot. Enabled and Connected are different states. You can also remove the field, because no standard has it

</details>
<details>
<summary>reads engine connections</summary>

**Expected:** each entry of an engine signal has a boolean in Enabled, ForeignState and LuaConnection

**How to fix:** Check the type of each slot before you read its Luau fields. An engine slot has no Luau reference, so that read uses random memory and can crash

</details>
<details>
<summary>lists the connections of Roblox itself</summary>

**Expected:** InputBegan, WindowFocused, Idled and DescendantAdded have at least one entry that no script of the game made

**How to fix:** Do not leave out a slot because its Luau state is another one or because it has no function. Add an object with ForeignState = true for it, because scripts disable such connections of Idled

</details>
<details>
<summary>hides the values of foreign connections</summary>

**Expected:** a CoreScript or C++ connection has ForeignState == true, and its Function and Thread are nil

**How to fix:** Compare the global\_State of the slot with your own before you push a value. A closure of another Luau VM on your stack corrupts the garbage collector

</details>
<!-- checks:end -->

## See also

- [Connection](Connection.md): all fields and methods
- [firesignal](firesignal.md): runs all functions at once
- [hooksignal](hooksignal.md): decides for each call
