# mouse1release

Lets the left mouse button go after `mouse1press`. Without it, the button stays down for the full computer.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mouse1release(): ()
```

## Example

```luau
if isrbxactive() then
    mouse1press()
    task.wait(0.5)
    mouse1release()
end
```

## Behavior

- `InputEnded` fires with `Enum.UserInputType.MouseButton1`, and `IsMouseButtonPressed` is `false` for the button.
- `MouseButton2` keeps its state.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.

## Errors

None. A release of a button that is up must not crash.

## How to build it

1. Send only `MOUSEEVENTF_LEFTUP` with `SendInput`.
2. Send it in each call, also when your own state says that the button is up.

Common mistakes:

- The function also releases the other button.
- Only the connections of `InputEnded` are called, so Roblox still sees the button as down.

> [!NOTE]
> The click cannot hit the game. [mouse1click](mouse1click.md) explains how finalUNC protects it.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"mouse1release"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (3)**

<details>
<summary>gives the end event of the left mouse button</summary>

**Expected:** UserInputService.InputEnded fires for the left mouse button

**How to fix:** Send MOUSEEVENTF\_LEFTUP with SendInput

</details>
<details>
<summary>lets the left mouse button go</summary>

**Expected:** Roblox no longer sees the left mouse button as down

**How to fix:** Send MOUSEEVENTF\_LEFTUP with SendInput. A direct call of the InputEnded connections does not change the state that Roblox keeps

</details>
<details>
<summary>a game script gets the clicks</summary>

**Expected:** a script of the lobby gets a random order of clicks exactly like it was sent

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (2)**

<details>
<summary>allows a new press</summary>

**Expected:** press, release, press and release give two presses and two releases

**How to fix:** Send the up event on each call. A release that only changes a stored state lets the second press arrive as a repeat, or not at all

</details>
<details>
<summary>leaves the other button down</summary>

**Expected:** mouse1release does not let go of MouseButton2

**How to fix:** Use MOUSEEVENTF\_LEFTDOWN and MOUSEEVENTF\_LEFTUP, not the RIGHT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM\_SWAPBUTTON with GetSystemMetrics

</details>
<!-- checks:end -->

## See also

- [mouse1press](mouse1press.md): holds the button down
- [mouse1click](mouse1click.md): presses and releases
