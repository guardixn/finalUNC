# geteventmember

Returns the signal of any event of an Instance by its name, also of a protected or hidden event.

**Optional** | [Signals](../README.md#signals) | Also named `get_event_member`

## Syntax

```luau
geteventmember(Object: Instance, EventName: string): RBXScriptSignal
```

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

## How to build it

1. Find the event descriptor by its name in the class descriptor and its base classes.
2. Make the signal userdata from the instance and the descriptor.

Common mistakes:

- One signal is kept for each event name, so all instances share it.

## What finalUNC checks

`ReflectionService` lists the events of a class. finalUNC picks five random ones and compares the result with a normal index.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"geteventmember"}}
```

**Core checks (2)**

<details>
<summary>returns a signal</summary>

**Expected:** the ChildAdded event of a Folder gives an RBXScriptSignal

**How to fix:** Find the event descriptor by its name in the class and its base classes. Instance owns ChildAdded, not Folder. Then push a signal userdata

</details>
<details>
<summary>the signal works</summary>

**Expected:** a function that is connected to the signal runs one time when the Folder gets a child

**How to fix:** Put the instance pointer and the event descriptor in the signal userdata, as the normal index does

</details>

**Edge cases (3)**

<details>
<summary>belongs to the given instance</summary>

**Expected:** a child of a second Folder does not run the function

**How to fix:** Use the instance from the first argument. Do not cache one signal for the event name

</details>
<details>
<summary>returns a protected event</summary>

**Expected:** ClickDetector.MouseActionReplicated gives an RBXScriptSignal

**How to fix:** Skip the security check of the event descriptor, and do not filter hidden events

</details>
<details>
<summary>finds each event by its name</summary>

**Expected:** for five random events of random classes, the result is equal (==) to the signal that a normal index gives

**How to fix:** Compare the full name with the event descriptors of the class and its base classes. Do not keep a list with a few names

</details>
<!-- checks:end -->

## See also

- [getconnections](getconnections.md): the connections of the signal
- [replicatesignal](replicatesignal.md): sends such events
