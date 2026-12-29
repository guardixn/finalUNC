# keyrelease

Lets a key go that `keypress` holds down. Always call it, because the key is down for the full computer and not only for Roblox.

**Extended** | Input

## Syntax

```luau
keyrelease(KeyCode: number): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `KeyCode` | `number` | A Windows [virtual-key code](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes), such as `0x41` for A. It is not the value of an `Enum.KeyCode` item. |

## Returns

Nothing.

## Behavior

- `UserInputService.InputEnded` fires, and `IsKeyDown` is `false` for the key.
- After the release, `keypress` works again.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing. If the user leaves the window during a press, the key can stay down.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.

## Errors

Not defined. A release of a key that is up must not crash.

## Example

```luau
local Space = 0x20

if isrbxactive() then
    keypress(Space)
    task.wait(0.1)
    keyrelease(Space)
end
```

## Notes for executor developers

1. Use the same scan code and the same extended flag as `keypress`.
2. Send the event with `KEYEVENTF_KEYUP` in each call.
3. Release all keys that are still down when the script stops.

Common mistakes:

- The event is sent only if a stored state says that the key is down. The stored state is wrong after the user presses the same key.
- The connections of `InputEnded` are called from Luau, but the state of the key does not change.

> [!NOTE]
> finalUNC reads the events and the state of the key from the engine. In the lobby, the server also picks a random order of keys, and a script of the game must get exactly this order.
>
> The keys are F13 (`0x7C`) and, only in the lobby, F14 and F15, because no normal keyboard and no game uses them. A macro program can have a hotkey on them. The checks never save the names of other keys that you press.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the end event of the F13 key | Core | UserInputService.InputEnded fires for the F13 key | Send the key again with KEYEVENTF_KEYUP |
| lets the F13 key go | Core | Roblox no longer sees the F13 key as down | Send the key again with KEYEVENTF_KEYUP. A direct call of the InputEnded connections does not change the state that Roblox keeps |
| a game script gets the keys | Core | the server of the lobby gives a random order of keys, and a game script gets exactly this order | Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing |
| allows a new press | Strict | press, release, press and release give two presses and two releases | Send the up event on each call. A release that only changes a stored state lets the second press arrive as a repeat, or not at all |
<!-- checks:end -->

## See also

- [keypress](keypress.md): holds the key down
- [keyclick](keyclick.md): presses and releases
- [iskeydown](iskeydown.md): reads the state
