# mouse1click

Clicks the left mouse button one time at the current position of the cursor. Scripts use it to press buttons of the interface and to use a tool.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mouse1click(): ()
```

## Example

```luau
if isrbxactive() then
    mousemoveabs(400, 300)
    task.wait(0.1)
    mouse1click()
end
```

## Behavior

- `InputBegan` fires with `Enum.UserInputType.MouseButton1`, then `InputEnded`. After the call, the button is up.
- A button of the interface under the cursor gets the click too.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- On a touch device, the click can arrive as `Enum.UserInputType.Touch`.

### How finalUNC protects your clicks

1. The checks start only when `isrbxactive` gives `true` and you do not use the mouse.
2. A small movement proves that the cursor is over the Roblox window.
3. An invisible button covers the screen and takes the click, so the game never gets it.
4. If you move or click the mouse, finalUNC waits and tries again. If you do not stop, it skips the check, because your own click could look like one from the executor.
5. In the lobby, the server picks a random order of left and right clicks, and a script of the game must get exactly this order.

## How to build it

1. Check that the Roblox window has the focus.
2. Send `MOUSEEVENTF_LEFTDOWN` with `SendInput`.
3. Wait a few milliseconds, then send `MOUSEEVENTF_LEFTUP`.

Common mistakes:

- Both events arrive at the same moment, and Roblox misses the click.
- The connections of `InputBegan` are called from Luau. No interface button reacts to that.
- The user can swap the mouse buttons in Windows. The LEFT flags then arrive as the other button. Read `GetSystemMetrics(SM_SWAPBUTTON)`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"mouse1click"}}
```

**Core checks (3)**

<details>
<summary>presses the left mouse button</summary>

**Expected:** UserInputService.InputBegan fires for the left mouse button

**How to fix:** Send MOUSEEVENTF\_LEFTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process

</details>
<details>
<summary>lets the left mouse button go</summary>

**Expected:** InputEnded fires after the press, and Roblox no longer sees the left mouse button as down

**How to fix:** Send MOUSEEVENTF\_LEFTUP with SendInput. Without it, the left mouse button stays down for the full computer

</details>
<details>
<summary>a game script gets the clicks</summary>

**Expected:** the server of the lobby gives a random order of clicks, and a game script gets exactly this order

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (4)**

<details>
<summary>presses before it lets go</summary>

**Expected:** the first InputBegan comes before the first InputEnded

**How to fix:** Send the down event first, then the up event. If you send both in one SendInput call, put the down event first in the array

</details>
<details>
<summary>presses only the left mouse button</summary>

**Expected:** mouse1click gives no press of another mouse button

**How to fix:** Use MOUSEEVENTF\_LEFTDOWN and MOUSEEVENTF\_LEFTUP, not the RIGHT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM\_SWAPBUTTON with GetSystemMetrics

</details>
<details>
<summary>works two times in a row</summary>

**Expected:** two calls give two presses and two releases

**How to fix:** Send a new down event and a new up event on each call. Do not skip the call because of a stored state, and leave a short time between down and up

</details>
<details>
<summary>reaches the interface under the cursor</summary>

**Expected:** a button of the interface under the cursor fires MouseButton1Down

**How to fix:** Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons

</details>
<!-- checks:end -->

## See also

- [mouse1press](mouse1press.md): holds the button down
- [mouse2click](mouse2click.md): clicks the other button
- [mousemoveabs](mousemoveabs.md): moves the cursor first
