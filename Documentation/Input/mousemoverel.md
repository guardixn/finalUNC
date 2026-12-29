# mousemoverel

Moves the cursor by an offset from its current position. In a game with a locked mouse, this turns the camera.

**Standard** | Input

## Syntax

```luau
mousemoverel(X: number, Y: number): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `X` | `number` | Pixels to the right, or to the left when negative |
| `Y` | `number` | Pixels down, or up when negative |

## Returns

Nothing.

## Behavior

- A positive X goes right, a positive Y goes down.
- The distance is not always exact, because Windows adds the pointer speed and the acceleration of the user.
- `mousemoverel(0, 0)` does nothing.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.

## Errors

Not defined.

## Example

```luau
if isrbxactive() then
    for _ = 1, 20 do
        mousemoverel(10, 0) -- a smooth turn to the right
        task.wait()
    end
end
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| X moves right and left | Core | a positive X moves the cursor to the right, and a negative X moves it to the left | Put argument 1 in dx of MOUSEINPUT as a signed number and use only the MOUSEEVENTF_MOVE flag |
| Y moves down and up | Core | a positive Y moves the cursor down, and a negative Y moves it up | Put argument 2 in dy of MOUSEINPUT as a signed number. Positive is down on Windows, so do not change the sign |
| a larger offset moves farther | Strict | an offset of 40 moves the cursor farther than an offset of 10 | Send the full value of the argument. Do not limit it to one step and do not send only its sign |
| zero does not move the cursor | Strict | an offset of 0, 0 gives no movement and no error | Send the values as a relative movement. With MOUSEEVENTF_ABSOLUTE, 0, 0 is the top left corner of the screen |
| the start position does not matter | Strict | the same offset gives about the same movement from two different places | Do not use the MOUSEEVENTF_ABSOLUTE flag and do not pass the values to SetCursorPos directly. Add them to the result of GetCursorPos first |
<!-- checks:end -->

## See also

- [mousemoveabs](mousemoveabs.md): moves to a position
- [mouse2press](mouse2press.md): holds the right button for the camera
