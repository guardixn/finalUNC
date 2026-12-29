# mouse1press

Presses the left mouse button and holds it down. Use it to drag an object or to fire a tool for some time.

**Standard** | Input

## Syntax

```luau
mouse1press(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- `InputBegan` fires with `Enum.UserInputType.MouseButton1`.
- `UserInputService:IsMouseButtonPressed` is `true` for the button until you call `mouse1release`.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- Synapse V3 and Lynx also accept a position, as `X` and `Y`. Others ignore it, so move the cursor first.

## Errors

None.

## Example

```luau
if isrbxactive() then
    mousemoveabs(300, 300)
    mouse1press()
    mousemoverel(200, 0) -- drags to the right
    task.wait(0.2)
    mouse1release()
end
```

## Notes for executor developers

1. Check that the Roblox window has the focus.
2. Send only `MOUSEEVENTF_LEFTDOWN` with `SendInput`.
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
| presses the left mouse button | Core | UserInputService.InputBegan fires for the left mouse button | Send MOUSEEVENTF_LEFTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process |
| keeps the left mouse button down | Core | Roblox sees the left mouse button as down, and InputEnded does not fire before mouse1release | Send only the down event. If InputBegan fires but the state stays up, the function calls the InputBegan connections directly. Send real input to the window |
| a game script gets the clicks | Core | the server of the lobby gives a random order of clicks, and a game script gets exactly this order | Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing |
| presses only the left mouse button | Strict | mouse1press gives no press of another mouse button | Use MOUSEEVENTF_LEFTDOWN and MOUSEEVENTF_LEFTUP, not the RIGHT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM_SWAPBUTTON with GetSystemMetrics |
| reaches the interface under the cursor | Strict | a button of the interface under the cursor fires MouseButton1Down | Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons |
<!-- checks:end -->

## See also

- [mouse1release](mouse1release.md): lets the button go
- [mouse1click](mouse1click.md): presses and releases
- [mouse2press](mouse2press.md): holds the other button down
