# mouse2click

Clicks the right mouse button one time at the current position of the cursor. Games use this button to aim, to block or to open a menu.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mouse2click(): ()
```

## Example

```luau
local UserInputService = game:GetService("UserInputService")

UserInputService.InputBegan:Once(function(Input)
    print(Input.UserInputType.Name)
end)

if isrbxactive() then
    mouse2click() --> MouseButton2
end
```

## Behavior

- `InputBegan` fires with `Enum.UserInputType.MouseButton2`, then `InputEnded`. After the call, the button is up.
- A button of the interface under the cursor gets the click too.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.

## How to build it

1. Check that the Roblox window has the focus.
2. Send `MOUSEEVENTF_RIGHTDOWN` with `SendInput`.
3. Wait a few milliseconds, then send `MOUSEEVENTF_RIGHTUP`.

Common mistakes:

- Both events arrive at the same moment, and Roblox misses the click.
- The connections of `InputBegan` are called from Luau. No interface button reacts to that.
- The user can swap the mouse buttons in Windows. The RIGHT flags then arrive as the other button. Read `GetSystemMetrics(SM_SWAPBUTTON)`.

> [!NOTE]
> The click cannot hit the game. [mouse1click](mouse1click.md) explains how finalUNC protects it.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"mouse2click"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (3)**

<details>
<summary>presses the right mouse button</summary>

**Expected:** UserInputService.InputBegan fires for the right mouse button

**How to fix:** Send MOUSEEVENTF\_RIGHTDOWN with SendInput while Roblox has the focus. If Windows drops it, Roblox can have higher rights than your process, so send it from inside the Roblox process

</details>
<details>
<summary>lets the right mouse button go</summary>

**Expected:** InputEnded fires after the press, and Roblox no longer sees the right mouse button as down

**How to fix:** Send MOUSEEVENTF\_RIGHTUP with SendInput. Without it, the right mouse button stays down for the full computer

</details>
<details>
<summary>a game script gets the clicks</summary>

**Expected:** a script of the lobby gets a random order of clicks exactly like it was sent

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (4)**

<details>
<summary>presses before it lets go</summary>

**Expected:** the first InputBegan comes before the first InputEnded

**How to fix:** Send the down event first, then the up event. If you send both in one SendInput call, put the down event first in the array

</details>
<details>
<summary>presses only the right mouse button</summary>

**Expected:** mouse2click gives no press of another mouse button

**How to fix:** Use MOUSEEVENTF\_RIGHTDOWN and MOUSEEVENTF\_RIGHTUP, not the LEFT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM\_SWAPBUTTON with GetSystemMetrics

</details>
<details>
<summary>works two times in a row</summary>

**Expected:** two calls give two presses and two releases

**How to fix:** Send a new down event and a new up event on each call. Do not skip the call because of a stored state, and leave a short time between down and up

</details>
<details>
<summary>reaches the interface under the cursor</summary>

**Expected:** a button of the interface under the cursor fires MouseButton2Down

**How to fix:** Send real mouse input to the Roblox window at the current cursor position. A direct call of the InputBegan connections does not reach buttons

</details>
<!-- checks:end -->

## See also

- [mouse2press](mouse2press.md): holds the button down
- [mouse1click](mouse1click.md): clicks the other button
- [mousemoveabs](mousemoveabs.md): moves the cursor first
