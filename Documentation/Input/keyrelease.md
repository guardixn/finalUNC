# keyrelease

Lets a key go that `keypress` holds down. Always call it, because the key is down for the full computer and not only for Roblox.

**Extended** | [Input](../README.md#input)

## Syntax

```luau
keyrelease(KeyCode: number): ()
```

## Example

```luau
local Space = 0x20

if isrbxactive() then
    keypress(Space)
    task.wait(0.1)
    keyrelease(Space)
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `KeyCode` | `number` | A Windows [virtual-key code](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes), such as `0x41` for A. It is not the value of an `Enum.KeyCode` item. |

## Behavior

- `UserInputService.InputEnded` fires, and `IsKeyDown` is `false` for the key.
- After the release, `keypress` works again.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing. If the user leaves the window during a press, the key can stay down.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.

## Errors

Not defined. A release of a key that is up must not crash.

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"keyrelease"}}
```

**Core checks (3)**

<details>
<summary>gives the end event of the F13 key</summary>

**Expected:** UserInputService.InputEnded fires for the F13 key

**How to fix:** Send the key again with KEYEVENTF\_KEYUP

</details>
<details>
<summary>lets the F13 key go</summary>

**Expected:** Roblox no longer sees the F13 key as down

**How to fix:** Send the key again with KEYEVENTF\_KEYUP. A direct call of the InputEnded connections does not change the state that Roblox keeps

</details>
<details>
<summary>a game script gets the keys</summary>

**Expected:** the server of the lobby gives a random order of keys, and a game script gets exactly this order

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (1)**

<details>
<summary>allows a new press</summary>

**Expected:** press, release, press and release give two presses and two releases

**How to fix:** Send the up event on each call. A release that only changes a stored state lets the second press arrive as a repeat, or not at all

</details>
<!-- checks:end -->

## See also

- [keypress](keypress.md): holds the key down
- [keyclick](keyclick.md): presses and releases
- [iskeydown](iskeydown.md): reads the state
