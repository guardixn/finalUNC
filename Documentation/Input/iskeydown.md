# iskeydown

Tells whether a key is down now. Scripts use it in a loop, for example to act for as long as the user holds a hotkey.

**Optional** | [Input](../README.md#input)

## Syntax

```luau
iskeydown(KeyCode: number): boolean
```

## Example

```luau
local Shift = 0x10

while task.wait() do
    if iskeydown(Shift) then
        print("Shift is down")
        break
    end
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `KeyCode` | `number` | A Windows [virtual-key code](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes), such as `0x41` for A. It is not the value of an `Enum.KeyCode` item. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsDown` | `boolean` | `true` while the key is down |

## Behavior

- The result is `true` from the press until the release, both for a real key and for `keypress`.
- Only the key of the argument counts.
- The result is always `false` while another window has the focus.
- Lynx also accepts an `Enum.KeyCode` item. Synapse V3 documents only the number.

## Errors

A code that does not exist, such as 0 or 256, gives an error or `false`.

## How to build it

1. Refuse a code outside 1 to 255.
2. Return `false` if Roblox does not have the focus.
3. Call `GetAsyncKeyState` and test the high bit with `& 0x8000`.
4. Push the answer with `lua_pushboolean`.

Common mistakes:

- The low bit is used too. It says that the key was pressed since the last call, so the first call after a release can still give `true`.
- The full number is pushed. It is a true value in Luau even when it is 0.

> [!NOTE]
> finalUNC presses only F13 (`0x7C`), because no normal keyboard and no game uses it. A macro program can have a hotkey on F13. The checks never save the names of other keys that you press. Without a working `keypress`, the function has no result, because a function that always gives `false` looks the same.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"iskeydown"}}
```

**Core checks (1)**

<details>
<summary>follows the key</summary>

**Expected:** iskeydown(0x7C) gives false for the F13 key that is up, and true while keypress holds it down

**How to fix:** Read the state in each call from GetAsyncKeyState with & 0x8000, or from the key events of the Roblox window. Read the argument as a virtual-key code and push the result with lua\_pushboolean

</details>

**Edge cases (3)**

<details>
<summary>false again after the release</summary>

**Expected:** iskeydown(0x7C) gives false after keyrelease(0x7C), in the first call and in each later call

**How to fix:** Use only the high bit of GetAsyncKeyState. The low bit says that the key was pressed since the last call, so the first call after a release can still give a number that is not 0

</details>
<details>
<summary>sees only the key that you ask for</summary>

**Expected:** iskeydown(0x87) stays false while the F13 key is down

**How to fix:** Pass the argument on to GetAsyncKeyState. A flag that says that any key is down gives true for each code

</details>
<details>
<summary>a code that does not exist is never down</summary>

**Expected:** the codes 0 and 256 give false or an error

**How to fix:** Accept 1 to 255 and refuse the rest. A code above 255 reads past the end of a table with 256 key states

</details>
<!-- checks:end -->

## See also

- [keypress](keypress.md): holds a key down
- [iskeytoggled](iskeytoggled.md): reads a lock key
- [isrbxactive](isrbxactive.md): reads the focus
