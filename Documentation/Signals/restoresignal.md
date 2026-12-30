# restoresignal

Removes the hook that [hooksignal](hooksignal.md) put on a signal, so the connections work as before.

**Optional** | [Signals](../README.md#signals) | Also named `restore_signal`, `unhooksignal`

## Syntax

```luau
restoresignal(Signal: RBXScriptSignal): ()
```

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(function(New)
    print("Changed to", New)
end)

hooksignal(Value.Changed, function()
    return false
end)
Value.Value = 1
task.wait() -- the hook blocks the function

restoresignal(Value.Changed)
Value.Value = 2
task.wait() --> Changed to 2
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal with the hook |

## Returns

Nothing in Synapse X V3 and Lynx. Athena returns `true` if there was a hook.

## Behavior

- All original connections run again, one time for each event, also those that the hook blocked.
- Hooks on other signals stay.
- You can hook the signal again.
- For a signal without a hook, Athena returns `false`. Other documents do not say what happens, so ask [issignalhooked](issignalhooked.md) first.

> [!TIP]
> Call it before you destroy the instance.

## How to build it

1. Find the hook with the instance pointer and the event descriptor.
2. Write the saved call function back to each slot that you changed.
3. Drop the entry, and free the hook after the calls that are still in the deferred queue.

Common mistakes:

- Your hook design disables connections and adds its own, and one of the two is not undone. The function then never runs, or runs two times.
- All hooks are removed at one time.
- A connection that the user disabled before the hook is enabled again.

## What finalUNC checks

finalUNC first proves with a real event that [hooksignal](hooksignal.md) can stop a connection. If it cannot, the main checks are skipped, because there is no hook to look at.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"restoresignal"}}
```

**Core checks (2)**

<details>
<summary>stops the hook</summary>

**Expected:** the hook runs for the event before restoresignal and not for the event after it

**How to fix:** Write the original call back to each slot that hooksignal replaced, then drop the entry of the signal

</details>
<details>
<summary>starts the original connection again</summary>

**Expected:** one event after restoresignal runs the connected function one time with the event value

**How to fix:** If hooksignal disables the original connections, enable them again here. Also remove your own helper connection, or the function runs two times

</details>

**Edge cases (3)**

<details>
<summary>leaves the connection list as it was</summary>

**Expected:** getconnections gives one entry with the original function and Enabled == true

**How to fix:** Remove each connection that hooksignal added, and set each slot that it disabled back to its old state

</details>
<details>
<summary>restores only the given signal</summary>

**Expected:** the hook on a second instance still blocks its connection

**How to fix:** Find the hook with the instance pointer and the event descriptor. Do not restore all hooks at one time

</details>
<details>
<summary>allows a new hook</summary>

**Expected:** after restoresignal, a second hooksignal call works and the old hook stays silent

**How to fix:** Clear all data of the old hook. If hooksignal finds an old entry, it must not reuse the old function

</details>
<!-- checks:end -->

## See also

- [hooksignal](hooksignal.md): sets the hook
- [issignalhooked](issignalhooked.md): tells if there is one
