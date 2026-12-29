# getconnectionthread

Returns the thread of a Luau connection. The field `Thread` of the [Connection object](Connection.md) has the same value.

**Extended** | Signals | Alias: `get_connection_thread`

## Syntax

```luau
getconnectionthread(Connection: Connection): thread
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | `thread` | The thread that called `Connect` |

## Behavior

- sUNC and UNC describe the thread of a connection as the one that called `Connect`. Volt says only that it belongs to the connection. It is never the thread that only asks.
- The thread can be dead, because the script that called `Connect` can be finished.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## Errors

| When | What happens |
| --- | --- |
| The connection belongs to the engine | Lynx raises an error |

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(print)

local Entry = getconnections(Value.Changed)[1]

print(typeof(getconnectionthread(Entry))) --> thread
print(getconnectionthread(Entry) == Entry.Thread) --> true
```

## Notes for executor developers

1. Check that the slot is a Luau slot of your Luau state.
2. Push its thread with `lua_getref`.

Common mistakes:

- A new thread is made for each call.
- The `lua_State` pointer comes back as a number or a light userdata.

## What finalUNC checks

One thread connects the function and another one asks for it, so a function that returns its own thread fails. If the result is a third thread, only the lobby can show that it belongs to the right script.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the thread of the connection | Core | a thread for a connection that another thread made. It is not the thread that asks | Push the thread that the Luau slot refers to with lua_getref. Do not return the lua_State of the caller, a number, a pointer or nil |
| returns the thread of a game script | Core | in the lobby, a thread that runs the script Signals, for a connection of this script | Push the thread of the slot, whoever connected it. A new thread from lua_newthread has no stack, so it tells a script nothing |
| agrees with Connection.Thread | Strict | the result is the same thread as the Thread field from getconnections | Use the same reference in both places. Do not make a new thread for the result |
<!-- checks:end -->

## See also

- [getconnectionfunction](getconnectionfunction.md): the function of the connection
- [getcallbackthread](../Instances/getcallbackthread.md): the same for a callback property
