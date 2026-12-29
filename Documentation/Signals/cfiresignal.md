# cfiresignal

Fires a signal through the engine, so engine connections and CoreScript connections run too. Use it when [firesignal](firesignal.md) is not enough because C++ code listens to the event.

**Optional** | Signals | Alias: `c_fire_signal`

## Syntax

```luau
cfiresignal(Signal: RBXScriptSignal, ...: any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to fire. A signal from `GetPropertyChangedSignal` is not allowed |
| `...` | `any` | The values of the event. Their types and their number must match the event |

## Returns

Nothing.

## Behavior

- All connections of the signal run one time.
- The call uses the event queue of the engine. With deferred signals, the functions run after `cfiresignal` returns.
- The property itself does not change.
- A table arrives as a copy with the same content, because the engine converts the values.

## Errors

| When | What happens |
| --- | --- |
| A value has a wrong type | Lynx raises an error. A bad version can crash the client |
| The signal is not an engine event | Not defined in most executors |

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(function(New)
    print("Changed to", New)
end)

cfiresignal(Value.Changed, 5)
task.wait() --> Changed to 5
print(Value.Value) --> 0
```

## Notes for executor developers

1. Get the instance and the event descriptor from the signal. A property signal has no descriptor, so raise an error for it.
2. Compare the number and the types of the values with the signature. The engine trusts them.
3. Convert the values, then call the fire function of the descriptor.

Common mistakes:

- It is a second name for `firesignal`. Engine connections do not run then.
- A string is passed for an Instance. The engine reads it as a pointer.

## What finalUNC checks

The first check fires `Sound.DidLoop` of a new `Sound` with a random text and a random number. Nothing in Luau can cause this event with these values. In the finalUNC lobby, a private function of a game script also counts its calls, and the server compares the count.

On a new instance, no safe check can see if engine connections run. finalUNC finds a renamed [firesignal](firesignal.md) in another way: it passes a table through `BindableEvent.Event`. The engine gives the function a copy, and `firesignal` gives it the same table.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| runs each connected function once | Core | Sound.DidLoop of a new Sound has three connected functions. Each one runs one time with the random text and the random number of the call | Convert the values to the types in the event signature and call the fire function of the event descriptor with the instance. Do not cause the event in another way: nothing in Luau makes a Sound without a file loop |
| runs the function of a game script | Core | in the lobby, a private function of the script Vault runs one time for each call. The server picks how often this check calls cfiresignal, and compares the count | Fire the event descriptor of the engine. It calls each slot of the signal, whoever connected it |
| passes an Instance | Strict | cfiresignal(Folder.ChildAdded, Object) gives the function the same Instance | Put a shared pointer to the instance in the engine value. The event code then pushes the normal userdata for that instance |
| converts the values as the engine does | Strict | a table that goes through BindableEvent.Event arrives as a copy with the same content, because the engine converts it | Convert the values to engine values and fire the event descriptor. If the same table arrives, the function is only a second name for firesignal, and engine connections get nothing |
| changes nothing else | Strict | NumberValue.Value stays 0, and the event of a second instance does not fire | Fire the event only, for the instance in the signal userdata. Do not set the property |
| does not pass a value of a wrong type | Strict | cfiresignal(Folder.ChildAdded, "text") raises an error, or the function does not get the text | Check the type of each value against the event signature before you call the engine. The engine reads a string as an Instance pointer and can crash |
<!-- checks:end -->

## See also

- [firesignal](firesignal.md): runs only Luau functions and takes all types
- [getsignalargumentsinfo](getsignalargumentsinfo.md): shows the types that an event needs
