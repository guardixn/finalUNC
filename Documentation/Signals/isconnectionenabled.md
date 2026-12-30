# isconnectionenabled

Tells if a connection gets events. The field `Enabled` of the [Connection object](Connection.md) has the same answer.

**Optional** | [Signals](../README.md#signals) | Also named `is_connection_enabled`

## Syntax

```luau
isconnectionenabled(Connection: Connection): boolean
```

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(print)

local Entry = getconnections(Value.Changed)[1]

print(isconnectionenabled(Entry)) --> true
setconnectionenabled(Entry, false)
print(isconnectionenabled(Entry)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsEnabled` | `boolean` | `false` after a disable, otherwise `true` |

## Behavior

- A disabled connection is still connected: `RBXScriptConnection.Connected` stays true.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## How to build it

1. Find the record of the slot that `Disable`, `setconnectionenabled` and `disableconnection` change. All of them must use the same one.
2. Push its state as a boolean.

Common mistakes:

- The connected flag of the slot is read. It stays set for a disabled connection.
- One state is kept for the whole event.

## What finalUNC checks

finalUNC first disables a connection and proves with a real event that its function does not run. If no function of your executor can do that, the main check is skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isconnectionenabled"}}
```

**Core checks (1)**

<details>
<summary>follows the state of the connection</summary>

**Expected:** exactly true for a new connection, and exactly false after a function of the executor disabled it, although it is still connected

**How to fix:** Read the state that Disable changes and push a boolean. The connected flag of the slot stays set, so it is the wrong flag

</details>

**Edge cases (1)**

<details>
<summary>looks at one connection only</summary>

**Expected:** when one connection is disabled, the connection of a second instance still gives true

**How to fix:** Keep the state for each slot pointer. Do not keep one state for the event or for the class

</details>
<!-- checks:end -->

## See also

- [setconnectionenabled](setconnectionenabled.md): changes the state
