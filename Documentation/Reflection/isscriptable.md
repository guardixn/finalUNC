# isscriptable

Says whether Luau can index a property of an Instance. In the API dump, this is the question whether the property has the `NotScriptable` tag.

**Standard** | Reflection

## Syntax

```luau
isscriptable(Object: Object, Property: string): boolean?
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

## Example

```luau
local Fire = Instance.new("Fire")

print(isscriptable(Fire, "Size")) --> true
print(isscriptable(Fire, "size_xml")) --> false
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for normal properties | Core | Fire.Heat and the inherited Fire.Name give exactly true | Find the property descriptor in the class descriptor of the Instance, also in its parent classes, and return its scriptable flag |
| false for a NotScriptable property | Core | Fire.size_xml gives exactly false | Return the flag as it is, not inverted. The property exists, so nil or an error is wrong |
| agrees with the engine for random properties | Core | for the properties of three random classes, the result is the same as in ReflectionService, which lists what a script can read | Read the scriptable flag from the property descriptor. A list of known properties always misses some, and an index with pcall is wrong for a property that needs a higher identity |
| nil for a missing property | Strict | a name that is not a property gives nil, or the call raises an error | When the descriptor lookup finds nothing, push nil. The value false says that the property exists but is not scriptable |
| ignores the Hidden tag | Strict | Part.Position gives true, because it has the Hidden tag but not the NotScriptable tag | Do not use the Hidden tag. It only removes a property from the Properties window in Studio, and many such properties are normal for scripts |
| ignores the security of the property | Strict | Instance.DataCost gives true, although it needs a higher identity | Do not index the property to find out. An index fails at a low identity, but only the scriptable flag of the descriptor counts |
| compares names with case | Strict | Part.Size gives true and Part.size gives false | Compare the property name exactly. Both properties exist on a Part, and only the one with a capital letter is scriptable |
| accepts an Object that is not an Instance | Strict | an EditableImage gives true for Size and false for IsReplicatedCopy | Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object |
| a child is not a property | Strict | the name of a child does not give true | Do not use pcall and an index as the implementation, because Folder[ChildName] works for children. Look in the class descriptor |
| follows setscriptable | Strict | after each call of setscriptable, the result says whether Fire.heat_xml can be indexed | Read the flag that setscriptable changes, at each call. Do not use a list that was made from an API dump |
<!-- checks:end -->

## See also

- [`setscriptable`](setscriptable.md): changes the flag
- [`gethiddenproperty`](gethiddenproperty.md): reads the property without a change of the flag
- sUNC: <https://docs.sunc.su/Reflection/isscriptable/>
