# gethiddenproperties

Returns all hidden properties of an Instance with their current values. It is the quick way to see what the engine stores in an object that you do not know.

**Extended** | Reflection

## Syntax

```luau
gethiddenproperties(Object: Object): {[string]: any}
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

## Errors

None is documented.

## Example

```luau
local Fire = Instance.new("Fire")

Fire.Size = 12

local Hidden = gethiddenproperties(Fire)

print(Hidden.size_xml) --> 12
print(Hidden.heat_xml) --> 9
print(Hidden.Size) --> nil
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns names and current values | Core | size_xml and heat_xml of a Fire are keys with the current size and heat. A list with these names is also accepted | Fill a table with Result[Name] = Value. Most executors document this format. Do not store pairs of the value and the boolean of gethiddenproperty |
| reads the values from the object itself | Core | sethiddenproperty writes random numbers to a hidden property of three objects, and the result for a clone of each one has its number. Nothing else in a clone may hold the number, such as an attribute | Call the getter of each property descriptor on the Instance. Clone copies the value inside the engine, so a list of known names with their visible twins, such as Size for size_xml, does not find it |
| leaves out normal properties | Core | Size, Heat and Name of a Fire are not in the result, but size_xml is | Add a property only if the scriptable flag of its descriptor is off. The function getproperties returns the normal ones |
| handles a class with inherited properties | Strict | a Part gives size (from BasePart) and shape (from Part), and there is no error | Walk through the class descriptor and all its parent classes. Skip a property that has no getter or no Luau type, and continue with the next one |
| keeps values that are false | Strict | NeedsPivotMigration of a new Model is in the result with the value false | Test whether the read worked, not whether the value is true. Code such as if Value then loses each false |
| accepts an Object that is not an Instance | Strict | the result for an EditableImage has the hidden property IsReplicatedCopy and not the normal property Size | Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object |
| makes a new table for each call | Strict | a second call has the new value, and the first result keeps the old value | Create a table at each call and read each property again. A cached table shows old values or changes under the caller |
<!-- checks:end -->

## See also

- [`gethiddenproperty`](gethiddenproperty.md): one property, with the same values
- [`getproperties`](getproperties.md): the normal properties
- Volt docs: <https://volt.rs/docs/reflection/gethiddenproperties>
