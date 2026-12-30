# issignalhooked

Tells if [hooksignal](hooksignal.md) has a hook on a signal.

**Optional** | [Signals](../README.md#signals) | Also named `is_signal_hooked`

## Syntax

```luau
issignalhooked(Signal: RBXScriptSignal): boolean
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"issignalhooked"}}
```

**Core checks (3)**

<details>
<summary>is false without a hook</summary>

**Expected:** a signal that nobody hooked gives exactly false

**How to fix:** Push a boolean when your hook table has no entry for the signal. Do not return nil

</details>
<details>
<summary>is true with a hook</summary>

**Expected:** after hooksignal, a new read of the same signal gives exactly true

**How to fix:** Store the hook with the instance pointer and the event descriptor as the key. Each read of the event can give a new userdata, so its address is not a key

</details>
<details>
<summary>is false after restoresignal</summary>

**Expected:** the result is true with the hook and false after restoresignal

**How to fix:** Remove the entry from your hook table in restoresignal, also when the slots are already restored

</details>

**Edge cases (3)**

<details>
<summary>sees only the hooked signal</summary>

**Expected:** the same event of a second instance and a second event of this instance give false

**How to fix:** Use both parts of the key: the instance pointer and the event descriptor. One global flag is not enough

</details>
<details>
<summary>keeps other hooks after a restore</summary>

**Expected:** with two hooked signals, restoresignal on one leaves the other one hooked

**How to fix:** Remove only the entry of the given signal. Do not clear the whole hook table

</details>
<details>
<summary>does not count a disabled connection as a hook</summary>

**Expected:** a signal whose connection is disabled gives false

**How to fix:** Do not look for changed slots. Disable also changes a slot, so use a separate record for hooks

</details>
<!-- checks:end -->

## See also

- [hooksignal](hooksignal.md): sets the hook
