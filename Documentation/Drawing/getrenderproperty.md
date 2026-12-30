# getrenderproperty

Reads one property of a drawing object by its name. It gives the same value as `Object[Property]`. Scripts use it when the name is in a variable.

**Standard** | [Drawing](../README.md#drawing) | Also named `get_render_property`

## Syntax

```luau
getrenderproperty(Object: Drawing, Property: string): any
```

## Example

```luau
local Shape = Drawing.new("Circle")

Shape.Radius = 55
print(getrenderproperty(Shape, "Radius")) --> 55
print(getrenderproperty(Shape, "Visible")) --> false

Shape:Destroy()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Drawing` | An object from `Drawing.new` |
| `Property` | `string` | The name of the property, such as `"Radius"` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | `any` | The current value of the property |

## Behavior

- The result is the value of this moment. It has the type that [Drawing.new](Drawing.new.md) lists for the property.
- `TextBounds` and `__OBJECT_EXISTS` work too.
- An unknown name gives nil in Real and an error in Lynx. Both are correct.
- A destroyed object gives an error in Athena, nil in Real and the old value in Lynx.

## Errors

| When | What happens |
| --- | --- |
| `Object` is nil | An error |
| `Property` is unknown | nil or an error |
| `Object` is destroyed | An error, nil or the old value |

## How to build it

1. Check that argument 1 is a drawing object, then call the C function that `__index` uses.
2. Look the name up in the table of the class. `Size` is a number on a Text and a `Vector2` on a Square.
3. Push `Vector2` and `Color3` with the constructors of Roblox, so `typeof` and `==` work.

Common mistakes:

- A second list of properties only for this function. It soon misses one.
- A result from a cache, which is old after the next write.

> [!NOTE]
> A script cannot see a drawing. So these checks count only with `Prompt = true`, after you read a number on the screen, see [Drawing.new](Drawing.new.md).

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getrenderproperty"}}
```

**Core checks (9)**

<details>
<summary>reads the current value</summary>

**Expected:** Radius of a Circle gives 55, and gives 21 after the script writes 21

**How to fix:** Read the live state of the object on each call. A copy from the first call goes out of date

</details>
<details>
<summary>reads each property of a Line</summary>

**Expected:** From, To and Thickness and the shared properties of a Line are the same as with a normal read

**How to fix:** Send the name to the same C function as \_\_index. Raw memory instead of a typed push gives a number for From

</details>
<details>
<summary>reads each property of a Text</summary>

**Expected:** Text, Font, Size, Position, Center, Outline and OutlineColor and the shared properties of a Text are the same as with a normal read

**How to fix:** Push each value with its own type: lua\_pushlstring for Text, lua\_pushboolean for Center and a Color3 for OutlineColor

</details>
<details>
<summary>reads each property of an Image</summary>

**Expected:** Size, Position and Rounding and the shared properties of an Image are the same as with a normal read

**How to fix:** Push Size as a Vector2 of the drawn size. Do not give the pixel size of the texture

</details>
<details>
<summary>reads each property of a Circle</summary>

**Expected:** NumSides, Radius, Position, Thickness and Filled and the shared properties of a Circle are the same as with a normal read

**How to fix:** Add NumSides and Radius to the property table that the getter uses, not only to the setter

</details>
<details>
<summary>reads each property of a Square</summary>

**Expected:** Size, Position, Thickness and Filled and the shared properties of a Square are the same as with a normal read

**How to fix:** Push Size as a Vector2 here. The getter of a Text pushes a number for the same name, so choose by the class of the object first

</details>
<details>
<summary>reads each property of a Quad</summary>

**Expected:** PointA to PointD, Thickness and Filled and the shared properties of a Quad are the same as with a normal read

**How to fix:** Look up all four points by their full name. A lookup by a prefix such as Point gives PointA each time

</details>
<details>
<summary>reads each property of a Triangle</summary>

**Expected:** PointA to PointC, Thickness and Filled and the shared properties of a Triangle are the same as with a normal read

**How to fix:** Read the points at the offsets of the Triangle class. The offsets of a Quad give Thickness or Filled from the wrong place

</details>
<details>
<summary>you can see the shapes</summary>

**Expected:** you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it

**How to fix:** Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list

</details>

**Edge cases (5)**

<details>
<summary>reads TextBounds</summary>

**Expected:** TextBounds gives the same Vector2 as Text.TextBounds

**How to fix:** Compute read-only properties in the shared getter, so that TextBounds works in \_\_index and in getrenderproperty

</details>
<details>
<summary>reads __OBJECT_EXISTS</summary>

**Expected:** \_\_OBJECT\_EXISTS gives true for a live object

**How to fix:** Handle \_\_OBJECT\_EXISTS in the shared getter. A special case that is only in \_\_index is missing here

</details>
<details>
<summary>an unknown property gives no value</summary>

**Expected:** a name that a Line does not have gives nil or an error, also after a script writes to that name

**How to fix:** Use the same property table as \_\_index. Return nil or raise an error for a name that is not in it, and never the last value on the stack

</details>
<details>
<summary>a destroyed object is safe to read</summary>

**Expected:** each property of a destroyed object gives an error, nil or a value of its own type, and never a value of a new object

**How to fix:** Check the destroyed mark here too. A getter that takes the pointer from the userdata and skips \_\_index reads freed memory

</details>
<details>
<summary>nil as the object raises an error</summary>

**Expected:** getrenderproperty(nil, "Visible") raises an error

**How to fix:** Check the first argument before you use its pointer. A null pointer read crashes Roblox, and a silent nil hides the mistake of the script

</details>
<!-- checks:end -->

## See also

- [setrenderproperty](setrenderproperty.md): writes a property
- [Drawing.new](Drawing.new.md): all properties and types
