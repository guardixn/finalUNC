# setfflag

Changes the value of a Roblox fast flag until the game closes. Scripts use it to change internal settings of the client that have no menu.

**Extended** | Miscellaneous | Aliases: `setfastflag`

> [!WARNING]
> A wrong value can close the client. Read the old value with [getfflag](getfflag.md) first, and put it back.

## Syntax

```luau
setfflag(Name: string, Value: string): boolean?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The name of the flag, in the same form as for [getfflag](getfflag.md). |
| `Value` | `string` | The new value as text, such as `true` or `100`. It must fit the type of the flag. |

## Returns

Nothing in Volt and Athena. Real, Lynx and Wave return `true` after a change, and `false` when they did not change the flag.

## Behavior

- After the call, `getfflag` gives the new value.
- The client reads many flags only when it starts. A change of such a flag has no visible effect.
- An executor can refuse to change a flag. Athena does not write text flags.
- Real wants a value of the type of the flag, such as `true` and not `"true"`. The other docs accept text.

## Errors

| When | What happens |
| --- | --- |
| `Name` or `Value` is missing | An error |
| The flag does not exist or cannot be changed | An error, or `false` in Real, Lynx and Wave. Volt does not say it |

## Example

```luau
local Name = "FFlagHandleAltEnterFullscreenManually"

if not pcall(getfflag, Name) then
    Name = "HandleAltEnterFullscreenManually"
end

local Old = getfflag(Name)

setfflag(Name, "true")
print(getfflag(Name)) --> true
setfflag(Name, tostring(Old))
```

## Notes for executor developers

1. Find the entry in the flag registry of the client.
2. Convert the text to the type of the entry, and refuse a text that does not fit.
3. Write into the memory of the flag. If you keep your own table, `getfflag` agrees but the engine does not change. `settings():GetFVariable` shows the difference, and a check asks it.

A text flag is a `std::string`. Assign to it with a function of the C++ library that the client uses, so that the length and the buffer agree.

The checks use only flags that Roblox lets each user change in a settings file, and `FStringDebugGraphicsPreferredGPUName` for text. They put the old values back, and they never touch the frame rate flag.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| changes the value that Roblox uses | Core | getfflag and settings():GetFVariable both give the opposite value after setfflag, and getfflag gives the old value after a second setfflag | Find the flag in the FastVar registry of the client and write the new value into its memory. A private table in the executor agrees with getfflag, but the engine never sees the change. Accept the value as text and convert it to the type of the flag. The checks try the text first, and then a boolean or a number, which Real needs |
| changes a number flag | Strict | getfflag gives the old number plus 1 after setfflag | Convert the text to a 32-bit integer for an integer flag, and write 4 bytes. A pointer to the text in this place gives a random number |
| keeps a text flag exactly | Strict | getfflag gives the same text, with the same upper and lower case letters | Assign to the std::string of the flag, so that its length and its buffer agree. Do not copy the characters over the old buffer, and do not change the case |
| rejects a missing name | Strict | setfflag(nil, Value) raises an error | Read both arguments with luaL_checkstring before the lookup. A null pointer in the lookup can crash the game |
<!-- checks:end -->

## See also

- [getfflag](getfflag.md)
- [getfflagtype](getfflagtype.md)
