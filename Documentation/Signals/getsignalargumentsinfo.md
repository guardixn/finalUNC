# getsignalargumentsinfo

Returns the name and the type of each value that an event passes to its functions.

**Extended** | Signals | Alias: `get_signal_arguments_info`

## Syntax

```luau
getsignalargumentsinfo(Signal: RBXScriptSignal): {{Name: string, Type: string}}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to inspect |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Values` | `{{Name: string, Type: string}}` | One table for each value, in order. Empty for an event without values |

| Field | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The parameter name from the Roblox API, such as `otherPart` |
| `Type` | `string` | The type name. [getsignalarguments](getsignalarguments.md) lists the names that executors use |

## Behavior

- The answer comes from the definition of the event. The signal needs no connection.
- The number of entries is the same as in `getsignalarguments`.
- For an event without values, Real returns one entry with the name `arg1` and the type `Variant`.

## Errors

No document describes the errors.

## Example

```luau
local Folder = Instance.new("Folder")

for Index, Value in getsignalargumentsinfo(Folder.AncestryChanged) do
    print(Index, Value.Name, Value.Type)
end
--> 1 child Instance
--> 2 parent Instance
```

## Notes for executor developers

1. Walk the parameter list of the event signature, as in `getsignalarguments`.
2. Make one table for each parameter, with the keys `Name` and `Type`.
3. Push the reflection name of the type. The C++ class name from the type information is of no use for scripts.

Common mistakes:

- The keys start with a small letter.
- Only short names work. A `std::string` keeps short text inside the object and long text behind a pointer. `inputThatCausedFocusLoss` is a good test.

## What finalUNC checks

`ReflectionService` knows the parameters of each event. finalUNC picks five random events and compares the names. Most signals come from a clone without a parent, so a function that searches the game for the Instance of a signal finds nothing.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives a name and a type | Core | Touched of a cloned Part without a parent gives one entry with the Name otherPart and an object type | Make one table for each parameter of the event signature. The keys are Name and Type, with a capital first letter. The signal holds the event descriptor, so do not search the game for the Instance |
| keeps the order of the values | Core | Folder.AncestryChanged gives the names child and parent, in this order | Read the names from the parameter list of this event descriptor, from the first parameter to the last one |
| separates events with the same name | Core | Humanoid.Touched gives the names touchingPart and humanoidPart, although Part.Touched gives otherPart | Use the event descriptor of the signal. tostring(Signal) gives only the name of the event, so a table with event names as keys is wrong |
| gives different types for one event | Strict | InputBegan gives input with an object type and gameProcessedEvent with a boolean type | Read the type of each parameter, and use the reflection name of the type, not the name of the C++ class |
| reads long names and short names | Strict | FocusLost gives enterPressed and inputThatCausedFocusLoss, and MouseWheelForward gives x and y | A std::string keeps up to 15 bytes inside the object and longer text behind a pointer. Handle both forms, or use the pointer to the interned name |
| agrees with the reflection data of Roblox | Strict | for five random events of random classes, the names are those that ReflectionService gives, in the same order | Check the offset and the entry size of the parameter list. A wrong offset gives random names or a wrong count on some events only |
| is empty for an event without values | Strict | Folder.Destroying gives an empty table, or only one entry with the Type Variant, which Real uses as a filler | Return an empty table when the parameter list has no entries. Do not return nil or an entry without fields |
| agrees with getsignalarguments | Strict | both functions give the same number of values for four events | Use the same walk over the parameter list in both functions |
<!-- checks:end -->

## See also

- [getsignalarguments](getsignalarguments.md): only the types
- [replicatesignal](replicatesignal.md): needs these values
