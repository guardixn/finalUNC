# mouse2press

Presses the right mouse button and holds it down. In most games, this turns the camera while the cursor moves.

**Standard** | Input

## Syntax

```luau
mouse2press(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- `InputBegan` fires with `Enum.UserInputType.MouseButton2`.
- `UserInputService:IsMouseButtonPressed` is `true` for the button until you call `mouse2release`.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- Synapse V3 and Lynx also accept a position, as `X` and `Y`. Others ignore it, so move the cursor first.

## Errors

None.

## Example

```luau
if isrbxactive() then
    mouse2press()
    mousemoverel(200, 0) -- turns the camera
    task.wait(0.2)
    mouse2release()
end
```

## Notes for executor developers

1. Check that the Roblox window has the focus.
2. Send only `MOUSEEVENTF_RIGHTDOWN` with `SendInput`.
3. Remember the press, and release the button when the script stops.

Common mistakes:

- The UP event is sent too, so a script cannot drag.
- Roblox runs with higher rights than your process. Windows then drops the event, and `SendInput` does not report it. Send it from inside the Roblox process.

> [!NOTE]
> The click cannot hit the game. [mouse1click](mouse1click.md) explains how finalUNC protects it.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| presses the right mouse button | Core | UserInputService.InputBegan fires for the right mouse button | Send MOUSEEVENTF_RIGHTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process |
| keeps the right mouse button down | Core | Roblox sees the right mouse button as down, and InputEnded does not fire before mouse2release | Send only the down event. If InputBegan fires but the state stays up, the function calls the InputBegan connections directly. Send real input to the window |
| a game script gets the clicks | Core | the server of the lobby gives a random order of clicks, and a game script gets exactly this order | Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing |
| presses only the right mouse button | Strict | mouse2press gives no press of another mouse button | Use MOUSEEVENTF_RIGHTDOWN and MOUSEEVENTF_RIGHTUP, not the LEFT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM_SWAPBUTTON with GetSystemMetrics |
| reaches the interface under the cursor | Strict | a button of the interface under the cursor fires MouseButton2Down | Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons |
<!-- checks:end -->

## See also

- [mouse2release](mouse2release.md): lets the button go
- [mouse2click](mouse2click.md): presses and releases
- [mouse1press](mouse1press.md): holds the other button down
