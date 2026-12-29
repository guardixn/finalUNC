# setrenderproperty

Writes one property of a drawing object by its name. It does the same as `Object[Property] = Value`.

**Standard** | Drawing | Alias: `set_render_property`

## Syntax

```luau
setrenderproperty(Object: Drawing, Property: string, Value: any): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Drawing` | An object from `Drawing.new` |
| `Property` | `string` | The name of the property |
| `Value` | `any` | The new value, with the type of the property |

## Returns

Nothing.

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

## Example

```luau
local Shape = Drawing.new("Square")

for Name, Value in {Size = Vector2.new(64, 32), Filled = true} do
    setrenderproperty(Shape, Name, Value)
end

print(Shape.Size, Shape.Filled) --> 64, 32 true
Shape:Destroy()
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| writes each property of a Line | Core | From, To and Thickness and the shared properties of a Line give back what was written | Send the name and the value to the same C function as __newindex. Do not write to a second table that the renderer never reads |
| writes each property of a Text | Core | Text, Font, Size, Position, Center, Outline and OutlineColor and the shared properties of a Text give back what was written | Choose the reader by the property: luaL_checklstring for Text, luaL_checknumber for Font and Size, luaL_checkboolean for Center and Outline |
| writes each property of an Image | Core | Size, Position and Rounding and the shared properties of an Image give back what was written | Read Size and Position as Vector2. A setter that supports only Data leaves the picture at size 0 |
| writes each property of a Circle | Core | NumSides, Radius, Position, Thickness and Filled and the shared properties of a Circle give back what was written | Read NumSides and Radius as numbers and Filled as a boolean. lua_toboolean on the wrong stack index makes Filled always true |
| writes each property of a Square | Core | Size, Position, Thickness and Filled and the shared properties of a Square give back what was written | Read Size as a Vector2 for a Square. Do not share the number reader that Size of a Text uses |
| writes each property of a Quad | Core | PointA to PointD, Thickness and Filled and the shared properties of a Quad give back what was written | Write each point to its own field. Check the index of the value on the stack, which is 3 here and not 2 |
| writes each property of a Triangle | Core | PointA to PointC, Thickness and Filled and the shared properties of a Triangle give back what was written | Write each point to its own field, and use the offsets of the Triangle class |
| changes only the given object | Core | a write to Thickness of one Line leaves Thickness of another Line at 9 | Take the state from the userdata in argument 1. A pointer to the last created object changes the wrong shape |
| the renderer sees the new value | Strict | TextBounds becomes wider after setrenderproperty writes a longer Text | Write to the native state that the renderer and TextBounds use. rawset on the handle changes only what the script reads back |
| read-only properties do not change | Strict | a write to TextBounds or __OBJECT_EXISTS raises an error or does nothing, and the old value stays | Use the same read-only list as __newindex. A direct write to __OBJECT_EXISTS makes a live shape that no script can remove |
| values of the wrong type do not get in | Strict | a table, a text or a CFrame in the wrong property raises an error or does nothing. This is true for each property of each type | Run the same type check as __newindex before the write. Without it, the renderer reads a string pointer as a number |
| a destroyed object is safe to write | Strict | a write to a destroyed Line raises an error or does nothing, and 50 newer Lines keep their Thickness | Check the destroyed mark before the write. The memory of the old Line can belong to a new shape |
| nil as the object raises an error | Strict | setrenderproperty(nil, "Visible", false) raises an error | Check the first argument before you use its pointer. A null pointer write crashes Roblox |
| returns nothing | Strict | the call gives no value back | Return 0 from the C function. A higher number gives the script the arguments that are still on the stack |
| you can see the shapes | Core | you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it | Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list |
<!-- checks:end -->

## See also

- [getrenderproperty](getrenderproperty.md): reads a property
- [Drawing.new](Drawing.new.md): all properties and types
