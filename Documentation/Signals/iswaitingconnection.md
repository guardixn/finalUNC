# iswaitingconnection

Tells if a connection belongs to a thread that waits in `Signal:Wait()`. Such a connection has no function that you could read or hook.

**Extended** | Signals | Alias: `is_waiting_connection`

## Syntax

```luau
iswaitingconnection(Connection: Connection): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The object from [getconnections](getconnections.md). `Signal:Wait()` returns no native connection |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsWaiting` | `boolean` | `true` for a waiting thread |

## Behavior

- Connections from `Connect` and `Once` give false.
- The thread keeps waiting.
- In Volt, the field `LuaWaitConnection` of the object has the same answer.

## Errors

No document describes the errors.

## Example

```luau
local Value = Instance.new("NumberValue")

task.spawn(function()
    print("Got", Value.Changed:Wait())
end)

print(iswaitingconnection(getconnections(Value.Changed)[1])) --> true
Value.Value = 3
task.wait() --> Got 3
```

## Notes for executor developers

1. Get the slot of the connection.
2. Compare its C++ type with the type that `Signal:Wait()` makes. That slot holds a thread and no function.

Common mistakes:

- `Function == nil` is the test. Connections of another Luau state have no function either.
- The flag for one event is the test. `Once` has it too.

## What finalUNC checks

To find a connection of each kind, such as a waiting thread, finalUNC needs a [getconnections](getconnections.md) that works. Without it, the main checks are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is true for a waiting thread | Core | the entry of a thread in Signal:Wait() gives exactly true, and the thread still wakes up | Signal:Wait() makes its own slot type. Compare the type of the slot with that type |
| is true for a waiting game script | Strict | in the lobby, the entry of the script Signals, which waits in Signal:Wait(), gives exactly true | Look only at the type of the slot. The answer is the same for each thread of the Luau state, not only for your own threads |
| is false for Connect | Core | a connection from Signal:Connect() gives exactly false | Return a boolean for each connection. Do not return true for each Luau slot |
| is false for Once | Strict | a connection from Signal:Once() gives exactly false | Once and Wait both end after one event, so do not use the flag for one event. Look at the slot type |
<!-- checks:end -->

## See also

- [isluaconnection](isluaconnection.md): tells who made the connection
- [firesignal](firesignal.md): wakes the waiting thread
