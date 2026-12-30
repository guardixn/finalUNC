# setconnectionenabled

Turns a connection off or on. `Disable()` and `Enable()` of the [Connection object](Connection.md) do the same.

**Optional** | [Signals](../README.md#signals) | Also named `set_connection_enabled`

## Syntax

```luau
setconnectionenabled(Connection: Connection, Enable: boolean): ()
```

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(function(New)
    print("Changed to", New)
end)

local Entry = getconnections(Value.Changed)[1]

setconnectionenabled(Entry, false)
Value.Value = 1
task.wait()
setconnectionenabled(Entry, true)
Value.Value = 2
task.wait() --> Changed to 2
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |
| `Enable` | `boolean` | `false` stops the events, `true` starts them again |

## Behavior

- The other connections of the signal still run.
- It sets a state. After two calls with `false`, one call with `true` is enough.
- The connection stays connected and stays in the list of `getconnections`.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## How to build it

1. Read argument 2 as a boolean.
2. For `false`, save the call function of the slot if it is not saved yet, and put one there that does nothing.
3. For `true`, write the saved function back.

Common mistakes:

- Argument 2 is ignored, or each call changes the state to the opposite.
- The second `false` saves the replacement as the original. `true` can then never bring the function back.
- The slot is disconnected in place of disabled.

## What finalUNC checks

The proof is a real event: the disabled function must not run, and the native connection must still be connected.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setconnectionenabled"}}
```

**Core checks (2)**

<details>
<summary>false stops events</summary>

**Expected:** a real event does not run the function of this connection, and still runs a second function. RBXScriptConnection.Connected stays true

**How to fix:** Mark this one slot so that the signal skips its call. Do not change the other slots, and do not disconnect the slot. A disabled connection is still a connection

</details>
<details>
<summary>true starts events again</summary>

**Expected:** after false and then true, one real event runs the function one time with the event value

**How to fix:** Read the second argument. true must write the original call back to the slot, and must not connect the function again

</details>

**Edge cases (1)**

<details>
<summary>one true undoes two false calls</summary>

**Expected:** after false, false and true, a real event runs the function

**How to fix:** The state is a flag, not a counter and not a toggle. The second false must not save the replaced call as the original

</details>
<!-- checks:end -->

## See also

- [isconnectionenabled](isconnectionenabled.md): reads the state
