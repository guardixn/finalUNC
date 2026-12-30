# Drawing.new

Creates a line, a shape, a text or an image that the executor draws over the game. Scripts use it for overlays, such as boxes around players, because the game cannot find these objects with `GetDescendants`.

**Standard** | [Drawing](../README.md#drawing) | Also named `createrenderobj`, `createrenderobject`

## Syntax

```luau
Drawing.new(Type: string): Drawing
```

## Example

```luau
local Label = Drawing.new("Text")

Label.Text = "Hello"
Label.Size = 24
Label.Position = Vector2.new(100, 100)
Label.Color = Color3.new(1, 1, 1)
Label.Transparency = 0.5
Label.Visible = true

print(Label.Text, Label.__OBJECT_EXISTS) --> Hello true
task.wait(3)

Label:Destroy()
print(Label.__OBJECT_EXISTS) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Type` | `string` | `"Line"`, `"Text"`, `"Image"`, `"Circle"`, `"Square"`, `"Quad"` or `"Triangle"`. The names are case-sensitive. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Drawing` | The new object. Its `typeof` differs between executors, so test it with `isrenderobj`. |

## Behavior

- A new object is hidden. Set its properties, then set `Visible` to `true`.
- The object is not an Instance, and a library of Frames in a ScreenGui is not a Drawing library. The object has no parent, and it stays on the screen until you destroy it, even when your script has ended.
- Each write is visible in the next frame. You can read each property back at any time.
- After `Destroy`, `__OBJECT_EXISTS` is `false` and never becomes `true` again. Other properties give an error, nil or the old value.
- A read-only property ignores a write or raises an error. A value of the wrong type does the same.

### Properties of every type

| Property | Type | Start value | Description |
| --- | --- | --- | --- |
| `Visible` | `boolean` | `false` | Whether the object is drawn |
| `ZIndex` | `number` | 0 or 1 | A whole number. A higher one is drawn on top. |
| `Transparency` | `number` | 1 in most executors | From 0 to 1, see the warning below |
| `Color` | `Color3` | black or white | An `Image` does not have it in every executor |
| `__OBJECT_EXISTS` | `boolean` | `true` | Read-only |
| `Destroy()` | method | | Removes the object. `Remove()` does the same where it exists. |

> [!WARNING]
> `Transparency` has two meanings. sUNC defines 0 as opaque and 1 as invisible, like Roblox. UNC, Synapse X, Potassium and Lynx use the opposite. A script cannot find out which one it has. At 0.5 both look the same.

### Properties of one type

Points start at 0, 0. `Center` and `Outline` start as `false`, `OutlineColor` starts as black, and `Rounding` starts as 0. All other start values differ, so set them yourself.

| Type | Property | Type of the value | Description |
| --- | --- | --- | --- |
| Line | `From`, `To` | `Vector2` | The two ends |
| | `Thickness` | `number` | In pixels |
| Text | `Text` | `string` | UTF-8 text |
| | `Font` | `number` | A value of `Drawing.Fonts`. Some executors also take a `DrawFont`. |
| | `Size` | `number` | The height of the letters |
| | `Position` | `Vector2` | The top left corner |
| | `Center` | `boolean` | Centers the text horizontally on `Position` |
| | `Outline`, `OutlineColor` | `boolean`, `Color3` | A thin border around each letter |
| | `TextBounds` | `Vector2` | Read-only. The width and height of the text. It depends on the width of each letter, not only on their number. |
| Image | `Data` | `string` | The bytes of a PNG or JPG file. A path or a URL does not work. |
| | `Size`, `Position` | `Vector2` | The rectangle on the screen |
| | `Rounding` | `number` | The radius of the corners |
| Circle | `Position` | `Vector2` | The center |
| | `Radius`, `NumSides` | `number` | More sides make a smoother circle |
| Square | `Size`, `Position` | `Vector2` | Any rectangle, from its top left corner |
| Quad | `PointA` to `PointD` | `Vector2` | Four corners, joined in this order |
| Triangle | `PointA` to `PointC` | `Vector2` | Three corners |
| All closed shapes | `Filled` | `boolean` | Fills the shape |
| | `Thickness` | `number` | The width of the border while `Filled` is `false` |

Volt and Lynx add second names: `Centered` for `Center` and `Outlined` for `Outline`. Both also have `Loaded` on an `Image`, which tells whether the picture is ready.

## Errors

| When | What happens |
| --- | --- |
| `Type` is missing or is not one of the seven names | An error |
| A property gets a value of the wrong type | An error, or the write is ignored |
| A script writes `TextBounds` or `__OBJECT_EXISTS` | An error, or the write is ignored |
| The object is destroyed | A read or write gives an error or does nothing. `__OBJECT_EXISTS` can always be read. |

## How to build it

1. Allocate one state for each call. Give the script a userdata that holds an id, not the address of an element in a `std::vector`.
2. Describe each class in one table with the name, the type, the offset and a read-only mark. Use it for `__index`, `__newindex`, `getrenderproperty` and `setrenderproperty`, so all four always agree.
3. In `__index`, answer the methods and `__OBJECT_EXISTS` first. Then check the destroyed mark, and only then read the state.
4. In `__newindex`, check the type before you store the value. Read `Text` and `Data` with `luaL_checklstring`, because a PNG file has a zero byte at position 9.
5. Copy the visible states once for each frame while you hold the lock, and draw from the copy.
6. Support both `Object:Destroy()` and `Object.Destroy(Object)`. The first form uses `__namecall`, the second uses `__index`.

Common mistakes:

- Slots are used again without a generation counter, so an old handle controls a new shape.
- The lock stays closed while the frame is drawn. Scripts write in `RenderStepped`, and then each write waits for the renderer.
- `TextBounds` is measured only once. Measure again after a change of `Text`, `Size` or `Font`.
- `TextBounds` is the number of letters times a fixed width, so `WWW` and `iii` have the same size.

> [!NOTE]
> No script can read the pixels of the overlay, and a table without a renderer can keep the same properties. So the Drawing functions have a result only with `Prompt = true`. You read a number on the screen, and each of its seven digits is made with another type. One correct answer counts for all functions that work with `Drawing.new`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Drawing.new"}}
```

**Core checks (14)**

<details>
<summary>makes each of the seven types</summary>

**Expected:** Line, Text, Image, Circle, Square, Quad and Triangle each give an object whose \_\_OBJECT\_EXISTS is true, also after a call with an unknown name

**How to fix:** Map each of the seven names to a class. Return a userdata whose \_\_index answers \_\_OBJECT\_EXISTS from the state of the object

</details>
<details>
<summary>new objects start hidden</summary>

**Expected:** Visible is false on a new object of each type

**How to fix:** Set Visible to false in the constructor of the shared state. A visible start shows a shape before the script gives it a position

</details>
<details>
<summary>makes no Roblox object</summary>

**Expected:** Stats.InstanceCount stays the same while the script makes 100 visible squares

**How to fix:** Draw over the finished frame, for example in a hook of the Present function of the swap chain. A library that makes a Frame in a ScreenGui for each shape is not a Drawing library, and the game can find its objects

</details>
<details>
<summary>a Line keeps its properties</summary>

**Expected:** From, To, Thickness, ZIndex, Transparency, Color and Visible of a Line give back what was written

**How to fix:** Give the Line class a table of {name, type, offset} and use it in \_\_index and \_\_newindex. A wrong offset makes From and To share one field

</details>
<details>
<summary>a Text keeps its properties</summary>

**Expected:** Text, Font, Size, Position, Center, Outline, OutlineColor and the shared properties of a Text give back what was written

**How to fix:** Size of a Text is a number, not a Vector2. Keep Outline and OutlineColor as two fields, and store Font as the number that you received

</details>
<details>
<summary>an Image keeps its properties</summary>

**Expected:** Size, Position, Rounding, ZIndex, Transparency and Visible of an Image give back what was written

**How to fix:** Keep Size as the value that the script wrote. Do not replace it with the size of the decoded texture, and add a Rounding field

</details>
<details>
<summary>a Circle keeps its properties</summary>

**Expected:** NumSides, Radius, Position, Thickness, Filled and the shared properties of a Circle give back what was written

**How to fix:** Store the center in Position and do not subtract the Radius before you store it. Keep NumSides even if the renderer picks its own segment count

</details>
<details>
<summary>a Square keeps its properties</summary>

**Expected:** Size, Position, Thickness, Filled and the shared properties of a Square give back what was written

**How to fix:** Store Position and Size as they are. If you store two corners, a later write to Position also changes the Size that you give back

</details>
<details>
<summary>a Quad keeps its properties</summary>

**Expected:** PointA, PointB, PointC, PointD, Thickness, Filled and the shared properties of a Quad give back what was written

**How to fix:** Use four separate Vector2 fields. Do not sort the points for the renderer inside the state that \_\_index reads

</details>
<details>
<summary>a Triangle keeps its properties</summary>

**Expected:** PointA, PointB, PointC, Thickness, Filled and the shared properties of a Triangle give back what was written

**How to fix:** Use three separate Vector2 fields. Do not reorder the points in the stored state to get a winding order

</details>
<details>
<summary>each call makes an independent object</summary>

**Expected:** a write to one Line does not change another Line, and Destroy on one keeps the other alive

**How to fix:** Allocate one state block for each call and keep its pointer in the userdata. Static fields or a shared table make all shapes move together

</details>
<details>
<summary>Destroy ends the object</summary>

**Expected:** \_\_OBJECT\_EXISTS of each type becomes false after Destroy, and the read raises no error

**How to fix:** In Destroy, take the state out of the render list and mark it as destroyed. Answer \_\_OBJECT\_EXISTS in \_\_index before you look up the state

</details>
<details>
<summary>TextBounds gives the size of a Text</summary>

**Expected:** TextBounds is a Vector2 with a width and a height above 0 when the Text is not empty

**How to fix:** Measure the text with the real font, for example ImFont::CalcTextSizeA, and return X and Y as a Vector2

</details>
<details>
<summary>you can see the shapes</summary>

**Expected:** you read a number that the seven types of Drawing.new form. No destroyed shape, no hidden shape and no shape with a lower ZIndex covers it

**How to fix:** Draw each object of the list in each frame, in the order of ZIndex, and skip it when Visible is false. Destroy must take the object out of this list

</details>

**Edge cases (24)**

<details>
<summary>start values have the documented type</summary>

**Expected:** each property has a value of its own type before the script writes it, for example a Vector2 in From of a new Line

**How to fix:** Fill each field in the constructor. A nil start value breaks code such as Line.From + Offset

</details>
<details>
<summary>points and switches start at zero</summary>

**Expected:** each point is 0, 0 and Rounding is 0. Center and Outline are false, and OutlineColor is black

**How to fix:** Set these fields in the constructor. Memory that is not set gives a shape with random points as soon as it is visible

</details>
<details>
<summary>Destroy also works as a plain call</summary>

**Expected:** Object.Destroy(Object) does the same as Object:Destroy()

**How to fix:** Return the method from \_\_index too. A userdata that has only \_\_namecall answers the colon form but gives nil for Object.Destroy

</details>
<details>
<summary>Remove does the same as Destroy</summary>

**Expected:** if the object has a Remove method, \_\_OBJECT\_EXISTS is false after the call

**How to fix:** Point Remove and Destroy to the same C function. A Remove that only hides the shape leaks its state for the whole session

</details>
<details>
<summary>a destroyed object never comes back</summary>

**Expected:** an old handle stays dead after 50 new Lines are made, and a write through it changes none of them

**How to fix:** Do not use a slot number as the only identity. Add a generation counter to the slot and compare it with the counter in the handle

</details>
<details>
<summary>a read after Destroy is safe</summary>

**Expected:** each property of a destroyed object gives an error, nil or a value of its own type, and never a value of a new object

**How to fix:** Check the destroyed mark before you follow the pointer. Freed memory soon belongs to another shape, and the read gives its values

</details>
<details>
<summary>a second Destroy hits no other object</summary>

**Expected:** Destroy on a destroyed Line raises an error or does nothing, and 20 newer Lines stay alive

**How to fix:** Return from Destroy when the object has the destroyed mark. A second release of the same slot removes the shape that uses it now

</details>
<details>
<summary>an object lives longer than the thread that made it</summary>

**Expected:** a Line from a finished coroutine still exists in the next frame and keeps its values

**How to fix:** Do not store the lua\_State of the caller in the object. Keep the state in the module of the executor and use the lua\_State of each call

</details>
<details>
<summary>values of the wrong type do not get in</summary>

**Expected:** a table, a text or a CFrame in the wrong property raises an error or does nothing. This is true for each property of each type

**How to fix:** Check the type in \_\_newindex before you store the value: luaL\_checknumber, luaL\_checkboolean or a check for Vector2 and Color3

</details>
<details>
<summary>unknown properties do not exist</summary>

**Expected:** a property that no type has gives nil or an error, also after a write to it

**How to fix:** Look the name up in the property table of the class and refuse it when it is missing. A plain table keeps each typing mistake

</details>
<details>
<summary>Thickness keeps fractions</summary>

**Expected:** a Thickness of 2.5 is 2.5 when it is read

**How to fix:** Store Thickness as a float and read it with luaL\_checknumber. luaL\_checkinteger cuts it to 2

</details>
<details>
<summary>positions keep fractions and negative numbers</summary>

**Expected:** -1500.5 and 98765.25 come back from Position and from each point, because shapes often start outside of the screen

**How to fix:** Store each point as two floats. An integer loses the fraction, and an unsigned or a clamped value moves shapes back to the edge

</details>
<details>
<summary>ZIndex keeps negative numbers</summary>

**Expected:** a ZIndex of -5 and one of 100000 are the same when they are read

**How to fix:** Store ZIndex as a signed 32-bit integer. An unsigned field turns -5 into a very high layer, and 8 or 16 bits cut 100000

</details>
<details>
<summary>read-only properties do not change</summary>

**Expected:** a write to TextBounds or \_\_OBJECT\_EXISTS raises an error or does nothing, and the old value stays

**How to fix:** Mark TextBounds and \_\_OBJECT\_EXISTS as read-only in the property table and refuse them in \_\_newindex

</details>
<details>
<summary>TextBounds follows Text and Size</summary>

**Expected:** 20 letters are wider than one letter, and Size 48 is wider and higher than Size 16

**How to fix:** Measure again after each change of Text, Size or Font. A value that is measured once at creation puts every background box in the wrong place

</details>
<details>
<summary>TextBounds knows the width of each letter</summary>

**Expected:** WWWWWWWW is wider than iiiiiiii in at least one of the fonts UI, System and Plex

**How to fix:** Add the advance width of each glyph of the font. A width that comes only from the number of letters is wrong for each normal text

</details>
<details>
<summary>a Text keeps UTF-8 and long text</summary>

**Expected:** letters outside ASCII and a text of 10000 bytes come back without a change

**How to fix:** Store the text in a std::string with the length from luaL\_checklstring. A fixed char buffer cuts long text, and a code page conversion breaks UTF-8

</details>
<details>
<summary>an Image takes binary data</summary>

**Expected:** Data accepts a PNG file that contains zero bytes, and a readable Data gives all 75 bytes or an empty string

**How to fix:** Read the value with luaL\_checklstring and keep the length. strlen or lua\_tostring stops at the first zero byte, which is byte 9 of each PNG

</details>
<details>
<summary>Loaded tells when an Image is ready</summary>

**Expected:** if Loaded exists, it is false for a new Image and true after the script gives it a PNG file

**How to fix:** Decode Data with the image loader, make the texture on the render thread, then set Loaded to true. Wrong bytes leave it false

</details>
<details>
<summary>both names of a Text property agree</summary>

**Expected:** if Centered and Outlined exist, they always have the same value as Center and Outline

**How to fix:** Point both names to the same field. Two fields give two answers, and the renderer reads only one of them

</details>
<details>
<summary>a visible shape can change in each frame</summary>

**Expected:** a visible Line takes a new To in 10 RenderStepped events and gives it back each time

**How to fix:** Hold the lock of the shape list only for the copy of one frame. If the renderer holds it during RenderStepped, the write waits forever

</details>
<details>
<summary>1000 objects live at the same time</summary>

**Expected:** 1000 objects of mixed types each keep their own ZIndex. After Destroy on every second one, the other 500 still have theirs

**How to fix:** Use a list that grows and never move a state that a handle points to. A std::vector of states moves all of them when it grows

</details>
<details>
<summary>1000 objects are fast</summary>

**Expected:** 1000 calls of Drawing.new take less than 1 second. 10000 writes and 10000 reads also take less than 1 second, all in one frame

**How to fix:** Write to the state directly. Do not wait for the render thread in a write, do not search the list for the object, and do not upload in \_\_newindex

</details>
<details>
<summary>an unknown type raises an error</summary>

**Expected:** Drawing.new raises an error for a name that is not a type, for a userdata and for no name

**How to fix:** Read the name with luaL\_checkstring, compare it with your class names, and call luaL\_argerror when none matches. Do not return nil or a default shape

</details>
<!-- checks:end -->

## See also

- [Drawing.Fonts](Drawing.Fonts.md): the numbers for `Font`
- [getrenderproperty](getrenderproperty.md): reads a property by its name
- [setrenderproperty](setrenderproperty.md): writes a property by its name
- [cleardrawcache](cleardrawcache.md): destroys all objects at once
- [DrawingImmediate.GetPaint](DrawingImmediate.GetPaint.md): draws for one frame, with no objects
