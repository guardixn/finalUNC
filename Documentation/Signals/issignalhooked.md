# issignalhooked

Tells if [hooksignal](hooksignal.md) has a hook on a signal.

**Extended** | Signals | Alias: `is_signal_hooked`

## Syntax

```luau
issignalhooked(Signal: RBXScriptSignal): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to test |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHooked` | `boolean` | `true` while the signal has a hook |

## Behavior

- The answer is for one event of one instance.
- It is false again after [restoresignal](restoresignal.md).
- A disabled connection is not a hook.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is another userdata | Athena returns `false` |

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(print)
print(issignalhooked(Value.Changed)) --> false

hooksignal(Value.Changed, function()
    return true
end)
print(issignalhooked(Value.Changed)) --> true

restoresignal(Value.Changed)
print(issignalhooked(Value.Changed)) --> false
```

## Notes for executor developers

1. Make the key from the instance pointer and the event descriptor.
2. Look it up in the table of `hooksignal`.
3. Push `true` or `false`, never nil.

Common mistakes:

- The address of the signal userdata is the key. It can change each time a script reads the event.
- Changed slots count as a hook. `Disable` changes a slot too.
- The entry stays when the instance is destroyed. A new instance can get the same address.

## What finalUNC checks

finalUNC first proves with a real event that [hooksignal](hooksignal.md) can stop a connection. If it cannot, the main checks are skipped, because there is no hook to look at.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is false without a hook | Core | a signal that nobody hooked gives exactly false | Push a boolean when your hook table has no entry for the signal. Do not return nil |
| is true with a hook | Core | after hooksignal, a new read of the same signal gives exactly true | Store the hook with the instance pointer and the event descriptor as the key. Each read of the event can give a new userdata, so its address is not a key |
| is false after restoresignal | Core | the result is true with the hook and false after restoresignal | Remove the entry from your hook table in restoresignal, also when the slots are already restored |
| sees only the hooked signal | Strict | the same event of a second instance and a second event of this instance give false | Use both parts of the key: the instance pointer and the event descriptor. One global flag is not enough |
| keeps other hooks after a restore | Strict | with two hooked signals, restoresignal on one leaves the other one hooked | Remove only the entry of the given signal. Do not clear the whole hook table |
| does not count a disabled connection as a hook | Strict | a signal whose connection is disabled gives false | Do not look for changed slots. Disable also changes a slot, so use a separate record for hooks |
<!-- checks:end -->

## See also

- [hooksignal](hooksignal.md): sets the hook
