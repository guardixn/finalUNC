# keypress

Presses a key and holds it down. Scripts use it to walk, to charge a tool, or to open a menu of the game that reads real input.

**Standard** | [Input](../README.md#input)

## Syntax

```luau
keypress(KeyCode: number): ()
```

## Example

```luau
local W = 0x57

if isrbxactive() then
    keypress(W)
    task.wait(1) -- the character walks for one second
    keyrelease(W)
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `KeyCode` | `number` | A Windows [virtual-key code](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes), such as `0x41` for A. It is not the value of an `Enum.KeyCode` item. |

## Behavior

- `UserInputService.InputBegan` fires, and `IsKeyDown` is `true` for the key.
- The key stays down until you call `keyrelease` with the same code. A second `keypress` before that gives no second `InputBegan`.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- Synapse V3 and Lynx also accept an `Enum.KeyCode` item. All others need the number.

## Errors

Not defined. A code outside 1 to 254 raises an error or does nothing.

## How to build it

1. Check that the Roblox window has the focus.
2. Get the scan code with `MapVirtualKey(KeyCode, MAPVK_VK_TO_VSC)`.
3. Send one key down event with `SendInput`. Fill both `wVk` and `wScan`, or use `KEYEVENTF_SCANCODE`.

Common mistakes:

- A key up event follows directly, so scripts cannot hold a key.
- The connections of `InputBegan` are called from Luau. `IsKeyDown` then stays `false`.
- The argument is read as a scan code, which presses another key.

> [!NOTE]
> finalUNC reads the events and the state of the key from the engine. In the lobby, the server also picks a random order of keys, and a script of the game must get exactly this order.
>
> The keys are F13 (`0x7C`) and, only in the lobby, F14 and F15, because no normal keyboard and no game uses them. A macro program can have a hotkey on them. The checks never save the names of other keys that you press.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"keypress"}}
```

**Core checks (3)**

<details>
<summary>presses the F13 key</summary>

**Expected:** UserInputService.InputBegan fires for the F13 key

**How to fix:** Read the argument as a Windows virtual-key code (0x7C is F13) and send a key down event with SendInput. MapVirtualKey gives the scan code

</details>
<details>
<summary>keeps the F13 key down</summary>

**Expected:** Roblox sees the F13 key as down, and InputEnded does not fire before keyrelease

**How to fix:** Send only the down event. If InputBegan fires but the state stays up, the function calls the InputBegan connections directly. Send real input to the window

</details>
<details>
<summary>a game script gets the keys</summary>

**Expected:** the server of the lobby gives a random order of keys, and a game script gets exactly this order

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (1)**

<details>
<summary>presses only the F13 key</summary>

**Expected:** keypress gives no press of another key

**How to fix:** Read the argument as a Windows virtual-key code. It is not a scan code and not the value of an Enum.KeyCode item

</details>
<!-- checks:end -->

## See also

- [keyrelease](keyrelease.md): lets the key go
- [keyclick](keyclick.md): presses and releases
- [iskeydown](iskeydown.md): reads the state
