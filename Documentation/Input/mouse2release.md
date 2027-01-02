# mouse2release

Lets the right mouse button go after `mouse2press`. Without it, the camera follows each movement of the mouse.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
mouse2release(): ()
```

## Example

```luau
if isrbxactive() then
    mouse2press()
    task.wait(0.5)
    mouse2release()
end
```

## Behavior

- `InputEnded` fires with `Enum.UserInputType.MouseButton2`, and `IsMouseButtonPressed` is `false` for the button.
- `MouseButton1` keeps its state.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.

## Errors

None. A release of a button that is up must not crash.

## How to build it

1. Send only `MOUSEEVENTF_RIGHTUP` with `SendInput`.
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
shared.finalUNC = {Only = {"mouse2release"}}
```

A phone or tablet cannot have this function, so it does not count there when it is missing.

**Core checks (3)**

<details>
<summary>gives the end event of the right mouse button</summary>

**Expected:** UserInputService.InputEnded fires for the right mouse button

**How to fix:** Send MOUSEEVENTF\_RIGHTUP with SendInput

</details>
<details>
<summary>lets the right mouse button go</summary>

**Expected:** Roblox no longer sees the right mouse button as down

**How to fix:** Send MOUSEEVENTF\_RIGHTUP with SendInput. A direct call of the InputEnded connections does not change the state that Roblox keeps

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

**Expected:** mouse2release does not let go of MouseButton1

**How to fix:** Use MOUSEEVENTF\_RIGHTDOWN and MOUSEEVENTF\_RIGHTUP, not the LEFT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM\_SWAPBUTTON with GetSystemMetrics

</details>
<!-- checks:end -->

## See also

- [mouse2press](mouse2press.md): holds the button down
- [mouse2click](mouse2click.md): presses and releases
