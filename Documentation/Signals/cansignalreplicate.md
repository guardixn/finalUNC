# cansignalreplicate

Tells if [replicatesignal](replicatesignal.md) can send a signal to the server.

**Standard** | [Signals](../README.md#signals) | Also named `can_signal_replicate`, `issignalreplicateable`, `is_signal_replicateable`

## Syntax

```luau
cansignalreplicate(Signal: RBXScriptSignal): boolean
```

## Example

```luau
local Button = Instance.new("TextButton")

print(cansignalreplicate(Button.MouseButton1Click)) --> true
print(cansignalreplicate(Button.ChildAdded)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to test |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `CanReplicate` | `boolean` | `true` if the client can send the event to the server |

## Behavior

- The answer belongs to the event. All instances of a class give the same one.
- Inherited events count. `Frame.MouseWheelForward` belongs to `GuiObject` and gives true.
- The signal does not fire.
- `false` means that `replicatesignal` raises an error for this signal.
- For rare events executors differ, because some use a short list of their own. finalUNC tests only common ones.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is not a signal | Not defined |

## How to build it

1. Get the event descriptor from the signal.
2. Read its flag for replication from the client to the server.
3. Push a boolean. A number or nil breaks a comparison with `true` or `false`.

Common mistakes:

- A table with class names as keys gives the answer. It misses inherited events. Use the descriptor pointer as the key.
- Only the name of the event is looked up. `Tool.Activated` goes to the server, and `TextButton.Activated` does not.
- The function tries the replication to see if it raises an error. The server then gets the event.

> [!TIP]
> Use the same test here, in `replicatesignal` and in [getsignalwhitelist](getsignalwhitelist.md), so that they never disagree.

## What finalUNC checks

The answer is about [replicatesignal](replicatesignal.md), and only a server can show what that function sends. So the main checks need the finalUNC lobby and a `replicatesignal` that works. In other games they look for wrong answers and are skipped if there is none.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"cansignalreplicate"}}
```

**Core checks (2)**

<details>
<summary>is true for a signal that replicates</summary>

**Expected:** Frame.MouseWheelForward gives exactly true

**How to fix:** Read the replication flag from the event descriptor. GuiObject owns this event, so a table with the key Frame.MouseWheelForward does not have it

</details>
<details>
<summary>is false for a local signal</summary>

**Expected:** Folder.ChildAdded, Part.Touched and TextButton.Activated give exactly false. Another event with the name Activated, that of Tool, can replicate

**How to fix:** Return a boolean for each signal. Return false when the descriptor does not allow client to server replication, not nil and not an error. Do not look up only the name of the event

</details>

**Edge cases (4)**

<details>
<summary>is true for a button click</summary>

**Expected:** TextButton.MouseButton1Click gives exactly true

**How to fix:** This event belongs to GuiButton. Search the base classes too, and include events without parameters

</details>
<details>
<summary>is false for script and frame events</summary>

**Expected:** BindableEvent.Event, NumberValue.Changed and RunService.Heartbeat give exactly false

**How to fix:** Do not return true for all events that a script can use. These events exist only on the client

</details>
<details>
<summary>does not fire the signal</summary>

**Expected:** a function that is connected to the same signal does not run

**How to fix:** Only read the event descriptor. Do not try the replication to see if it raises an error

</details>
<details>
<summary>agrees with replicatesignal</summary>

**Expected:** Folder.ChildAdded gives false here, and replicatesignal raises an error for it

**How to fix:** Use the same check in both functions, so that a script can trust the answer

</details>
<!-- checks:end -->

## See also

- [replicatesignal](replicatesignal.md): sends the event
- [getsignalwhitelist](getsignalwhitelist.md): lists the events
