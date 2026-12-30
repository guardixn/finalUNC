# gethiddenproperties

Returns all hidden properties of an Instance with their current values. It is the quick way to see what the engine stores in an object that you do not know.

**Optional** | [Reflection](../README.md#reflection)

## Syntax

```luau
gethiddenproperties(Object: Object): {[string]: any}
```

## Example

```luau
local Fire = Instance.new("Fire")

Fire.Size = 12

local Hidden = gethiddenproperties(Fire)

print(Hidden.size_xml) --> 12
print(Hidden.heat_xml) --> 9
print(Hidden.Size) --> nil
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

- Hidden means not scriptable here: a normal index of the property raises an error.
- Properties of the base classes are in the result. Normal properties such as `Name` are not.
- A property that cannot be read is left out, and each executor leaves out others. Test for `nil`.
- A value of `false` is in the result.
- Each call makes a new table.

Athena returns a list of names and no values. finalUNC accepts that format and then skips the checks that need values.

## How to build it

1. Walk through the property descriptors of the class and its base classes.
2. Take each one whose scriptable flag is off and that has a getter.
3. Call the getter, convert the value, and store it under the name. If a type has no Luau value, continue with the next property.

**Common mistakes**

- A getter call for a write-only property, such as `Terrain.ClusterGrid`. It has no getter, and the call crashes the game.
- One unknown type stops the whole call.
- `if Value then` before the store. It loses each `false`.
- `{Value, true}` pairs, made from the two results of `gethiddenproperty`.

## What finalUNC checks

finalUNC writes random numbers to a hidden property of three objects and clones them. The property has no visible twin, and `Clone` copies the value inside the engine, so only a real read gives the number of each clone. A clone must look like a new object in everything that a script can read, so an attribute is not a place for the value.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"gethiddenproperties"}}
```

**Core checks (3)**

<details>
<summary>returns names and current values</summary>

**Expected:** size\_xml and heat\_xml of a Fire are keys with the current size and heat. A list with these names is also accepted

**How to fix:** Fill a table with Result\[Name\] = Value. Most executors document this format. Do not store pairs of the value and the boolean of gethiddenproperty

</details>
<details>
<summary>reads the values from the object itself</summary>

**Expected:** sethiddenproperty writes random numbers to a hidden property of three objects, and the result for a clone of each one has its number. Nothing else in a clone may hold the number, such as an attribute

**How to fix:** Call the getter of each property descriptor on the Instance. Clone copies the value inside the engine, so a list of known names with their visible twins, such as Size for size\_xml, does not find it

</details>
<details>
<summary>leaves out normal properties</summary>

**Expected:** Size, Heat and Name of a Fire are not in the result, but size\_xml is

**How to fix:** Add a property only if the scriptable flag of its descriptor is off. The function getproperties returns the normal ones

</details>

**Edge cases (4)**

<details>
<summary>handles a class with inherited properties</summary>

**Expected:** a Part gives size (from BasePart) and shape (from Part), and there is no error

**How to fix:** Walk through the class descriptor and all its parent classes. Skip a property that has no getter or no Luau type, and continue with the next one

</details>
<details>
<summary>keeps values that are false</summary>

**Expected:** NeedsPivotMigration of a new Model is in the result with the value false

**How to fix:** Test whether the read worked, not whether the value is true. Code such as if Value then loses each false

</details>
<details>
<summary>accepts an Object that is not an Instance</summary>

**Expected:** the result for an EditableImage has the hidden property IsReplicatedCopy and not the normal property Size

**How to fix:** Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object

</details>
<details>
<summary>makes a new table for each call</summary>

**Expected:** a second call has the new value, and the first result keeps the old value

**How to fix:** Create a table at each call and read each property again. A cached table shows old values or changes under the caller

</details>
<!-- checks:end -->

## See also

- [`gethiddenproperty`](gethiddenproperty.md): one property, with the same values
- [`getproperties`](getproperties.md): the normal properties
- Volt docs: <https://volt.rs/docs/reflection/gethiddenproperties>
