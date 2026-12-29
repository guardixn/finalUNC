# getsignalarguments

Returns the type names of the values that an event passes to its functions. Use it to build a correct call of [replicatesignal](replicatesignal.md).

**Extended** | Signals | Aliases: `get_signal_arguments`, `getreplicatesignalarguments`

## Syntax

```luau
getsignalarguments(Signal: RBXScriptSignal): {string}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to inspect |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Types` | `{string}` | The type names in the order of the values. Empty for an event without values |

## Behavior

- The answer comes from the definition of the event. The signal needs no connection and does not have to fire first.
- Executors name one type in different ways. finalUNC accepts all of these:

| Value of the event | Accepted names |
| --- | --- |
| An Instance | `Instance`, for some events the class name, such as `InputObject` |
| A boolean | `boolean`, `bool` |
| A number | `number`, `int`, `int64`, `float`, `double` |
| A string | `string` |
| The name of a property, as in `Folder.Changed` | `string`, `Property` |
| No value | An empty list, or only `Variant` in Real |

- An event with free values, such as `BindableEvent.Event`, has no defined result.

> [!NOTE]
> The pages of Athena and one old page of Wave say that this function returns values and not types. All other documents say types, so finalUNC tests types. If the list for `AncestryChanged` is empty, all checks are skipped.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is not a signal | Real raises an error |

## Example

```luau
local Folder = Instance.new("Folder")

print(table.concat(getsignalarguments(Folder.AncestryChanged), ", ")) --> Instance, Instance
print(#getsignalarguments(Folder.ChildAdded)) --> 1
```

## Notes for executor developers

1. Get the event descriptor from the signal.
2. Walk the parameter list of its signature from the begin pointer to the end pointer.
3. Push the reflection name of each type.

Common mistakes:

- A wrong offset gives a very large count for some events and a correct one for others. Test events with 0, 1 and 2 values.
- The event name is the key of a table. `NumberValue.Changed` passes a number, and `Folder.Changed` passes a string. `Humanoid.Touched` passes two parts, and `Part.Touched` passes one.

## What finalUNC checks

`ReflectionService` knows the parameters of each event. finalUNC picks five random events and compares the count. Most signals come from a clone without a parent, so a function that searches the game for the Instance of a signal finds nothing.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives two types for AncestryChanged | Core | AncestryChanged of a cloned Folder without a parent gives {"Instance", "Instance"} | Walk the parameter list in the signature of the event descriptor and add the reflection name of each type. The signal holds the descriptor, so do not search the game for the Instance |
| separates events with the same name | Core | Part.Touched has 1 type and Humanoid.Touched has 2. TextButton.Activated has 2 types and Tool.Activated has none | Use the event descriptor of the signal. tostring(Signal) gives only the name of the event, so a table with event names as keys is wrong |
| agrees with the reflection data of Roblox | Strict | for five random events of random classes, the number of types is the number of parameters that ReflectionService gives | Check the offset and the entry size of the parameter list. A wrong offset gives counts such as 178 or 227 on some events only |
| names the type of the value and not of the event | Strict | Folder.Changed gives string or Property, which is the name of Roblox for the type, and NumberValue.Changed gives a number type | NumberValue has its own Changed event. Use the event descriptor of the signal, not a table with event names as keys |
| is empty for an event without values | Strict | Folder.Destroying and TextButton.MouseButton1Click give an empty table, or only the word Variant, which Real uses as a filler | Return an empty table when the begin and end pointers of the parameter list are equal. Do not return nil |
| keeps the order of the values | Strict | UserInputService.InputBegan gives an object type first and a boolean type second | Add the types from the first parameter to the last one, at the indexes 1 and 2 |
| names simple types | Strict | AttributeChanged gives a string type, and Humanoid.HealthChanged gives a number type | Read the type of each parameter. Do not write Instance for all of them |
<!-- checks:end -->

## See also

- [getsignalargumentsinfo](getsignalargumentsinfo.md): names and types
