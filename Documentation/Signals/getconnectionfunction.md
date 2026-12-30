# getconnectionfunction

Returns the function that a script gave to `Connect`. The field `Function` of the [Connection object](Connection.md) has the same value.

**Optional** | [Signals](../README.md#signals) | Also named `get_connection_function`

## Syntax

```luau
getconnectionfunction(Connection: Connection, ReturnRaw: boolean?): any
```

## Example

```luau
local Value = Instance.new("NumberValue")

local function OnChanged()
end

Value.Changed:Connect(OnChanged)

local Entry = getconnections(Value.Changed)[1]

print(getconnectionfunction(Entry) == OnChanged) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |
| `ReturnRaw` | `boolean?` | Synapse X V3 and Lynx: `true` returns a connected table with `__call` as it is |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Function` | `any` | The same function object that the script connected |

## Behavior

- C functions are correct results too.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## Errors

| When | What happens |
| --- | --- |
| The connection belongs to the engine or waits in `Signal:Wait()` | Lynx raises an error |
| The function belongs to another Luau state | Lynx returns nil |

## How to build it

1. Check that the slot is a Luau slot with a function.
2. Compare its `global_State` with yours, and return nil if it is another one.
3. Push the closure with `lua_getref`.

Common mistakes:

- A clone or a wrapper comes back. Scripts compare the result with `==`.
- C functions are refused with `isLfunction`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getconnectionfunction"}}
```

**Core checks (1)**

<details>
<summary>returns the connected function</summary>

**Expected:** the result is the same function object that the script gave to Connect

**How to fix:** Push the closure from the registry reference in the slot with lua\_getref. Do not return a clone or a wrapper

</details>

**Edge cases (2)**

<details>
<summary>separates two connections</summary>

**Expected:** the connections of two instances give their own functions

**How to fix:** Read the reference of the given slot. Do not return the first or the last function of the event

</details>
<details>
<summary>returns a connected C function</summary>

**Expected:** a connection from Connect(print) gives print

**How to fix:** Accept each function type. Do not test the closure with isLfunction before you push it

</details>
<!-- checks:end -->

## See also

- [getconnectionthread](getconnectionthread.md): the thread of the connection
- [isluaconnection](isluaconnection.md) and [iswaitingconnection](iswaitingconnection.md): tell if there is a function
