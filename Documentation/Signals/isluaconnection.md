# isluaconnection

Tells if Luau code made a connection. The field `LuaConnection` of the [Connection object](Connection.md) has the same answer.

**Extended** | Signals | Alias: `is_lua_connection`

## Syntax

```luau
isluaconnection(Connection: Connection): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsLua` | `boolean` | `true` if a script called `Connect`, `false` if C++ code of the engine made the connection |

## Behavior

- The question is who called `Connect`. `Signal:Connect(print)` gives true, although `print` is a C function.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## Errors

No document describes the errors.

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(print)

print(isluaconnection(getconnections(Value.Changed)[1])) --> true
```

## Notes for executor developers

1. Get the slot of the connection.
2. Compare its C++ type with the type that calls Luau functions. The engine uses other types for its own code.
3. Push a boolean.

Common mistakes:

- The closure is tested with `isLfunction`. That answers another question.
- Each valid object gives `true`.

## What finalUNC checks

To find a connection of each kind, such as an engine connection, finalUNC needs a [getconnections](getconnections.md) that works. Without it, the main checks are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is true for a script connection | Core | a connection that this script made gives exactly true | Compare the C++ type of the slot with the type that calls Luau functions, and push a boolean |
| is true for a connected C function | Strict | Connect(print) gives exactly true, because a script called Connect | Look at the slot, not at the closure. print is a C function, but its slot is a Luau slot |
| is false for an engine connection | Core | a connection that C++ code made gives exactly false | Return false for all other slot types. Do not return true for each valid Connection object |
<!-- checks:end -->

## See also

- [isgamescriptconnection](isgamescriptconnection.md): tells game scripts and CoreScripts apart
