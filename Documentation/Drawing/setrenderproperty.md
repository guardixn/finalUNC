# setrenderproperty

Writes one property of a drawing object by its name. It does the same as `Object[Property] = Value`.

**Standard** | [Drawing](../README.md#drawing) | Also named `set_render_property`

## Syntax

```luau
setrenderproperty(Object: Drawing, Property: string, Value: any): ()
```

## Example

```luau
local Shape = Drawing.new("Square")

for Name, Value in {Size = Vector2.new(64, 32), Filled = true} do
    setrenderproperty(Shape, Name, Value)
end

print(Shape.Size, Shape.Filled) --> 64, 32 true
Shape:Destroy()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Drawing` | An object from `Drawing.new` |
| `Property` | `string` | The name of the property |
| `Value` | `any` | The new value, with the type of the property |

## Behavior

- Only the given object changes, and the next frame shows the new value.
- `TextBounds` and `__OBJECT_EXISTS` never change through this function.
- A value of the wrong type, an unknown name and a destroyed object give an error in some executors and are ignored in others. The object keeps its old values in both cases.

## Errors

| When | What happens |
| --- | --- |
| `Object` is nil | An error |
| `Value` has the wrong type, or the property is read-only | An error, or nothing changes |
| `Object` is destroyed | An error, or nothing happens |

## How to build it

1. Check that argument 1 is a drawing object that still lives.
2. Call the C function that `__newindex` uses. In both functions the name is at stack index 2 and the value at index 3.
3. Return 0 results.

Common mistakes:

- `rawset` on the handle. The script reads the new value, but the renderer still draws the old one.
- No check of the type. The renderer then reads a string pointer as a number.

> [!NOTE]
> A script cannot see a drawing. So these checks count only with `Prompt = true`, after you read a number on the screen, see [Drawing.new](Drawing.new.md).

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setrenderproperty"}}
```

**Core checks (9)**

<details>
<summary>writes each property of a Line</summary>

**Expected:** From, To and Thickness and the shared properties of a Line give back what was written

**How to fix:** Send the name and the value to the same C function as \_\_newindex. Do not write to a second table that the renderer never reads

</details>
<details>
<summary>writes each property of a Text</summary>

**Expected:** Text, Font, Size, Position, Center, Outline and OutlineColor and the shared properties of a Text give back what was written

**How to fix:** Choose the reader by the property: luaL\_checklstring for Text, luaL\_checknumber for Font and Size, luaL\_checkboolean for Center and Outline

</details>
<details>
<summary>writes each property of an Image</summary>

**Expected:** Size, Position and Rounding and the shared properties of an Image give back what was written

**How to fix:** Read Size and Position as Vector2. A setter that supports only Data leaves the picture at size 0

</details>
<details>
<summary>writes each property of a Circle</summary>

**Expected:** NumSides, Radius, Position, Thickness and Filled and the shared properties of a Circle give back what was written

**How to fix:** Read NumSides and Radius as numbers and Filled as a boolean. lua\_toboolean on the wrong stack index makes Filled always true

</details>
<details>
<summary>writes each property of a Square</summary>

**Expected:** Size, Position, Thickness and Filled and the shared properties of a Square give back what was written

**How to fix:** Read Size as a Vector2 for a Square. Do not share the number reader that Size of a Text uses

</details>
<details>
<summary>writes each property of a Quad</summary>

**Expected:** PointA to PointD, Thickness and Filled and the shared properties of a Quad give back what was written

**How to fix:** Write each point to its own field. Check the index of the value on the stack, which is 3 here and not 2

</details>
<details>
<summary>writes each property of a Triangle</summary>

**Expected:** PointA to PointC, Thickness and Filled and the shared properties of a Triangle give back what was written

**How to fix:** Write each point to its own field, and use the offsets of the Triangle class

</details>
<details>
<summary>changes only the given object</summary>

**Expected:** a write to Thickness of one Line leaves Thickness of another Line at 9

**How to fix:** Take the state from the userdata in argument 1. A pointer to the last created object changes the wrong shape

</details>
<details>
<summary>you can see the shapes</summary>

**Expected:** you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it

**How to fix:** Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list

</details>

**Edge cases (6)**

<details>
<summary>the renderer sees the new value</summary>

**Expected:** TextBounds becomes wider after setrenderproperty writes a longer Text

**How to fix:** Write to the native state that the renderer and TextBounds use. rawset on the handle changes only what the script reads back

</details>
<details>
<summary>read-only properties do not change</summary>

**Expected:** a write to TextBounds or \_\_OBJECT\_EXISTS raises an error or does nothing, and the old value stays

**How to fix:** Use the same read-only list as \_\_newindex. A direct write to \_\_OBJECT\_EXISTS makes a live shape that no script can remove

</details>
<details>
<summary>values of the wrong type do not get in</summary>

**Expected:** a table, a text or a CFrame in the wrong property raises an error or does nothing. This is true for each property of each type

**How to fix:** Run the same type check as \_\_newindex before the write. Without it, the renderer reads a string pointer as a number

</details>
<details>
<summary>a destroyed object is safe to write</summary>

**Expected:** a write to a destroyed Line raises an error or does nothing, and 50 newer Lines keep their Thickness

**How to fix:** Check the destroyed mark before the write. The memory of the old Line can belong to a new shape

</details>
<details>
<summary>nil as the object raises an error</summary>

**Expected:** setrenderproperty(nil, "Visible", false) raises an error

**How to fix:** Check the first argument before you use its pointer. A null pointer write crashes Roblox

</details>
<details>
<summary>returns nothing</summary>

**Expected:** the call gives no value back

**How to fix:** Return 0 from the C function. A higher number gives the script the arguments that are still on the stack

</details>
<!-- checks:end -->

## See also

- [getrenderproperty](getrenderproperty.md): reads a property
- [Drawing.new](Drawing.new.md): all properties and types
