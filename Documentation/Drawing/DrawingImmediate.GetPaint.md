# DrawingImmediate.GetPaint

Gives a signal that fires in each drawn frame. Inside a connected function, the other `DrawingImmediate` functions draw shapes for this one frame. It suits overlays that change all the time, because there are no objects to create, move or destroy.

**Optional** | [Drawing](../README.md#drawing)

## Syntax

```luau
DrawingImmediate.GetPaint(ZIndex: number?): RBXScriptSignal
```

## Example

```luau
local Center = Vector2.new(200, 200)
local White = Color3.new(1, 1, 1)
local Frames = 0

local Connection = DrawingImmediate.GetPaint(1):Connect(function()
    Frames += 1
    DrawingImmediate.Circle(Center, 80, White, 1, 64, 2)
    DrawingImmediate.Text(Center, Drawing.Fonts.UI, 18, White, 1, `frame {Frames}`, true)
end)

task.wait(3)
Connection:Disconnect()
print(Frames > 0) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `ZIndex` | `number?` | The layer. Some executors need it, so always give a number. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Paint` | `RBXScriptSignal` | A signal with `Connect`. It can be a signal type of the executor. The connected function gets no arguments. |

## Behavior

- A shape disappears when your function does not draw it again.
- `Disconnect` stops the function.
- A lower `ZIndex` is drawn first, so a higher one is on top.
- The draw functions work only while a connected function runs. Do not wait in it, and do not call them from `RenderStepped`.
- There are no frames while Roblox is minimized.

### Draw functions

`Opacity` is 1 for an opaque shape and 0 for an invisible one.

| Function | Arguments |
| --- | --- |
| `Line` | From, To, Color, Opacity, Thickness |
| `Circle` | Center, Radius, Color, Opacity, NumSides, Thickness |
| `FilledCircle` | Center, Radius, Color, NumSides, Opacity |
| `Triangle` | A, B, C, Color, Opacity, Thickness |
| `FilledTriangle` | A, B, C, Color, Opacity |
| `Rectangle` | Position, Size, Color, Opacity, Rounding, Thickness |
| `FilledRectangle` | Position, Size, Color, Opacity, Rounding |
| `Quad` | A, B, C, D, Color, Opacity, Thickness |
| `FilledQuad` | A, B, C, D, Color, Opacity |
| `Text` | Position, Font, FontSize, Color, Opacity, Text, Center |
| `OutlinedText` | Position, Font, FontSize, Color, Opacity, OutlineColor, OutlineOpacity, Text, Center |

> [!WARNING]
> Volt documents `FilledCircle` with Opacity before NumSides. Synapse V3, Potassium and Lynx have NumSides first. finalUNC accepts both orders.

## Errors

| When | What happens |
| --- | --- |
| A draw function is called outside of a connected function | An error in most executors |
| A draw function gets a wrong argument | An error, which ends your function for this frame |

## How to build it

1. Keep one signal for each `ZIndex`, sorted by the number.
2. In each frame, set the current draw list, fire the signals in order, and clear the draw list.
3. If you render on another thread, record the calls in a list and draw this list there.
4. Raise a Luau error when a draw function runs without a draw list. A null pointer here closes the game.
5. Catch an error in one connected function, so the others still run.

Common mistakes:

- All layers share one signal. The functions then run in the order of `Connect`.
- `Rectangle` treats `Size` as the second corner.

> [!NOTE]
> With `Prompt = true`, you read a number on the screen that `Line`, `FilledRectangle`, `FilledTriangle` and `FilledQuad` form. Without your answer, the function has no result, because a script cannot see a shape.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"DrawingImmediate.GetPaint"}}
```

**Core checks (4)**

<details>
<summary>runs the function in each frame</summary>

**Expected:** a connected function runs at least 3 times within 3 seconds, and at least 3 more times in the next 10 frames

**How to fix:** Fire the signal from the render step of each frame, for as long as the connection exists. One fire after Connect draws for one frame only

</details>
<details>
<summary>Disconnect stops the function</summary>

**Expected:** the function does not run in later frames after Disconnect

**How to fix:** Remove the function from the paint list in Disconnect. If it stays, the shape never leaves the screen

</details>
<details>
<summary>you can see the shapes</summary>

**Expected:** you read a number that Line, FilledRectangle, FilledTriangle and FilledQuad form. No shape of a lower layer and no shape of a disconnected function covers it

**How to fix:** Draw the shapes of all layers after the frame of the game, the lowest ZIndex first, and forget them when the frame ends

</details>
<details>
<summary>Line draws inside the function</summary>

**Expected:** DrawingImmediate.Line(From, To, Color, Opacity, Thickness) raises no error in a paint function

**How to fix:** Set the current draw list before you fire the signal, so that Line finds it. Take Color before Opacity

</details>

**Edge cases (11)**

<details>
<summary>a lower layer runs first</summary>

**Expected:** three functions are connected to layers in mixed order. In each frame the function of the lowest layer runs first, so the highest layer is on top

**How to fix:** Keep one signal for each ZIndex and fire them in rising order. A single signal runs the functions in the order of Connect

</details>
<details>
<summary>Circle draws inside the function</summary>

**Expected:** DrawingImmediate.Circle(Center, Radius, Color, Opacity, NumSides, Thickness) raises no error in a paint function

**How to fix:** Take NumSides after Opacity and pass it to AddCircle as num\_segments

</details>
<details>
<summary>FilledCircle draws inside the function</summary>

**Expected:** DrawingImmediate.FilledCircle(Center, Radius, Color, then Opacity and NumSides in one of the two orders) raises no error in a paint function

**How to fix:** Take five arguments. This function has no Thickness, so do not share the argument reader of Circle

</details>
<details>
<summary>Triangle draws inside the function</summary>

**Expected:** DrawingImmediate.Triangle(A, B, C, Color, Opacity, Thickness) raises no error in a paint function

**How to fix:** Read three points, then Color, Opacity and Thickness, and call AddTriangle

</details>
<details>
<summary>FilledTriangle draws inside the function</summary>

**Expected:** DrawingImmediate.FilledTriangle(A, B, C, Color, Opacity) raises no error in a paint function

**How to fix:** Do not ask for a sixth argument. A filled triangle has no Thickness

</details>
<details>
<summary>Rectangle draws inside the function</summary>

**Expected:** DrawingImmediate.Rectangle(Position, Size, Color, Opacity, Rounding, Thickness) raises no error in a paint function

**How to fix:** Add Size to Position before AddRect, because ImGui takes two corners. Rounding comes before Thickness

</details>
<details>
<summary>FilledRectangle draws inside the function</summary>

**Expected:** DrawingImmediate.FilledRectangle(Position, Size, Color, Opacity, Rounding) raises no error in a paint function

**How to fix:** Accept a Rounding of 0 and call AddRectFilled with Position and Position + Size

</details>
<details>
<summary>Quad draws inside the function</summary>

**Expected:** DrawingImmediate.Quad(A, B, C, D, Color, Opacity, Thickness) raises no error in a paint function

**How to fix:** Read four points before Color, and join them in this order with AddQuad

</details>
<details>
<summary>FilledQuad draws inside the function</summary>

**Expected:** DrawingImmediate.FilledQuad(A, B, C, D, Color, Opacity) raises no error in a paint function

**How to fix:** Call AddQuadFilled. If you use two triangles, they are A, B, C and A, C, D

</details>
<details>
<summary>Text draws inside the function</summary>

**Expected:** DrawingImmediate.Text(Position, Font, FontSize, Color, Opacity, Text, Center) raises no error in a paint function

**How to fix:** Take a number or a font object as argument 2, and the text as argument 6

</details>
<details>
<summary>OutlinedText draws inside the function</summary>

**Expected:** DrawingImmediate.OutlinedText(Position, Font, FontSize, Color, Opacity, OutlineColor, OutlineOpacity, Text, Center) raises no error in a paint function

**How to fix:** Read OutlineColor and OutlineOpacity before the text. Draw the outline first and the text on top

</details>
<!-- checks:end -->

## See also

- [Drawing.new](Drawing.new.md): objects that stay until you destroy them
- [Drawing.Fonts](Drawing.Fonts.md): the numbers for the font argument
- [DrawFont.Register](DrawFont.Register.md): a font of your own
