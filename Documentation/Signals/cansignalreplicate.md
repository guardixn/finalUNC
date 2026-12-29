# cansignalreplicate

Tells if [replicatesignal](replicatesignal.md) can send a signal to the server.

**Extended** | Signals | Aliases: `can_signal_replicate`, `issignalreplicateable`, `is_signal_replicateable`

## Syntax

```luau
cansignalreplicate(Signal: RBXScriptSignal): boolean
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

## Example

```luau
local Button = Instance.new("TextButton")

print(cansignalreplicate(Button.MouseButton1Click)) --> true
print(cansignalreplicate(Button.ChildAdded)) --> false
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is true for a signal that replicates | Core | Frame.MouseWheelForward gives exactly true | Read the replication flag from the event descriptor. GuiObject owns this event, so a table with the key Frame.MouseWheelForward does not have it |
| is false for a local signal | Core | Folder.ChildAdded, Part.Touched and TextButton.Activated give exactly false. Another event with the name Activated, that of Tool, can replicate | Return a boolean for each signal. Return false when the descriptor does not allow client to server replication, not nil and not an error. Do not look up only the name of the event |
| is true for a button click | Strict | TextButton.MouseButton1Click gives exactly true | This event belongs to GuiButton. Search the base classes too, and include events without parameters |
| is false for script and frame events | Strict | BindableEvent.Event, NumberValue.Changed and RunService.Heartbeat give exactly false | Do not return true for all events that a script can use. These events exist only on the client |
| does not fire the signal | Strict | a function that is connected to the same signal does not run | Only read the event descriptor. Do not try the replication to see if it raises an error |
| agrees with replicatesignal | Strict | Folder.ChildAdded gives false here, and replicatesignal raises an error for it | Use the same check in both functions, so that a script can trust the answer |
<!-- checks:end -->

## See also

- [replicatesignal](replicatesignal.md): sends the event
- [getsignalwhitelist](getsignalwhitelist.md): lists the events
