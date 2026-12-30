# isscriptable

Says whether Luau can index a property of an Instance. In the API dump, this is the question whether the property has the `NotScriptable` tag.

**Standard** | [Reflection](../README.md#reflection)

## Syntax

```luau
isscriptable(Object: Object, Property: string): boolean?
```

## Example

```luau
local Fire = Instance.new("Fire")

print(isscriptable(Fire, "Size")) --> true
print(isscriptable(Fire, "size_xml")) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | Object | An Instance of the class that has the property, or another Object such as an `EditableImage`. |
| `Property` | string | The exact name of the property. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | boolean? | `true` if the property is scriptable, `false` if it is not, `nil` if the class has no property with this name. |

## Behavior

- The `Hidden` tag does not count. It only removes a property from the Properties window of Studio, and scripts can use many of these, such as `BasePart.Position`.
- Security does not count either. `Instance.DataCost` needs a capability, but it is scriptable.
- A Part has `Size`, which is scriptable, and `size`, which is not.
- The result changes after `setscriptable`.

## Errors

| When | What happens |
| --- | --- |
| The class has no such property | Volt and Athena raise an error. sUNC, Real and Lynx give `nil`. |

## How to build it

Check argument 1 for the type `Object` too. `typeof` gives `Object` for an `EditableImage`, which is not an Instance and has a class descriptor like one. sUNC takes each Object since August 2026.

1. Find the class descriptor of the Instance, then the property descriptor by its exact name. Search the base classes too.
2. Return the scriptable flag of the descriptor, or `nil` if you found none.

**Common mistakes**

- `pcall` and an index. It gives `true` for the name of a child and for a method, and it depends on the identity.
- The `Hidden` flag in place of the scriptable flag. Many properties have both tags, so a test with one property does not show the mistake.
- `false` for a property that does not exist.
- A list from an API dump. It is wrong after `setscriptable` and after a Roblox update.

## What finalUNC checks

finalUNC takes the properties of three random classes from `ReflectionService`, which knows for each one if a script can read it. A fixed list of names cannot pass.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isscriptable"}}
```

**Core checks (3)**

<details>
<summary>true for normal properties</summary>

**Expected:** Fire.Heat and the inherited Fire.Name give exactly true

**How to fix:** Find the property descriptor in the class descriptor of the Instance, also in its parent classes, and return its scriptable flag

</details>
<details>
<summary>false for a NotScriptable property</summary>

**Expected:** Fire.size\_xml gives exactly false

**How to fix:** Return the flag as it is, not inverted. The property exists, so nil or an error is wrong

</details>
<details>
<summary>agrees with the engine for random properties</summary>

**Expected:** for the properties of three random classes, the result is the same as in ReflectionService, which lists what a script can read

**How to fix:** Read the scriptable flag from the property descriptor. A list of known properties always misses some, and an index with pcall is wrong for a property that needs a higher identity

</details>

**Edge cases (8)**

<details>
<summary>a property of another class is not true</summary>

**Expected:** size\_xml belongs to Fire. With a Folder, the call does not give true, or it raises an error

**How to fix:** Look the name up in the descriptor of this class and its base classes. A table with all properties of all classes reads the memory of the Folder at the offset of a Fire

</details>
<details>
<summary>nil for a missing property</summary>

**Expected:** a name that is not a property gives nil, or the call raises an error

**How to fix:** When the descriptor lookup finds nothing, push nil. The value false says that the property exists but is not scriptable

</details>
<details>
<summary>ignores the Hidden tag</summary>

**Expected:** Part.Position gives true, because it has the Hidden tag but not the NotScriptable tag

**How to fix:** Do not use the Hidden tag. It only removes a property from the Properties window in Studio, and many such properties are normal for scripts

</details>
<details>
<summary>ignores the security of the property</summary>

**Expected:** Instance.DataCost gives true, although it needs a higher identity

**How to fix:** Do not index the property to find out. An index fails at a low identity, but only the scriptable flag of the descriptor counts

</details>
<details>
<summary>compares names with case</summary>

**Expected:** Part.Size gives true and Part.size gives false

**How to fix:** Compare the property name exactly. Both properties exist on a Part, and only the one with a capital letter is scriptable

</details>
<details>
<summary>accepts an Object that is not an Instance</summary>

**Expected:** an EditableImage gives true for Size and false for IsReplicatedCopy

**How to fix:** Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object

</details>
<details>
<summary>a child is not a property</summary>

**Expected:** the name of a child does not give true

**How to fix:** Do not use pcall and an index as the implementation, because Folder\[ChildName\] works for children. Look in the class descriptor

</details>
<details>
<summary>follows setscriptable</summary>

**Expected:** after each call of setscriptable, the result says whether Fire.heat\_xml can be indexed

**How to fix:** Read the flag that setscriptable changes, at each call. Do not use a list that was made from an API dump

</details>
<!-- checks:end -->

## See also

- [`setscriptable`](setscriptable.md): changes the flag
- [`gethiddenproperty`](gethiddenproperty.md): reads the property without a change of the flag
- sUNC: <https://docs.sunc.su/Reflection/isscriptable/>
