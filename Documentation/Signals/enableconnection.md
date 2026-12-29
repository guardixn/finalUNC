# enableconnection

Starts the events again for a connection that was disabled. Only Wave documents it. `Enable()` of the [Connection object](Connection.md) does the same in all executors.

**Extended** | Signals

## Syntax

```luau
enableconnection(Connection: Connection): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection |

## Returns

Nothing.

## Behavior

- The function runs one time for each new event. Events from the disabled time are lost.
- One call is enough, also after two calls of [disableconnection](disableconnection.md).
- A call for an enabled connection changes nothing.
- Wave takes the `RBXScriptConnection` from `Signal:Connect()`. [Connection](Connection.md#which-object-the-functions-take) has the details.

## Errors

No document describes the errors.

## Example

```luau
local Value = Instance.new("NumberValue")
local Connection = Value.Changed:Connect(function(New)
    print("Changed to", New)
end)

disableconnection(Connection)
Value.Value = 1
task.wait()
enableconnection(Connection)
Value.Value = 2
task.wait() --> Changed to 2
```

## Notes for executor developers

1. Look for the saved call function of the slot. Do nothing if there is none.
2. Write it back and drop the saved copy.

Common mistakes:

- The function is connected a second time, so it runs two times for each event.
- A null pointer is written for a connection that was never disabled.

## What finalUNC checks

finalUNC first disables a connection and proves with a real event that its function does not run. If no function of your executor can do that, the main check is skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| starts events again | Core | a disabled connection gets the next real event one time, with the event value | Write the original call back to the slot that disableconnection changed. Do not connect the function a second time |
| undoes two disable calls | Strict | one enableconnection call is enough after two disable calls | The state is a flag, not a counter. The second disable call must not save the replaced call as the original |
| changes nothing for an enabled connection | Strict | a connection that was never disabled still runs one time for each event | Do nothing when the slot has no saved call. Without this check, you write a null pointer or add a second call |
<!-- checks:end -->

## See also

- [disableconnection](disableconnection.md): stops the events
