# getsignalwhitelist

Returns the names of the events that the client can send to the server with [replicatesignal](replicatesignal.md).

**Extended** | Signals | Alias: `get_signal_whitelist`

## Syntax

```luau
getsignalwhitelist(): {{Parent: string, Event: string}}
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{{Parent: string, Event: string}}` | An array with one table for each event. The order is not defined |

| Field | Type | Description |
| --- | --- | --- |
| `Parent` | `string` | The class that owns the event, such as `GuiObject` |
| `Event` | `string` | The name of the event, such as `MouseWheelForward` |

## Behavior

- `Parent` is the owner. `Frame` inherits `MouseWheelForward`, so the entry has `GuiObject`.
- The length differs a lot. A public list of the engine events has 176 names. Real returns a fixed list with 6 events of remotes.
- An executor can leave out dangerous events, such as `Player.Kill`.

## Errors

None.

## Example

```luau
for _, Entry in getsignalwhitelist() do
    if Entry.Event == "MouseWheelForward" then
        print(`{Entry.Parent}.{Entry.Event}`) --> GuiObject.MouseWheelForward
    end
end
```

## Notes for executor developers

1. Walk all class descriptors and their own events.
2. Keep each event whose descriptor allows replication from the client to the server.
3. Add one table for it, at the next index of the array.

Common mistakes:

- Each subclass gets an entry too, so the list becomes very long.
- The entries are texts such as `Player.Kill`, or the class names are keys. Scripts read `Entry.Parent` and `Entry.Event`.
- The wrong bit of the flags is read. The list then has other events, such as `ChildAdded`.

## What finalUNC checks

The answer is about [replicatesignal](replicatesignal.md), and only a server can show what that function sends. So the main checks need the finalUNC lobby and a `replicatesignal` that works. In other games they look for wrong answers and are skipped if there is none.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a list with entries | Core | an array with at least one entry | Collect all event descriptors that allow client to server replication, and add them at the indexes 1, 2, 3. Do not use class names as keys |
| each entry has Parent and Event | Core | Parent and Event are strings with text in each entry | Make a table with two fields for each event: Parent is the class that owns the event, and Event is its name. One text such as Player.Kill is wrong |
| has only events that can go to the server | Core | at least one of Kill, MouseWheelForward, MouseActionReplicated, TriggeredActionReplicated, MouseButton1Click and OnServerEvent is in the list. ChildAdded and Heartbeat are not | Read the replication flag of the event descriptors. Check the bit that you test, because a wrong bit gives a list of other events |
| agrees with cansignalreplicate | Strict | if GuiObject.MouseWheelForward is in the list, cansignalreplicate gives true for it | Use the same data in both functions |
<!-- checks:end -->

## See also

- [getallreplicatesignals](getallreplicatesignals.md): real signals, not names
- [cansignalreplicate](cansignalreplicate.md): tests one signal
