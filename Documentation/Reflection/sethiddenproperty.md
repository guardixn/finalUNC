# sethiddenproperty

Writes any property of an Instance, also one that Luau cannot index, and says whether it was hidden. Interface libraries use it for settings that need a higher identity.

**Standard** | [Reflection](../README.md#reflection)

## Syntax

```luau
sethiddenproperty(Object: Object, Property: string, Value: any): boolean
```

## Example

```luau
local Fire = Instance.new("Fire")

print(sethiddenproperty(Fire, "size_xml", 12)) --> true
print(Fire.Size) --> 12
print(sethiddenproperty(Fire, "Heat", 20)) --> false
print(Fire.Heat) --> 20
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | Object | The Instance to change, or another Object such as an `EditableImage`. |
| `Property` | string | The exact name of the property. |
| `Value` | any | The new value. Its type must fit the property. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHidden` | boolean | `true` if the property is not scriptable, `false` if a normal assignment works. |

## Behavior

- The write changes the object itself. After a write to `Fire.size_xml`, `Fire.Size` has the new value, because both names use the same data.
- The identity of the script does not matter. `ScreenGui.OnTopOfCoreBlur` needs a CoreScript for a normal write, and it works here.
- A `BinaryString` accepts each byte, an enum property accepts an `EnumItem`, and `false` is a normal value.
- The call does not change which properties a script can index.
- Volcano, Krnl, Synapse X and Synapse V3 return nothing. sUNC and UNC want the boolean, so two checks notice that. Read the property again if you need to know that the write worked.
- The name must be exact. `name` is not `Name`, and the number `1` is not a name.

> [!NOTE]
> The result does not say whether the write worked. It answers the same question as the second result of `gethiddenproperty`.

## Errors

| When | What happens |
| --- | --- |
| The type of `Value` does not fit | An error, or nothing happens. The property keeps its value. |
| The class has no such property | An error |
| The property is read-only | Lynx raises an error. Other executors can do nothing. |
| The first argument is `nil`, a signal or another type | An error |

## How to build it

1. Find the property descriptor by its exact name and check that it has a setter.
2. Check the type of the Luau value, then convert it to the type of the property.
3. Call the setter on the Instance, without a check of the write security.
4. Return the inverted scriptable flag.

**Common mistakes**

- A result that says whether the write worked. It is then always `true`.
- Writing to a table that only `gethiddenproperty` reads. The object does not change.
- Writing to the memory of the field. The setter also updates other parts of the engine.
- `lua_tostring` without a length for a `BinaryString`. The value ends at the first zero byte.
- `lua_tonumber` without a type check. A table becomes 0.
- `if Value then` before the write. It ignores `false`.

## What finalUNC checks

finalUNC writes random numbers to a hidden property of three objects and clones them. The property has no visible twin, and `Clone` copies the value inside the engine, so only a real write gives each clone its number. A clone must look like a new object in everything that a script can read, so an attribute is not a place for the value.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"sethiddenproperty"}}
```

**Core checks (3)**

<details>
<summary>writes a hidden property</summary>

**Expected:** Fire.Size shows the value that was written to Fire.size\_xml

**How to fix:** Call the setter of the property descriptor on the Instance. A table that only gethiddenproperty reads does not change the object

</details>
<details>
<summary>writes into the object itself</summary>

**Expected:** random numbers in a hidden property of three objects are also in a clone of each one. Nothing else in a clone may hold the number, such as an attribute

**How to fix:** Call the setter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table that only gethiddenproperty reads has no value for the clone

</details>
<details>
<summary>writes a normal property</summary>

**Expected:** Part.Transparency changes to the new value

**How to fix:** Accept scriptable properties too. Call the setter of the descriptor in both cases, without a check of the scriptable flag

</details>

**Edge cases (14)**

<details>
<summary>returns true for a hidden property</summary>

**Expected:** the result is exactly true for Fire.size\_xml

**How to fix:** Return the inverted scriptable flag of the property descriptor after the write

</details>
<details>
<summary>returns false for a normal property</summary>

**Expected:** the result is exactly false for Part.Transparency

**How to fix:** The result says whether the property was hidden, not whether the write worked. Do not return true for each successful write

</details>
<details>
<summary>gethiddenproperty reads the new value</summary>

**Expected:** gethiddenproperty gives the number that was written to Fire.heat\_xml

**How to fix:** Both functions must use the getter and the setter of the same property descriptor

</details>
<details>
<summary>changes only the given Instance</summary>

**Expected:** a second Fire keeps the size 5

**How to fix:** Write to the Instance in argument 1. Do not change the default value or other data that the class shares

</details>
<details>
<summary>writes all bytes of a BinaryString</summary>

**Expected:** BinaryStringValue.Value keeps text with a zero byte and bytes above 127

**How to fix:** Read the argument with luaL\_checklstring and build the std::string with its length. A plain char pointer stops at the first zero byte

</details>
<details>
<summary>writes an EnumItem</summary>

**Expected:** Part.Shape is Ball after a write of Enum.PartType.Ball to Part.shape

**How to fix:** Convert an EnumItem to the value of the enum property, in the same way as a normal assignment does

</details>
<details>
<summary>writes a false value</summary>

**Expected:** Part.Anchored changes from true to false

**How to fix:** Test the number of arguments, not whether the value is true. Code such as if Value then ignores false

</details>
<details>
<summary>writes a protected property</summary>

**Expected:** DefinesCapabilities on a Folder changes from false to true

**How to fix:** Call the setter directly, so the security of the property does not matter. DefinesCapabilities needs RobloxSecurity for a normal write

</details>
<details>
<summary>works at the identity of the script</summary>

**Expected:** ScreenGui.OnTopOfCoreBlur changes to true, and the script does not set a higher identity first

**How to fix:** Do not check the write security of the property against the identity of the caller. Interface libraries set this property directly, so raise the identity inside the function or call the setter without the check

</details>
<details>
<summary>does not change what a script can index</summary>

**Expected:** after the calls, an index of Smoke.riseVelocity\_xml still fails and an index of Smoke.RiseVelocity still works

**How to fix:** Do not build this function on setscriptable. If you do, set the flag back to the state that it had before, also after an error. A constant false hides a normal property from all scripts of the game

</details>
<details>
<summary>a wrong type does not change the value</summary>

**Expected:** a table for Fire.size\_xml raises an error or does nothing, and Fire.Size stays 5

**How to fix:** Check the Luau type before you convert the value. lua\_tonumber gives 0 for a table, and that 0 must not reach the setter

</details>
<details>
<summary>a property of another class raises an error</summary>

**Expected:** size\_xml belongs to Fire, and shape belongs to Part. With a Folder and a TrussPart, the call raises an error

**How to fix:** Look the name up in the descriptor of this class and its base classes. A table with all properties of all classes reads the memory of the Folder at the offset of a Fire

</details>
<details>
<summary>a missing property raises an error</summary>

**Expected:** a random name, a name in the wrong case and a number each raise an error

**How to fix:** Test the result of the descriptor lookup before you use it, and raise an error if there is none. Check the type of the name with luaL\_checktype, because luaL\_checkstring accepts numbers

</details>
<details>
<summary>rejects a value that is not an Instance</summary>

**Expected:** nil and a signal each raise an error

**How to fix:** lua\_isuserdata is true for each Roblox type. Compare lua\_userdatatag, or the metatable, with those of an Object before you read the pointer

</details>
<!-- checks:end -->

## See also

- [`gethiddenproperty`](gethiddenproperty.md): reads the property
- [`setscriptable`](setscriptable.md): opens the property for normal code
- sUNC: <https://docs.sunc.su/Reflection/sethiddenproperty/>
