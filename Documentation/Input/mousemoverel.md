# mousemoverel

Moves the cursor by an offset from its current position. In a game with a locked mouse, this turns the camera.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mousemoverel(X: number, Y: number): ()
```

## Example

```luau
if isrbxactive() then
    for _ = 1, 20 do
        mousemoverel(10, 0) -- a smooth turn to the right
        task.wait()
    end
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `X` | `number` | Pixels to the right, or to the left when negative |
| `Y` | `number` | Pixels down, or up when negative |

## Behavior

- A positive X goes right, a positive Y goes down.
- The distance is not always exact, because Windows adds the pointer speed and the acceleration of the user.
- `mousemoverel(0, 0)` does nothing.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.

## How to build it

1. Read both arguments as signed numbers and turn them into whole numbers.
2. Put them into `dx` and `dy` of `MOUSEINPUT`.
3. Send the event with only the flag `MOUSEEVENTF_MOVE`.

Common mistakes:

- The sign of Y is changed. Windows and Roblox both count downward.
- An unsigned type is used, so negative offsets jump to the edge.
- `SetCursorPos` moves the exact distance, but a locked camera ignores it.

> [!NOTE]
> The checks compare only directions and which movement is longer. finalUNC puts the cursor back to its first position.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"mousemoverel"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (2)**

<details>
<summary>X moves right and left</summary>

**Expected:** a positive X moves the cursor to the right, and a negative X moves it to the left

**How to fix:** Put argument 1 in dx of MOUSEINPUT as a signed number and use only the MOUSEEVENTF\_MOVE flag

</details>
<details>
<summary>Y moves down and up</summary>

**Expected:** a positive Y moves the cursor down, and a negative Y moves it up

**How to fix:** Put argument 2 in dy of MOUSEINPUT as a signed number. Positive is down on Windows, so do not change the sign

</details>

**Edge cases (4)**

<details>
<summary>moves on both axes in one call</summary>

**Expected:** an offset of -80, -60 moves the cursor left and up, in the same proportion

**How to fix:** Put argument 1 in dx and argument 2 in dy of the same MOUSEINPUT. Do not send only one of the two axes

</details>
<details>
<summary>a larger offset moves farther</summary>

**Expected:** an offset of 40 moves the cursor farther than an offset of 10

**How to fix:** Send the full value of the argument. Do not limit it to one step and do not send only its sign

</details>
<details>
<summary>zero does not move the cursor</summary>

**Expected:** an offset of 0, 0 gives no movement and no error

**How to fix:** Send the values as a relative movement. With MOUSEEVENTF\_ABSOLUTE, 0, 0 is the top left corner of the screen

</details>
<details>
<summary>the start position does not matter</summary>

**Expected:** the same offset gives about the same movement from two different places

**How to fix:** Do not use the MOUSEEVENTF\_ABSOLUTE flag and do not pass the values to SetCursorPos directly. Add them to the result of GetCursorPos first

</details>
<!-- checks:end -->

## See also

- [mousemoveabs](mousemoveabs.md): moves to a position
- [mouse2press](mouse2press.md): holds the right button for the camera
