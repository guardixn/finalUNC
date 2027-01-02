# mouse1press

Presses the left mouse button and holds it down. Use it to drag an object or to fire a tool for some time.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mouse1press(): ()
```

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

## Behavior

- `InputBegan` fires with `Enum.UserInputType.MouseButton1`.
- `UserInputService:IsMouseButtonPressed` is `true` for the button until you call `mouse1release`.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- Synapse V3 and Lynx also accept a position, as `X` and `Y`. Others ignore it, so move the cursor first.

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"mouse1press"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (3)**

<details>
<summary>presses the left mouse button</summary>

**Expected:** UserInputService.InputBegan fires for the left mouse button

**How to fix:** Send MOUSEEVENTF\_LEFTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process

</details>
<details>
<summary>keeps the left mouse button down</summary>

**Expected:** Roblox sees the left mouse button as down, and InputEnded does not fire before mouse1release

**How to fix:** Send only the down event. If InputBegan fires but the state stays up, the function calls the InputBegan connections directly. Send real input to the window

</details>
<details>
<summary>a game script gets the clicks</summary>

**Expected:** a script of the lobby gets a random order of clicks exactly like it was sent

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (2)**

<details>
<summary>presses only the left mouse button</summary>

**Expected:** mouse1press gives no press of another mouse button

**How to fix:** Use MOUSEEVENTF\_LEFTDOWN and MOUSEEVENTF\_LEFTUP, not the RIGHT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM\_SWAPBUTTON with GetSystemMetrics

</details>
<details>
<summary>reaches the interface under the cursor</summary>

**Expected:** a button of the interface under the cursor fires MouseButton1Down

**How to fix:** Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons

</details>
<!-- checks:end -->

## See also

- [mouse1release](mouse1release.md): lets the button go
- [mouse1click](mouse1click.md): presses and releases
- [mouse2press](mouse2press.md): holds the other button down
