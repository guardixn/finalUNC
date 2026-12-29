# geteventmember

Returns the signal of any event of an Instance by its name, also of a protected or hidden event.

**Optional** | Signals | Alias: `get_event_member`

## Syntax

```luau
geteventmember(Object: Instance, EventName: string): RBXScriptSignal
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The instance that has the event |
| `EventName` | `string` | The name of the event, such as `ChildAdded` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal of this event on this instance |

## Behavior

- Inherited events work.
- The result is a normal signal. You can connect to it and give it to functions such as [getconnections](getconnections.md).
- Events with a higher security level work too, such as `ClickDetector.MouseActionReplicated`.
- In Roblox 0.751, a normal index gives the same signal. In a Studio test, a `LocalScript` could read all 252 events of the classes that `Instance.new` can make, also the protected ones.

## Errors

| When | What happens |
| --- | --- |
| `EventName` does not exist | An error in Lynx |

## Example

```luau
local Folder = Instance.new("Folder")

geteventmember(Folder, "ChildAdded"):Connect(function(Child)
    print("Added", Child.Name)
end)

local Child = Instance.new("Folder")
Child.Name = "Coins"
Child.Parent = Folder
task.wait() --> Added Coins
```

## Notes for executor developers

1. Find the event descriptor by its name in the class descriptor and its base classes.
2. Make the signal userdata from the instance and the descriptor.

Common mistakes:

- One signal is kept for each event name, so all instances share it.

## What finalUNC checks

`ReflectionService` lists the events of a class. finalUNC picks five random ones and compares the result with a normal index.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a signal | Core | the ChildAdded event of a Folder gives an RBXScriptSignal | Find the event descriptor by its name in the class and its base classes. Instance owns ChildAdded, not Folder. Then push a signal userdata |
| the signal works | Core | a function that is connected to the signal runs one time when the Folder gets a child | Put the instance pointer and the event descriptor in the signal userdata, as the normal index does |
| belongs to the given instance | Strict | a child of a second Folder does not run the function | Use the instance from the first argument. Do not cache one signal for the event name |
| returns a protected event | Strict | ClickDetector.MouseActionReplicated gives an RBXScriptSignal | Skip the security check of the event descriptor, and do not filter hidden events |
| finds each event by its name | Strict | for five random events of random classes, the result is equal (==) to the signal that a normal index gives | Compare the full name with the event descriptors of the class and its base classes. Do not keep a list with a few names |
<!-- checks:end -->

## See also

- [getconnections](getconnections.md): the connections of the signal
- [replicatesignal](replicatesignal.md): sends such events
