# gethiddenproperty

Reads any property of an Instance, also one that Luau cannot index, and says whether it was hidden. Scripts that save a place depend on it, because most binary data of the engine is in hidden properties.

**Standard** | Reflection

## Syntax

```luau
gethiddenproperty(Object: Object, Property: string): (any, boolean)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | Object | The Instance to read from, or another Object such as an `EditableImage`. |
| `Property` | string | The exact name of the property. Upper and lower case matter. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | any | The current value of the property. |
| `IsHidden` | boolean | `true` if the property is not scriptable, `false` if a normal index works. |

## Behavior

- `IsHidden` follows only the `NotScriptable` tag. The `Hidden` tag and the security of a property do not matter, so `Position` and `DataCost` give `false`.
- A class can have a property whose name is almost the name of a base property. `AnimationRigData.parent` holds binary data, and `Instance.Parent` is the parent. `Part.size` and `Part.Size` are two properties too.
- A `BinaryString` gives the raw bytes, a `SharedString` gives its content, and an enum property gives an `EnumItem`.
- `Instance.Tags` is a `SharedString` with all tags in alphabetical order and a zero byte between them. `Instance.AttributesSerialize` is a `BinaryString`, and it is empty for an Instance without attributes.
- The call changes nothing. A hidden property stays hidden, and a normal one stays normal.
- You can read a destroyed Instance.
- Executors differ for a name that is not a property. Volt gives `nil`, and others raise an error.
- Volcano, Synapse X and Synapse V3 return only the value. sUNC and UNC want both results, so three checks notice that.

## Errors

| When | What happens |
| --- | --- |
| The class has no such property | `nil` or an error, see above. |
| The property needs a higher identity | Some executors raise an error. Try `setthreadidentity(8)` first. |

## Example

```luau
local Fire = Instance.new("Fire")

Fire.Size = 12

print(gethiddenproperty(Fire, "size_xml")) --> 12 true
print(gethiddenproperty(Fire, "Heat")) --> 9 false
```

## Notes for executor developers

Check argument 1 for the type `Object` too. `typeof` gives `Object` for an `EditableImage`, which is not an Instance and has a class descriptor like one. sUNC takes each Object since August 2026.

1. Find the property descriptor by its exact name in the class and its base classes.
2. Check that it has a getter. `Workspace.CollisionGroups` has none, and a call through a null pointer crashes the game.
3. Call the getter on the Instance and push the value. Use `lua_pushlstring` with the real length for binary data.
4. Push the inverted scriptable flag of the descriptor as result 2.

> [!WARNING]
> Do not build this on `setscriptable`. The game can see the open property for a moment, types without a Luau value fail, and a normal property is hidden from all scripts afterwards.

**Common mistakes**

- `lua_pushstring` for a `BinaryString`. It stops at the first zero byte.
- Base64 text as the result. Scripts expect raw bytes and encode them themselves.
- The hash or the pointer of a `SharedString` in place of its content.
- A search that ignores case. It gives an Instance for `AnimationRigData.parent`, and a script that saves the place stops using the function.
- An index of the Instance for an unknown name. It returns a child with that name.

## What finalUNC checks

finalUNC writes random numbers to a hidden property of three objects and clones them. The property has no visible twin, and `Clone` copies the value inside the engine, so only a real read gives the number of each clone. A clone must look like a new object in everything that a script can read, so an attribute is not a place for the value.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| reads a hidden property | Core | Fire.size_xml gives the current size, and it follows a change of Fire.Size | Call the getter of the property descriptor on the Instance. A default value from an API dump is wrong after the first change |
| reads the value from the object itself | Core | sethiddenproperty writes random numbers to a hidden property of three objects, and a clone of each one gives its number. Nothing else in a clone may hold the number, such as an attribute | Call the getter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table with the values that sethiddenproperty got, or a list of visible twins such as Size for size_xml, has no value for the clone |
| second result is true for a hidden property | Strict | result 2 is exactly true for Fire.size_xml | Return two values. The second one is the inverted scriptable flag of the property descriptor |
| reads a normal property | Core | Fire.Heat gives its value, although a script can index it | Accept scriptable properties too. Scripts call this function for each property and do not check first which kind it is |
| gives the same value as an index | Strict | 20 random properties with a number, a text or a boolean give the value that Object[Property] gives | Find each property through its descriptor and convert the value as a normal index does. A list of known properties always misses some |
| second result is false for a normal property | Strict | result 2 is exactly false for Fire.Heat | Read the scriptable flag of this property. A constant true tells a script that each property is hidden |
| second result depends only on NotScriptable | Strict | Position (Hidden tag), DataCost (needs a higher identity) and Size give false as result 2, and size gives true | Do not use the Hidden tag or the security of the property for result 2. Use only the scriptable flag, and compare the name with its case, because Part has the two properties Size and size |
| returns all bytes of a BinaryString | Strict | AttributesSerialize contains the name and the value of an attribute as raw bytes | Use lua_pushlstring with the real length. lua_pushstring stops at the first zero byte, which is byte 2 here. Do not encode the bytes as base64 |
| returns the content of a SharedString | Strict | Tags of a Folder with two tags gives both names with a zero byte between them | A SharedString property holds a pointer to shared content. Push the bytes of the content with lua_pushlstring. Do not push the hash or the address, and do not stop at the zero byte |
| returns a false value | Strict | DefinesCapabilities on a new Folder gives false | Do not treat a value of false as a failed read. Code such as Value or nil turns it into nil |
| returns an EnumItem | Strict | Part.shape gives Enum.PartType.Ball after Part.Shape was set to it | Convert the value in the same way as a normal index. An enum property gives an EnumItem, not its number |
| reads a SystemAddress | Strict | Part.NetworkOwnerV3 gives a value that is not nil | Add a conversion for the SystemAddress type. A normal index never needs it, so a function that is built on setscriptable fails here |
| prefers the class over its base class | Strict | parent and name of an AnimationRigData give their own bytes, not the values of Instance.Parent and Instance.Name | Search the exact name in the class and in all its base classes before you try another spelling. AnimationRigData has the BinaryString properties parent and name, so a search that ignores case finds the wrong property |
| does not change what a script can index | Strict | after the calls, an index of Smoke.opacity_xml still fails and an index of Smoke.Opacity still works | Do not build this function on setscriptable. If you do, set the flag back to the state that it had before, also after an error. A constant false hides a normal property from all scripts of the game |
| accepts an Object that is not an Instance | Strict | an EditableImage gives its Size, and a boolean for the hidden property IsReplicatedCopy | Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object |
| a missing property has no value | Strict | an unknown name and the name of a child give nil, or the call raises an error | Look for the name in the class descriptor only. Do not index the Instance, because an index also finds children |
| reads a destroyed Instance | Strict | Fire.size_xml gives the last size after Destroy | Do not refuse an Instance without a parent. Destroy locks the parent, but the object and its properties still exist |
<!-- checks:end -->

## See also

- [`sethiddenproperty`](sethiddenproperty.md): writes the property
- [`isscriptable`](isscriptable.md): only asks for the flag
- [`gethiddenproperties`](gethiddenproperties.md): all hidden properties at once
- sUNC: <https://docs.sunc.su/Reflection/gethiddenproperty/>
