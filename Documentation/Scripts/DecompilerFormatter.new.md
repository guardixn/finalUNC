# DecompilerFormatter.new

Makes an object with format settings for the text of `decompile`. Use it to share one format between several `DecompilerOptions` objects.

**Optional** | [Scripts](../README.md#scripts)

## Syntax

```luau
DecompilerFormatter.new(): DecompilerFormatter
```

## Example

```luau
local Options = DecompilerOptions.new()
local Formatter = DecompilerFormatter.new()

Formatter.IndentWidth = 2
Options.Formatter = Formatter

print(Options.Formatter.IndentWidth) -- 2
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Formatter` | `DecompilerFormatter` | A new object with the fields below |

## Behavior

| Field | Type | Meaning |
| --- | --- | --- |
| `IndentWidth` | `number` | Spaces for each level |
| `ColumnLimit` | `number` | Longest line for a call. 0 means no limit |
| `AppendSemicolons` | `boolean` | Ends each statement with a semicolon |
| `EmitParameterTypes` | `boolean` | Writes types on parameters. Needs `TypeInference` |

- The first values come from the settings of the user, so there is no fixed default.
- Each call gives a separate object.
- Assign the object to the field `Formatter` of a `DecompilerOptions` object to use it.

## How to build it

Copy the format settings of the user into a new object for each call. Keep the types: a number from a settings file must be a number here, not a string.

> [!WARNING]
> Check the type of a value that a script assigns to `Options.Formatter`. With another userdata in this field, `decompile` reads wrong memory.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"DecompilerFormatter.new"}}
```

**Core checks (2)**

<details>
<summary>has the documented fields</summary>

**Expected:** IndentWidth and ColumnLimit are numbers, AppendSemicolons and EmitParameterTypes are booleans

**How to fix:** Copy every format setting into the new object with its type. Numbers must not arrive as strings

</details>
<details>
<summary>keeps the values that you set</summary>

**Expected:** IndentWidth and AppendSemicolons give the values that were written to them

**How to fix:** Store each written field in the object. decompile reads the same storage later

</details>

**Edge cases (2)**

<details>
<summary>makes separate objects</summary>

**Expected:** a change to one object changes neither another object nor the settings for the next object

**How to fix:** Copy the settings in each call. Do not give a reference to the settings of the user

</details>
<details>
<summary>works as the Formatter of the options</summary>

**Expected:** a DecompilerOptions object takes the formatter and gives its values back

**How to fix:** Accept a DecompilerFormatter in the field Formatter and copy its values, or keep a reference to it

</details>
<!-- checks:end -->

## See also

- [`DecompilerOptions.new`](DecompilerOptions.new.md): the object that holds the formatter
- [`decompile`](decompile.md): uses the settings
