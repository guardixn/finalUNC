# mouse1release

Lets the left mouse button go after `mouse1press`. Without it, the button stays down for the full computer.

**Standard** | Input

## Syntax

```luau
mouse1release(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- `InputEnded` fires with `Enum.UserInputType.MouseButton1`, and `IsMouseButtonPressed` is `false` for the button.
- `MouseButton2` keeps its state.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.

## Errors

None. A release of a button that is up must not crash.

## Example

```luau
if isrbxactive() then
    mouse1press()
    task.wait(0.5)
    mouse1release()
end
```

## Notes for executor developers

1. Send only `MOUSEEVENTF_LEFTUP` with `SendInput`.
2. Send it in each call, also when your own state says that the button is up.

Common mistakes:

- The function also releases the other button.
- Only the connections of `InputEnded` are called, so Roblox still sees the button as down.

> [!NOTE]
> The click cannot hit the game. [mouse1click](mouse1click.md) explains how finalUNC protects it.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the end event of the left mouse button | Core | UserInputService.InputEnded fires for the left mouse button | Send MOUSEEVENTF_LEFTUP with SendInput |
| lets the left mouse button go | Core | Roblox no longer sees the left mouse button as down | Send MOUSEEVENTF_LEFTUP with SendInput. A direct call of the InputEnded connections does not change the state that Roblox keeps |
| a game script gets the clicks | Core | the server of the lobby gives a random order of clicks, and a game script gets exactly this order | Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing |
| allows a new press | Strict | press, release, press and release give two presses and two releases | Send the up event on each call. A release that only changes a stored state lets the second press arrive as a repeat, or not at all |
| leaves the other button down | Strict | mouse1release does not let go of MouseButton2 | Use MOUSEEVENTF_LEFTDOWN and MOUSEEVENTF_LEFTUP, not the RIGHT flags. The Windows setting that swaps the mouse buttons gives the same result, so read SM_SWAPBUTTON with GetSystemMetrics |
<!-- checks:end -->

## See also

- [mouse1press](mouse1press.md): holds the button down
- [mouse1click](mouse1click.md): presses and releases
