# The Connection object

[getconnections](getconnections.md) returns one `Connection` object for each connection of a signal. The object shows the state of that connection and can call it, disable it or close it.

It is not an `RBXScriptConnection`, which is the value that `Signal:Connect()` returns. This page calls that one the native connection.

**Standard** | [Signals](../README.md#signals)

## Fields

| Name | Type | Description |
| --- | --- | --- |
| `Enabled` | `boolean` | True while the connection gets events. False after `Disable()` |
| `ForeignState` | `boolean` | True if the connection belongs to another Luau state or to C++ code. CoreScripts have their own state |
| `LuaConnection` | `boolean` | True if Luau code called `Connect`. False if the engine made the connection |
| `Function` | `((...any) -> ...any)?` | The function that the script gave to `Connect`. Nil when `ForeignState` is true |
| `Thread` | `thread?` | The thread that made the connection. Nil when `ForeignState` is true |

`LuaConnection` tells who made the connection, not what is connected. `Signal:Connect(print)` connects a C function, but a script made the connection, so the field is true.

## Methods

Call them with a colon. They return nothing.

| Name | Description |
| --- | --- |
| `Fire(...: any)` | Calls the function of this connection with the values. The other connections stay silent |
| `Defer(...: any)` | Does the same with `task.defer`, so the function runs after the current thread yields or ends |
| `Disable()` | Stops events for this connection and keeps it connected |
| `Enable()` | Starts the events again |
| `Disconnect()` | Closes the connection, as `RBXScriptConnection:Disconnect()` does. You cannot undo it |

## Behavior

- `Fire` runs the function before it returns. `Workspace.SignalBehavior` has no effect.
- `Fire` does not change the instance and does not fire the real event.
- `Fire` and `Defer` keep the number of values. A nil value counts.
- `Disable` and `Enable` set a state. Two `Disable` calls need only one `Enable` call.
- The state belongs to the connection, not to the object. A new `getconnections` call shows the same `Enabled` value.
- After `Disable`, the native connection still has `Connected == true`, and the entry is still in the list. After `Disconnect`, neither is the case.
- A thread in `Signal:Wait()` is also a connection.

> [!WARNING]
> Do not use an object after `Disconnect` or after its instance is destroyed. Its memory can be free by then.

## Where executors differ

| Point | Difference |
| --- | --- |
| `Connected` | An extra boolean in Athena and others. True for a disabled connection, false after `Disconnect` |
| `LuaWaitConnection` | An extra boolean in Volt. True for a thread in `Signal:Wait()` |
| `Script` | An extra field in Potassium with the script that made the connection |
| `SetFunction(Function)` | An extra method in Lynx that replaces the function |
| `Thread` of another state | Nil in sUNC, and finalUNC tests that. Lynx gives a handle of its own |
| Missing members | The old Synapse X has only `Function`, `State`, `Enable`, `Disable` and `Fire`. sUNC needs all members of this page, so finalUNC reports the others |
| `Fire` on a disabled connection | Some executors run the function, others do nothing |
| `typeof(Entry)` | `table`, `userdata` or a name that the executor selects |

## Which object the functions take

These functions work on one connection: [isconnectionenabled](isconnectionenabled.md), [setconnectionenabled](setconnectionenabled.md), [enableconnection](enableconnection.md), [disableconnection](disableconnection.md), [isluaconnection](isluaconnection.md), [iswaitingconnection](iswaitingconnection.md), [isgamescriptconnection](isgamescriptconnection.md), [getconnectionfunction](getconnectionfunction.md) and [getconnectionthread](getconnectionthread.md).

Synapse X V3, Lynx, Madium and Kawaii take the object from `getconnections`. Wave takes the native connection. finalUNC tries the first form, then the second, and a function passes if one of them works.

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(function(New)
    print("Changed", New)
end)

local Entry = getconnections(Value.Changed)[1]

print(Entry.Enabled, Entry.LuaConnection, Entry.ForeignState) --> true true false

Entry:Fire(10) --> Changed 10
print(Value.Value) --> 0

Entry:Disable()
Value.Value = 1
task.wait()
print(Entry.Enabled) --> false

Entry:Enable()
Value.Value = 2
task.wait() --> Changed 2
```

## How to build it

A signal has a linked list of slots. A slot has a pointer to the next slot, a connected flag and a virtual call function. The slot type for Luau functions also holds references to the function and to the thread in the registry.

1. Give the object a strong reference to its slot, and read the fields in `__index`. Copied fields are wrong after the first change.
2. For `Disable`, keep the slot in the list and keep its flag. Replace only its call function, and save the original one time. If a second `Disable` saves the replacement, `Enable` cannot restore the original.
3. For `Fire`, make a thread with `lua_newthread`, copy the identity to it, move the function and the values with `lua_xmove`, and resume it. `lua_call` raises the C call count, so a function that yields fails with "attempt to yield across metamethod/C-call boundary".
4. For `Disconnect`, call the native disconnect of the slot.

> [!WARNING]
> Check the slot type first, because a C++ slot has no Luau references. Then compare `L->global` of the slot with your own. A closure of another state on your stack breaks the garbage collector, and the client crashes later.

## See also

- [getconnections](getconnections.md): returns these objects
- [Signal.new](Signal.new.md): a signal of your own, with simpler connections
