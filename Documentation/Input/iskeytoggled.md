# iskeytoggled

Tells whether a lock key is on: Caps Lock, Num Lock or Scroll Lock. A script needs it when it turns key presses into text.

**Optional** | [Input](../README.md#input)

## Syntax

```luau
iskeytoggled(KeyCode: number): boolean
```

## Example

```luau
local CapsLock = 0x14

print(iskeytoggled(CapsLock) and "ABC" or "abc")
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `KeyCode` | `number` | A Windows [virtual-key code](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes), such as `0x41` for A. It is not the value of an `Enum.KeyCode` item. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsOn` | `boolean` | `true` while the lock is on |

## Behavior

- One press turns the lock on, the next press turns it off.
- The result does not say if the key is down. Use `iskeydown` for that.
- The result is `false` while another window has the focus.
- For a normal key such as A, the result has no useful meaning.

## Errors

A code that does not exist, such as 0 or 256, gives an error or `false`.

## How to build it

1. Refuse a code outside 1 to 255.
2. Call `GetKeyState` and test the low bit with `& 1`. It follows the key messages that the calling thread has read, so call it on the thread of the window.
3. Push the answer with `lua_pushboolean`.

Common mistakes:

- `GetAsyncKeyState` is used. Its low bit only says that the key was pressed since the last call, so the next call can give another answer.
- The high bit is tested, which is the key that is down.

> [!NOTE]
> One check presses Scroll Lock (`0x91`) two times, so your setting is the same after it. Few programs use this key. Without a working `keypress`, the function has no result.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"iskeytoggled"}}
```

**Core checks (1)**

<details>
<summary>follows the lock key</summary>

**Expected:** Caps Lock, Num Lock and Scroll Lock each give true or false. The result for Scroll Lock changes after one press, stays the same in the next call, and changes back after a second press

**How to fix:** Test the low bit of GetKeyState with & 1 and push the result with lua\_pushboolean. The low bit of GetAsyncKeyState only says that the key was pressed since the last call, and the high bit is the key that is down now

</details>

**Edge cases (1)**

<details>
<summary>a code that does not exist is never on</summary>

**Expected:** the codes 0 and 256 give false or an error

**How to fix:** Accept 1 to 255 and refuse the rest. A code above 255 reads past the end of a table with 256 key states

</details>
<!-- checks:end -->

## See also

- [iskeydown](iskeydown.md): reads a key that is down
- [keyclick](keyclick.md): presses a key one time
