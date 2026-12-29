# getconnections

Returns one [Connection](Connection.md) object for each connection of a signal. With it you can see which functions an event calls, and call, disable or disconnect them.

**Standard** | Signals | Aliases: `get_signal_cons`, `get_connections`, `getsignals`

## Syntax

```luau
getconnections(Signal: RBXScriptSignal): {Connection}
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
| `Signal` is not a signal | An error in most executors |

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

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| lists each connection once | Core | a signal with two connections gives a table with two entries | Walk the slot list of the signal and add one Connection object for each slot that is connected |
| lists only the given signal | Core | connections of a second instance and of a second event are not in the list | Find the slot list from the instance pointer and the event descriptor in the signal userdata, not from the event name or the class |
| reads the connections of a game script | Core | in the lobby, one entry whose Function belongs to the script Vault. It writes a secret into a table, and the server knows the secret. Three has 3 entries, Disconnected and None have none | Push the function of each slot that belongs to the Luau state of the caller. Do not list only the connections that your own scripts made |
| stops one connection of a game script | Core | in the lobby, the signal Pair has two private functions of the script Vault. Disable on one entry stops only that function, and Enable starts it again. The server compares both counts | Change the slot itself, whoever made the connection. A flag in your own object does not stop the function of another script |
| gives an empty table for a signal without connections | Strict | a table with no entries, not nil | Create the result table before you read the slot list. A signal that nobody used has no slot list at all, so handle that null pointer |
| Function is the connected function | Core | each entry has the same function object that the script gave to Connect | Push the closure from the registry reference in the slot with lua_getref. A clone or a new C closure is not equal to the original |
| Thread is a thread | Core | the Thread field of a connection that this script made is a thread | The Luau slot stores a reference to the thread that called Connect. Push it with lua_getref, and do not return the lua_State pointer as a number or userdata |
| Thread is not the thread that asks | Strict | a connection that another thread made does not have the thread that calls getconnections in its Thread field | sUNC and UNC define Thread as the thread that made the connection. Push the reference of the slot, and do not push the lua_State of the caller |
| LuaConnection is true for a script connection | Core | LuaConnection is exactly true when a script called Connect | Set the field from the C++ type of the slot: true for the slot type that calls Luau functions, false for engine slots |
| ForeignState is false for your own connection | Core | ForeignState is exactly false for a connection that this script made | Compare the global_State (L->global) of the slot with the global_State of the caller. Return true only if they differ or if there is no Luau state |
| handles a connected C function | Strict | Connect(print) gives Function == print, LuaConnection == true and ForeignState == false | LuaConnection tells who called Connect, not which kind of closure was connected. Do not fill it with isLfunction or iscclosure |
| Enabled follows Disable and Enable | Core | Enabled is true for a new connection, false after Disable and true again after Enable | Read the current state of the slot when a script indexes Enabled. A value that you copy into a table one time becomes wrong |
| Fire calls only this connection | Core | Fire with a random number runs the function of the entry one time with this number, and no other function of the signal | Call the function of this one slot. Do not fire the signal, because that also runs all other connections |
| Fire runs the function before it returns | Strict | the function already ran on the line after Fire, also in a game with deferred signals | Resume the function at once, as task.spawn does. Do not send the call through the deferred event queue. Defer is the method that waits |
| Fire keeps the number of values | Strict | Fire(7, nil, "x", nil) gives the function exactly 4 values | Take the count from lua_gettop, or use table.pack with its n field. The # operator on a table with nil values gives a wrong count |
| Fire supports a function that yields | Strict | a function that calls task.wait() continues after the wait and finishes | Make a new thread with lua_newthread, move the function and the values to it with lua_xmove, then resume it. With lua_call the function cannot yield across the C call |
| Fire keeps the rights of the function | Strict | a function of this script can call Instance:GetDebugId() when Fire runs it, as it can in a normal thread | Copy the identity and the capabilities of the thread that connected the function to the new thread |
| Fire does not change the instance | Strict | Fire(7) on NumberValue.Changed leaves Value at 0 | Call the connected function directly. Do not set the property to cause the event |
| Defer calls the function with its values | Core | Defer with a random number and a random text runs the function of the entry one time with both values | Give the function and all values to task.defer. Keep a reference to them until the call, so that the garbage collector does not free them |
| Defer waits for the current thread | Strict | the function did not run yet on the line after Defer, and runs later | Use the queue of task.defer. Defer must not be a second name for Fire |
| Disable stops events for this connection | Core | a real event does not run the disabled function, and still runs the other one | Mark this one slot so that the signal skips its call, for example with a function pointer that does nothing. Do not change other slots |
| Enable starts events again | Core | after Disable and Enable, one real event runs the function one time with the event value | Save the original call pointer of the slot in Disable and write it back in Enable. Do not connect the function a second time |
| one Enable undoes two Disable calls | Strict | after Disable, Disable and Enable, a real event runs the function | The state is a flag, not a counter. If Disable saves the original call pointer, it must not save the replacement on the second call |
| a new list shows and controls the same state | Strict | after Disable, a new getconnections call gives Enabled == false, and Enable on that new entry works | Keep the state in the slot, or in one record for each slot pointer. Do not keep it in the Connection object, because each call can make a new object |
| Disable does not disconnect | Strict | RBXScriptConnection.Connected stays true and the connection stays in the list | Do not clear the connected flag of the slot and do not unlink the slot. Skip only its call |
| Disconnect removes the connection | Core | the native connection is closed, the entry leaves the list and only the other function gets events | Call the native disconnect of the slot, the same function that RBXScriptConnection:Disconnect() uses. It is not enough to forget the Connection object |
| forgets a natively disconnected connection | Core | after RBXScriptConnection:Disconnect(), only the other connection is in the list | Do not cache the list for a signal. Read the slots at each call, and skip each slot whose connected flag is clear |
| lists a Once connection until it fires | Strict | one entry before the event and no entry after it | Treat a Once slot as a normal slot. Roblox clears its connected flag when the event fires, so check the flag at each call |
| lists a thread that waits | Strict | a thread in Signal:Wait() is one entry, and it still wakes up with the event value | Signal:Wait() uses its own slot type. Include that type in the walk, and do not change its thread |
| is empty after Destroy | Strict | the saved signal of a destroyed instance has no entries | Destroy clears the connected flag of each slot. Check that flag, and do not return slots from a cache |
| supports GetPropertyChangedSignal | Strict | a second GetPropertyChangedSignal call for the same property gives the same connection | Property signals live in a separate table of the instance and have no event descriptor. Read the slot list from the signal object itself |
| has no small limit | Strict | 2500 connections give 2500 entries with 2500 different functions | Do not collect the slots in a buffer with a fixed size, and do not stop the walk at a count. Stop at the end of the list |
| the optional field Connected is correct | Strict | if the object has Connected, it is true for a live or disabled connection and false after Disconnect | Read the connected flag of the slot. Enabled and Connected are different states. You can also remove the field, because no standard has it |
| reads engine connections | Strict | each entry of an engine signal has a boolean in Enabled, ForeignState and LuaConnection | Check the type of each slot before you read its Luau fields. An engine slot has no Luau reference, so that read uses random memory and can crash |
| lists the connections of Roblox itself | Strict | InputBegan, WindowFocused, Idled and DescendantAdded have at least one entry that no script of the game made | Do not leave out a slot because its Luau state is another one or because it has no function. Add an object with ForeignState = true for it, because scripts disable such connections of Idled |
| hides the values of foreign connections | Strict | a CoreScript or C++ connection has ForeignState == true, and its Function and Thread are nil | Compare the global_State of the slot with your own before you push a value. A closure of another Luau VM on your stack corrupts the garbage collector |
<!-- checks:end -->

## See also

- [Connection](Connection.md): all fields and methods
- [firesignal](firesignal.md): runs all functions at once
- [hooksignal](hooksignal.md): decides for each call
