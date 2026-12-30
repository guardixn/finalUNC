# getproperties

Returns the readable properties of an Instance with their current values. Explorer and inspector scripts use it to fill a property list without an API dump.

**Extended** | [Reflection](../README.md#reflection)

## Syntax

```luau
getproperties(Object: Object): {[string]: any}
```

## Example

```luau
local Part = Instance.new("Part")

Part.Name = "Wall"

local Properties = getproperties(Part)

print(Properties.Name) --> Wall
print(Properties.Anchored) --> false
print(Properties.Destroy) --> nil
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | Object | The Instance to read from, or another Object such as an `EditableImage`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Properties` | {[string]: any} | A dictionary. Each key is a property name, and each value is the current value. |

## Behavior

- The result has the properties of the class and of all its base classes, such as `Name` and `ClassName`.
- Methods, events, callbacks and children are not in it.
- A property that cannot be read is left out without an error.
- A Luau table cannot hold `nil`, so `Parent` is missing for an Instance without a parent.
- Hidden properties can be in the result. Volt and Volcano include them.
- Each call makes a new table.

Athena returns a list of names and no values. finalUNC accepts that format and then skips the checks that need values.

## How to build it

1. Walk through the property descriptors of the class and its base classes. The descriptors of functions, events and callbacks are in other lists.
2. Call the getter of each one, without the security check, or skip a property that the thread may not read.
3. Store the value under the name, also when it is `false`.

**Common mistakes**

- A fixed list of names and an index for each. New properties are missing, and an index can return a child with the same name.
- The first protected property stops the call.
- A result that is saved for each class. The values belong to the Instance.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getproperties"}}
```

**Core checks (2)**

<details>
<summary>returns names and current values</summary>

**Expected:** Name, Size and Transparency of a Part are keys with the current values. A list with these names is also accepted

**How to fix:** Fill a table with Result\[Name\] = Value for the class and all its parent classes. Most executors document this format, and scripts index the result by name

</details>
<details>
<summary>works for another class</summary>

**Expected:** a Fire gives its own properties Heat and Size, and the read-only ClassName

**How to fix:** Read the names from the class descriptor of the given Instance. A fixed list of names works for one class only

</details>

**Edge cases (4)**

<details>
<summary>keeps values that are false</summary>

**Expected:** Anchored of a new Part is in the result with the value false

**How to fix:** Test whether the read worked, not whether the value is true. Code such as if Value then loses each false

</details>
<details>
<summary>leaves out members that are not properties</summary>

**Expected:** a method, an event and a child are not in the result

**How to fix:** Use only the property descriptors of the class. Function, event and callback descriptors are separate lists, and children are not members

</details>
<details>
<summary>accepts an Object that is not an Instance</summary>

**Expected:** the result for an EditableImage has its Size and its ClassName

**How to fix:** Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object

</details>
<details>
<summary>reads the values at each call</summary>

**Expected:** a second call has the new name, and the first result keeps the old name

**How to fix:** Create a table at each call and read each property again. Do not save the result for an Instance or for a class

</details>
<!-- checks:end -->

## See also

- [`gethiddenproperties`](gethiddenproperties.md): only the hidden ones
- [`gethiddenproperty`](gethiddenproperty.md): one property
- Volt docs: <https://volt.rs/docs/reflection/getproperties>
