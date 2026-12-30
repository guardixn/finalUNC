# getfflagtype

Returns the type of a Roblox fast flag as text. A script needs it to build a correct value for [setfflag](setfflag.md).

**Optional** | [Miscellaneous](../README.md#miscellaneous) | Also named `getfastflagtype`

> [!NOTE]
> UNC and sUNC do not describe this function. Potassium, Real, Lynx, Madium and Athena have it.

## Syntax

```luau
getfflagtype(Name: string): string
```

## Example

```luau
local function TypeOf(Name)
    local Success, Type = pcall(getfflagtype, Name)

    if Success and Type and Type ~= "unknown" then
        return Type
    end

    return getfflagtype((string.gsub(Name, "^D?F%u%l+", "")))
end

print(TypeOf("FIntFRMMaxGrassDistance") == TypeOf("FFlagDebugGraphicsPreferD3D11")) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The name of the flag, in the same form as for [getfflag](getfflag.md). |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Type` | `string` | The type, such as `int` or `string`. |

## Behavior

- Flags of one type give the same text.
- The exact text differs. A flag that is true or false can give `bool` or `flag`.

## Errors

For a flag that does not exist, Athena and Lynx raise an error, and Real returns the text `unknown`.

## How to build it

Read the type field of the entry in the flag registry, and return one fixed text for each type. Do not guess the type from the value: a text flag can hold `100` too. Do not read it from the start of the name either. A name such as `FFlagAbcdefg` does not prove that the flag exists, and one check asks for such a name.

> [!TIP]
> Roblox knows the types too. `game:GetFastFlag(Name)`, `game:GetFastInt(Name)` and `game:GetFastString(Name)` want the name without the type at its start. They raise an error for a flag of another type: `Flag 'FRMMaxGrassDistance' referenced from Lua as 'flag', but it was defined as 'int'`.

The checks use these three functions to pick five random flags of each type that this version of Roblox has. A thread with the rights of a game script cannot call them, so the checks are skipped there.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfflagtype"}}
```

**Core checks (3)**

<details>
<summary>flags of one type give the same text</summary>

**Expected:** five random flags of each type (true or false, number, text) that Roblox has now give one text for each type

**How to fix:** Return a fixed text for each type of the FastVar registry, such as bool, int or string. Do not return the name or the value of the flag, and do not keep your own list of flags

</details>
<details>
<summary>different types give different texts</summary>

**Expected:** a true or false flag, a number flag and a text flag give three different types

**How to fix:** Read the type field of the registry entry. Do not guess the type from the current value, because an empty text flag and a number flag can look alike

</details>
<details>
<summary>gives no type for an unknown flag</summary>

**Expected:** a random name that starts with FFlag raises an error, or gives nil or the text unknown, but not the type of a real flag

**How to fix:** Look the name up in the FastVar registry, and raise an error when it has no entry. The start of a name, such as FFlag or FInt, does not prove that the flag exists

</details>
<!-- checks:end -->

## See also

- [getfflag](getfflag.md)
- [setfflag](setfflag.md)
