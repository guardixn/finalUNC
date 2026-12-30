# getconnection

Returns one [Connection](Connection.md) object of a signal by its position. Potassium, Saiko and Athena have it.

**Optional** | [Signals](../README.md#signals) | Also named `get_connection`

## Syntax

```luau
getconnection(Signal: RBXScriptSignal, Index: number): Connection?
```

## Example

```luau
local Value = Instance.new("NumberValue")

local function OnChanged()
end

Value.Changed:Connect(OnChanged)

print(getconnection(Value.Changed, 1).Function == OnChanged) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to inspect |
| `Index` | `number` | The position, from 1. Athena uses 1 if you leave it out |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection?](Connection.md) | The connection at this position |

## Behavior

- The object is the same kind that [getconnections](getconnections.md) returns.
- The order of the connections is not defined.
- For a position after the last one, Athena and Saiko return nil. finalUNC also accepts an error.

## Errors

| When | What happens |
| --- | --- |
| `Index` is after the last connection | nil or an error |

## How to build it

1. Walk the slots in the same way as `getconnections`.
2. Stop at the position and push the full object for this slot.
3. Push nil if the list ends first.

Common mistakes:

- The first position is 0.
- The index is ignored, or the last connection comes back for each index that is too large.
- The result is a table with copied fields. Its methods do nothing.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getconnection"}}
```

**Core checks (2)**

<details>
<summary>gives the only connection at index 1</summary>

**Expected:** for a signal with one connection, index 1 gives an object with the connected function

**How to fix:** Return the same object that getconnections(Signal)\[Index\] gives. The first index is 1, not 0

</details>
<details>
<summary>uses the index</summary>

**Expected:** for a signal with two connections, index 1 and index 2 give both functions, in any order

**How to fix:** Walk the slot list to the given position. Do not ignore the index

</details>

**Edge cases (2)**

<details>
<summary>gives nothing for an index after the last one</summary>

**Expected:** nil or an error for index 2 of a signal with one connection

**How to fix:** Stop at the end of the slot list and push nil. Do not read a slot after the last one

</details>
<details>
<summary>the object controls the connection</summary>

**Expected:** Disable on the object stops real events for the function

**How to fix:** Return a full Connection object with a pointer to the slot, not a table with copied fields

</details>
<!-- checks:end -->

## See also

- [getconnections](getconnections.md): all connections
