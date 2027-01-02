# mouse2press

Presses the right mouse button and holds it down. In most games, this turns the camera while the cursor moves.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mouse2press(): ()
```

## Example

```luau
if isrbxactive() then
    mouse2press()
    mousemoverel(200, 0) -- turns the camera
    task.wait(0.2)
    mouse2release()
end
```

## Behavior

- `InputBegan` fires with `Enum.UserInputType.MouseButton2`.
- `UserInputService:IsMouseButtonPressed` is `true` for the button until you call `mouse2release`.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- Synapse V3 and Lynx also accept a position, as `X` and `Y`. Others ignore it, so move the cursor first.

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"mouse2press"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (3)**

<details>
<summary>presses the right mouse button</summary>

**Expected:** UserInputService.InputBegan fires for the right mouse button

**How to fix:** Send MOUSEEVENTF\_RIGHTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process

</details>
<details>
<summary>keeps the right mouse button down</summary>

**Expected:** Roblox sees the right mouse button as down, and InputEnded does not fire before mouse2release

**How to fix:** Send only the down event. If InputBegan fires but the state stays up, the function calls the InputBegan connections directly. Send real input to the window

</details>
<details>
<summary>a game script gets the clicks</summary>

**Expected:** a script of the lobby gets a random order of clicks exactly like it was sent

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (2)**

<details>
<summary>presses only the right mouse button</summary>

**Expected:** mouse2press gives no press of another mouse button

**How to fix:** Use MOUSEEVENTF\_RIGHTDOWN and MOUSEEVENTF\_RIGHTUP, not the LEFT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM\_SWAPBUTTON with GetSystemMetrics

</details>
<details>
<summary>reaches the interface under the cursor</summary>

**Expected:** a button of the interface under the cursor fires MouseButton2Down

**How to fix:** Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons

</details>
<!-- checks:end -->

## See also

- [mouse2release](mouse2release.md): lets the button go
- [mouse2click](mouse2click.md): presses and releases
- [mouse1press](mouse1press.md): holds the other button down
