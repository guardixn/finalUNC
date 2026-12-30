# getbspval

Returns the bytes of a `BinaryString` property, such as the attributes of an Instance in their saved form. New scripts can use `gethiddenproperty`, which reads the same data.

**Optional** | [Reflection](../README.md#reflection)

## Syntax

```luau
getbspval(Object: Instance, Property: string, AsBase64: boolean?): string
```

## Example

```luau
local Part = Instance.new("Part")

Part:SetAttribute("Level", 1.5)

local Bytes = getbspval(Part, "AttributesSerialize", false)

print(typeof(Bytes)) --> string
print(#Bytes > 1) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | Instance | The Instance to read from. |
| `Property` | string | The name of a `BinaryString` property. |
| `AsBase64` | boolean? | `true` gives Base64 text and `false` gives raw bytes. Lynx needs this argument. Others ignore it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | string | The complete value. Without `AsBase64`, the documents do not say whether it is raw bytes or Base64 text. |

## Behavior

- The value is complete, also after a zero byte.
- Each call reads the current value.
- Pass `false` as the third argument, so that a script also works in Lynx.

> [!NOTE]
> No standard describes this function, and the public pages have only a few sentences. finalUNC accepts raw bytes and Base64 text. Athena describes it as a reader for physics values of a part, such as `Velocity`. If it refuses the binary property of the check, the checks are skipped.

## Errors

| When | What happens |
| --- | --- |
| The property is missing or is not a `BinaryString` | Lynx raises an error. The other pages do not say. |

## How to build it

Use the code of `gethiddenproperty` for the read. Then return the bytes, or Base64 text if argument 3 is `true`.

**Common mistakes**

- `lua_pushstring`, which stops at the first zero byte. The value in the example starts with the number 1 as four bytes, so byte 2 is already zero, and the result has a length of 1.

## What finalUNC checks

finalUNC writes random bytes to three `BinaryStringValue` objects with `sethiddenproperty` and clones them. `Clone` copies the bytes inside the engine, so only a real read gives those of each clone. A clone must look like a new object in everything that a script can read, so an attribute is not a place for the bytes.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getbspval"}}
```

**Core checks (3)**

<details>
<summary>returns the whole value</summary>

**Expected:** AttributesSerialize gives a string with all bytes, as raw bytes or as base64 text

**How to fix:** Use lua\_pushlstring with the real length. lua\_pushstring stops at the first zero byte, and byte 2 of this value is zero

</details>
<details>
<summary>reads the bytes from the object itself</summary>

**Expected:** sethiddenproperty writes random bytes to three BinaryStringValues, and a clone of each one gives its bytes, raw or as base64 text. Nothing else in a clone may hold them, such as an attribute

**How to fix:** Call the getter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table with the values that sethiddenproperty got has no value for the clone

</details>
<details>
<summary>follows a change</summary>

**Expected:** the result changes after an attribute gets a different number

**How to fix:** Call the getter of the property descriptor at each call. Do not save the bytes

</details>
<!-- checks:end -->

## See also

- [`gethiddenproperty`](gethiddenproperty.md): reads each kind of hidden property
- [`base64encode`](../Encoding/base64encode.md): makes Base64 text from the bytes
- Lynx docs: <https://getlynx.gg/docs/api/reflection>
- Athena docs: <https://getathena.gg/docs/reflection/getbspval>
- Copy of the Potassium docs: <https://github.com/rex-rbx/potassium-unofficial-docs>
