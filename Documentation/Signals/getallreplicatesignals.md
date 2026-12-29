# getallreplicatesignals

Returns the signals of all instances in the game that the client can send to the server. Only Wave documents it.

**Extended** | Signals

## Syntax

```luau
getallreplicatesignals(): {RBXScriptSignal}
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{RBXScriptSignal}` | A table of signals. The order is not defined |

## Behavior

- The list has signals of real instances. [getsignalwhitelist](getsignalwhitelist.md) gives only names.
- The call looks at each instance of the game, so it can be slow.

> [!WARNING]
> Never send all of these signals. Some of them kill your character or start a purchase.

## Errors

None.

## Example

```luau
local Signals = getallreplicatesignals()

print(typeof(Signals[1])) --> RBXScriptSignal
```

## Notes for executor developers

1. Collect the events of each class that can go to the server. Do this one time for each class, or a large game needs many seconds.
2. Walk all instances of the game.
3. For each event of the class and its base classes, make a normal signal userdata.

Common mistakes:

- Only the events that the class itself owns are added, so a `Frame` has no `MouseWheelForward`.
- All events of an instance are added, without a look at the flag.

## What finalUNC checks

finalUNC never calls another function with these signals, because a bad version can send them. It only looks for the signal of a Frame that it knows.

The answer is about [replicatesignal](replicatesignal.md), and only a server can show what that function sends. So the main checks need the finalUNC lobby and a `replicatesignal` that works. In other games they look for wrong answers and are skipped if there is none.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a list of signals | Core | a table with at least one entry, and each entry is an RBXScriptSignal | Make a normal signal userdata for each instance and each event that replicates. Do not return names or event descriptors |
| has the signal of a Frame | Core | MouseWheelForward of a Frame in PlayerGui is in the list. In the lobby, this is the Frame of the server | Walk all instances of the game, and search the base classes of each one. GuiObject owns this event, not Frame |
| has no local signal | Strict | ChildAdded of Workspace, of the local player and of a Frame in PlayerGui is not in the list, because it never goes to the server | Read the replication flag of each event descriptor, as cansignalreplicate does. Do not add all events of an instance |
<!-- checks:end -->

## See also

- [cansignalreplicate](cansignalreplicate.md): tests one signal
