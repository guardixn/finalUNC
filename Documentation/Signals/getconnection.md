# getconnection

Returns one [Connection](Connection.md) object of a signal by its position. Potassium, Saiko and Athena have it.

**Extended** | Signals | Alias: `get_connection`

## Syntax

```luau
getconnection(Signal: RBXScriptSignal, Index: number): Connection?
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

## Example

```luau
local Value = Instance.new("NumberValue")

local function OnChanged()
end

Value.Changed:Connect(OnChanged)

print(getconnection(Value.Changed, 1).Function == OnChanged) --> true
```

## Notes for executor developers

1. Walk the slots in the same way as `getconnections`.
2. Stop at the position and push the full object for this slot.
3. Push nil if the list ends first.

Common mistakes:

- The first position is 0.
- The index is ignored, or the last connection comes back for each index that is too large.
- The result is a table with copied fields. Its methods do nothing.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the only connection at index 1 | Core | for a signal with one connection, index 1 gives an object with the connected function | Return the same object that getconnections(Signal)[Index] gives. The first index is 1, not 0 |
| uses the index | Core | for a signal with two connections, index 1 and index 2 give both functions, in any order | Walk the slot list to the given position. Do not ignore the index |
| gives nothing for an index after the last one | Strict | nil or an error for index 2 of a signal with one connection | Stop at the end of the slot list and push nil. Do not read a slot after the last one |
| the object controls the connection | Strict | Disable on the object stops real events for the function | Return a full Connection object with a pointer to the slot, not a table with copied fields |
<!-- checks:end -->

## See also

- [getconnections](getconnections.md): all connections
