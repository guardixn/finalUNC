# getfflag

Reads the value of a Roblox fast flag. Fast flags are internal settings of the client, and scripts read one before they change it.

**Extended** | [Miscellaneous](../README.md#miscellaneous) | Also named `getfastflag`

> [!NOTE]
> UNC and sUNC do not describe the fast flag functions. The form of the name differs: Volt uses the full name, such as `DFIntTaskSchedulerTargetFps`, and Athena and Potassium leave out the type at the start. Lynx accepts both.

## Syntax

```luau
getfflag(Name: string): string
```

## Example

```luau
local function ReadFlag(Type, Name)
    local Success, Value = pcall(getfflag, Type .. Name)

    if Success and Value ~= nil then
        return Value
    end

    return getfflag(Name)
end

print(tonumber(ReadFlag("FInt", "FRMMaxGrassDistance")) ~= nil) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The name of the flag. Upper and lower case must match. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | `string` | The value as text, such as `true` or `100`. An older Wave page shows a boolean for true and false. |

## Behavior

- The result is the value that the client has now, also after [setfflag](setfflag.md).
- Roblox adds and removes flags with each version.

## Errors

| When | What happens |
| --- | --- |
| `Name` is missing, or is not a string | An error |
| The flag does not exist | An error, or nil |

## How to build it

The client keeps all flags in one registry, which maps a name to a type and to the address of the value.

1. Find the entry. Raise an error or return nil when there is none.
2. Read the memory at each call, not a copy from the start.
3. Convert by the type of the entry: a boolean, a 32-bit integer or a `std::string`.

> [!TIP]
> `settings():GetFVariable(Name)` gives the same value and wants the name without the type. Compare your result with it.

Do not return the text `nil` for an unknown name, because it looks like a value.

The checks ask for a random name, and they compare two known flags with `settings():GetFVariable`. They take `settings` from a script of the game, so the executor cannot replace it. The call needs a thread with more rights than a game script. Without them, that check is skipped.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfflag"}}
```

**Core checks (2)**

<details>
<summary>gives the value that Roblox uses</summary>

**Expected:** true or false for a flag of this type and a number for an integer flag, and both values are the same as in settings():GetFVariable

**How to fix:** Find the flag by its name in the FastVar registry of the client, read its memory at each call, and convert it by the type of the entry. Accept the short name or the name with its prefix, such as FFlag, and say in your docs which one is correct

</details>
<details>
<summary>does not invent a value for an unknown flag</summary>

**Expected:** an error, nil, false or an empty text for a random name, with and without FFlag in front

**How to fix:** When the registry has no entry with this name, raise an error or return nil. A text such as nil, False or 0 looks like a real value

</details>

**Edge cases (1)**

<details>
<summary>rejects a missing name</summary>

**Expected:** getfflag(nil) raises an error

**How to fix:** Read the name with luaL\_checkstring. A null pointer in the lookup can crash the game

</details>
<!-- checks:end -->

## See also

- [setfflag](setfflag.md) changes the value
- [getfflagtype](getfflagtype.md) tells the type
