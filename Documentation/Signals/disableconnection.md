# disableconnection

Stops the events for one connection and keeps it connected. Only Wave documents it. `Disable()` of the [Connection object](Connection.md) does the same in all executors.

**Optional** | [Signals](../README.md#signals)

## Syntax

```luau
disableconnection(Connection: Connection): ()
```

## Example

```luau
local Value = Instance.new("NumberValue")
local Connection = Value.Changed:Connect(function(New)
    print("Changed to", New)
end)

disableconnection(Connection)
Value.Value = 1
task.wait()
print(Connection.Connected) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |

## Behavior

- The function of this connection does not run for events. The other connections still do.
- A second call changes nothing.
- `RBXScriptConnection.Connected` stays true, and [enableconnection](enableconnection.md) undoes the call.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## How to build it

1. Accept the native `RBXScriptConnection`. It has a pointer to the slot.
2. Save the call function of the slot, and replace it with one that does nothing.

Common mistakes:

- The slot is disconnected, so `enableconnection` has nothing to restore.
- A second call turns the connection on again.

## What finalUNC checks

The proof is a real event: the disabled function must not run, and the native connection must still be connected.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"disableconnection"}}
```

**Core checks (1)**

<details>
<summary>stops events for this connection</summary>

**Expected:** a real event does not run the disabled function, and still runs a second function. RBXScriptConnection.Connected stays true

**How to fix:** Mark this one slot so that the signal skips its call. Do not change the other slots, and do not disconnect the slot, because enableconnection must be able to undo the change

</details>

**Edge cases (1)**

<details>
<summary>a second call changes nothing</summary>

**Expected:** after two calls, the connection is still disabled

**How to fix:** Set the state, do not toggle it

</details>
<!-- checks:end -->

## See also

- [enableconnection](enableconnection.md): starts the events again
- [setconnectionenabled](setconnectionenabled.md): both directions in one function
