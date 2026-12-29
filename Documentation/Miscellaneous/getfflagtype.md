# getfflagtype

Returns the type of a Roblox fast flag as text. A script needs it to build a correct value for [setfflag](setfflag.md).

**Extended** | Miscellaneous | Aliases: `getfastflagtype`

> [!NOTE]
> UNC and sUNC do not describe this function. Potassium, Real, Lynx, Madium and Athena have it.

## Syntax

```luau
getfflagtype(Name: string): string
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

## Notes for executor developers

Read the type field of the entry in the flag registry, and return one fixed text for each type. Do not guess the type from the value: a text flag can hold `100` too. Do not read it from the start of the name either. A name such as `FFlagAbcdefg` does not prove that the flag exists, and one check asks for such a name.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| flags of one type give the same text | Core | all true or false flags give the same type, and a second call gives it again | Return a fixed text for each type of the FastVar registry, such as bool, int or string. Do not return the name or the value of the flag |
| different types give different texts | Core | a true or false flag, a number flag and a text flag give three different types | Read the type field of the registry entry. Do not guess the type from the current value, because an empty text flag and a number flag can look alike |
| gives no type for an unknown flag | Core | a random name that starts with FFlag raises an error, or gives nil or the text unknown, but not the type of a real flag | Look the name up in the FastVar registry, and raise an error when it has no entry. The start of a name, such as FFlag or FInt, does not prove that the flag exists |
<!-- checks:end -->

## See also

- [getfflag](getfflag.md)
- [setfflag](setfflag.md)
