# gethiddenproperty

Reads any property of an Instance, also one that Luau cannot index, and says whether it was hidden. Scripts that save a place depend on it, because most binary data of the engine is in hidden properties.

**Standard** | [Reflection](../README.md#reflection)

## Syntax

```luau
gethiddenproperty(Object: Object, Property: string): (any, boolean)
```

## Example

```luau
local Fire = Instance.new("Fire")

Fire.Size = 12

print(gethiddenproperty(Fire, "size_xml")) --> 12 true
print(gethiddenproperty(Fire, "Heat")) --> 9 false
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
- The name must be exact. `name` is not `Name`, and the number `1` is not a name.
- Volcano, Synapse X and Synapse V3 return only the value. sUNC and UNC want both results, so three checks notice that.

## Errors

| When | What happens |
| --- | --- |
| The class has no such property | An error |
| The first argument is `nil`, a signal or another type | An error |
| The property needs a higher identity | Some executors raise an error. Try `setthreadidentity(8)` first. |

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"gethiddenproperty"}}
```

**Core checks (3)**

<details>
<summary>reads a hidden property</summary>

**Expected:** Fire.size\_xml gives the current size, and it follows a change of Fire.Size

**How to fix:** Call the getter of the property descriptor on the Instance. A default value from an API dump is wrong after the first change

</details>
<details>
<summary>reads the value from the object itself</summary>

**Expected:** sethiddenproperty writes random numbers to a hidden property of three objects, and a clone of each one gives its number. Nothing else in a clone may hold the number, such as an attribute

**How to fix:** Call the getter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table with the values that sethiddenproperty got, or a list of visible twins such as Size for size\_xml, has no value for the clone

</details>
<details>
<summary>reads a normal property</summary>

**Expected:** Fire.Heat gives its value, although a script can index it

**How to fix:** Accept scriptable properties too. Scripts call this function for each property and do not check first which kind it is

</details>

**Edge cases (17)**

<details>
<summary>second result is true for a hidden property</summary>

**Expected:** result 2 is exactly true for Fire.size\_xml

**How to fix:** Return two values. The second one is the inverted scriptable flag of the property descriptor

</details>
<details>
<summary>gives the same value as an index</summary>

**Expected:** 20 random properties with a number, a text or a boolean give the value that Object\[Property\] gives

**How to fix:** Find each property through its descriptor and convert the value as a normal index does. A list of known properties always misses some

</details>
<details>
<summary>second result is false for a normal property</summary>

**Expected:** result 2 is exactly false for Fire.Heat

**How to fix:** Read the scriptable flag of this property. A constant true tells a script that each property is hidden

</details>
<details>
<summary>second result depends only on NotScriptable</summary>

**Expected:** Position (Hidden tag), DataCost (needs a higher identity) and Size give false as result 2, and size gives true

**How to fix:** Do not use the Hidden tag or the security of the property for result 2. Use only the scriptable flag, and compare the name with its case, because Part has the two properties Size and size

</details>
<details>
<summary>returns all bytes of a BinaryString</summary>

**Expected:** AttributesSerialize contains the name and the value of an attribute as raw bytes

**How to fix:** Use lua\_pushlstring with the real length. lua\_pushstring stops at the first zero byte, which is byte 2 here. Do not encode the bytes as base64

</details>
<details>
<summary>reads values that Roblox made itself</summary>

**Expected:** BasePart.Color3uint8 is a Color3 with the color of the part, and Workspace.CollisionGroupData has the text Default, the name of the first collision group

**How to fix:** Convert each type to its Luau value: Color3uint8 to a Color3, and a BinaryString to its raw bytes. Do not return the packed number, a pointer or Base64 text

</details>
<details>
<summary>returns the content of a SharedString</summary>

**Expected:** Tags of a Folder with two tags gives both names with a zero byte between them

**How to fix:** A SharedString property holds a pointer to shared content. Push the bytes of the content with lua\_pushlstring. Do not push the hash or the address, and do not stop at the zero byte

</details>
<details>
<summary>returns a false value</summary>

**Expected:** DefinesCapabilities on a new Folder gives false

**How to fix:** Do not treat a value of false as a failed read. Code such as Value or nil turns it into nil

</details>
<details>
<summary>returns an EnumItem</summary>

**Expected:** Part.shape gives Enum.PartType.Ball after Part.Shape was set to it

**How to fix:** Convert the value in the same way as a normal index. An enum property gives an EnumItem, not its number

</details>
<details>
<summary>reads a SystemAddress</summary>

**Expected:** Part.NetworkOwnerV3 gives a value that is not nil

**How to fix:** Add a conversion for the SystemAddress type. A normal index never needs it, so a function that is built on setscriptable fails here

</details>
<details>
<summary>prefers the class over its base class</summary>

**Expected:** parent and name of an AnimationRigData give their own bytes, not the values of Instance.Parent and Instance.Name

**How to fix:** Search the exact name in the class and in all its base classes before you try another spelling. AnimationRigData has the BinaryString properties parent and name, so a search that ignores case finds the wrong property

</details>
<details>
<summary>does not change what a script can index</summary>

**Expected:** after the calls, an index of Smoke.opacity\_xml still fails and an index of Smoke.Opacity still works

**How to fix:** Do not build this function on setscriptable. If you do, set the flag back to the state that it had before, also after an error. A constant false hides a normal property from all scripts of the game

</details>
<details>
<summary>accepts an Object that is not an Instance</summary>

**Expected:** an EditableImage gives its Size, and a boolean for the hidden property IsReplicatedCopy

**How to fix:** Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object

</details>
<details>
<summary>a property of another class raises an error</summary>

**Expected:** size\_xml belongs to Fire, and shape belongs to Part. With a Folder and a TrussPart, the call raises an error

**How to fix:** Look the name up in the descriptor of this class and its base classes. A table with all properties of all classes reads the memory of the Folder at the offset of a Fire

</details>
<details>
<summary>a missing property raises an error</summary>

**Expected:** an unknown name, the name of a child, a name in the wrong case and a number each raise an error

**How to fix:** Look for the exact name in the class descriptor only, and raise an error if it is not there. Do not index the Instance, because an index also finds children. Check the type of the name with luaL\_checktype, because luaL\_checkstring accepts numbers

</details>
<details>
<summary>rejects a value that is not an Instance</summary>

**Expected:** nil and a signal each raise an error

**How to fix:** lua\_isuserdata is true for each Roblox type. Compare lua\_userdatatag, or the metatable, with those of an Object before you read the pointer

</details>
<details>
<summary>reads a destroyed Instance</summary>

**Expected:** Fire.size\_xml gives the last size after Destroy

**How to fix:** Do not refuse an Instance without a parent. Destroy locks the parent, but the object and its properties still exist

</details>
<!-- checks:end -->

## See also

- [`sethiddenproperty`](sethiddenproperty.md): writes the property
- [`isscriptable`](isscriptable.md): only asks for the flag
- [`gethiddenproperties`](gethiddenproperties.md): all hidden properties at once
- sUNC: <https://docs.sunc.su/Reflection/gethiddenproperty/>
