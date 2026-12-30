# keyclick

Presses a key and lets it go in one call. It suits actions that need only one press, such as a tool slot or a chat key.

**Extended** | [Input](../README.md#input) | Also named `keytap`

## Syntax

```luau
keyclick(KeyCode: number): ()
```

## Example

```luau
local Two = 0x32

if isrbxactive() then
    keyclick(Two) -- equips the second tool
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `KeyCode` | `number` | A Windows [virtual-key code](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes), such as `0x41` for A. It is not the value of an `Enum.KeyCode` item. |

## Behavior

- `InputBegan` fires first, then `InputEnded`.
- After the call, the key is up.
- It works only while the Roblox window has the focus. Without the focus, most executors send nothing.
- The event can arrive some frames after the call, so wait for the event and not for a fixed time.
- Potassium has only the name `keytap`. In Volt, `keytap` is another name for `keypress` and holds the key down, so call `keyclick` where it exists.

## Errors

Not defined. A code outside 1 to 254 raises an error or does nothing.

## How to build it

1. Send the key down event in the same way as `keypress`.
2. Wait a few milliseconds.
3. Send the same key with `KEYEVENTF_KEYUP`.

Common mistakes:

- Both events arrive at the same moment, and the game misses the press.
- The second call does nothing, because a stored state says that the key is still down.

> [!NOTE]
> finalUNC reads the events and the state of the key from the engine. In the lobby, the server also picks a random order of keys, and a script of the game must get exactly this order.
>
> The keys are F13 (`0x7C`) and, only in the lobby, F14 and F15, because no normal keyboard and no game uses them. A macro program can have a hotkey on them. The checks never save the names of other keys that you press.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"keyclick"}}
```

**Core checks (3)**

<details>
<summary>presses the F13 key</summary>

**Expected:** UserInputService.InputBegan fires for the F13 key

**How to fix:** Read the argument as a Windows virtual-key code (0x7C is F13) and send a key down event with SendInput. MapVirtualKey gives the scan code

</details>
<details>
<summary>lets the F13 key go</summary>

**Expected:** InputEnded fires after the press, and Roblox no longer sees the F13 key as down

**How to fix:** Send the key again with KEYEVENTF\_KEYUP. Without it, the F13 key stays down for the full computer

</details>
<details>
<summary>a game script gets the keys</summary>

**Expected:** the server of the lobby gives a random order of keys, and a game script gets exactly this order

**How to fix:** Send real input to the Roblox window with SendInput or with the input functions of the engine. If only the connections of the script are called, the game sees nothing

</details>

**Edge cases (3)**

<details>
<summary>presses before it lets go</summary>

**Expected:** the first InputBegan comes before the first InputEnded

**How to fix:** Send the down event first, then the up event. If you send both in one SendInput call, put the down event first in the array

</details>
<details>
<summary>presses only the F13 key</summary>

**Expected:** keyclick gives no press of another key

**How to fix:** Read the argument as a Windows virtual-key code. It is not a scan code and not the value of an Enum.KeyCode item

</details>
<details>
<summary>works two times in a row</summary>

**Expected:** two calls give two presses and two releases

**How to fix:** Send a new down event and a new up event on each call. Do not skip the call because of a stored state, and leave a short time between down and up

</details>
<!-- checks:end -->

## See also

- [keypress](keypress.md): holds the key down
- [keyrelease](keyrelease.md): lets the key go
