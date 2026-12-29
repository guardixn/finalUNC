# DecompilerFormatter.new

Makes an object with format settings for the text of `decompile`. Use it to share one format between several `DecompilerOptions` objects.

**Optional** | Scripts

## Syntax

```luau
DecompilerFormatter.new(): DecompilerFormatter
```

## Parameters

This function has no parameters.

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

## Errors

No source defines the errors.

## Example

```luau
local Options = DecompilerOptions.new()
local Formatter = DecompilerFormatter.new()

Formatter.IndentWidth = 2
Options.Formatter = Formatter

print(Options.Formatter.IndentWidth) -- 2
```

## Notes for executor developers

Copy the format settings of the user into a new object for each call. Keep the types: a number from a settings file must be a number here, not a string.

> [!WARNING]
> Check the type of a value that a script assigns to `Options.Formatter`. With another userdata in this field, `decompile` reads wrong memory.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| has the documented fields | Core | IndentWidth and ColumnLimit are numbers, AppendSemicolons and EmitParameterTypes are booleans | Copy every format setting into the new object with its type. Numbers must not arrive as strings |
| keeps the values that you set | Core | IndentWidth and AppendSemicolons give the values that were written to them | Store each written field in the object. decompile reads the same storage later |
| makes separate objects | Strict | a change to one object changes neither another object nor the settings for the next object | Copy the settings in each call. Do not give a reference to the settings of the user |
| works as the Formatter of the options | Strict | a DecompilerOptions object takes the formatter and gives its values back | Accept a DecompilerFormatter in the field Formatter and copy its values, or keep a reference to it |
<!-- checks:end -->

## See also

- [`DecompilerOptions.new`](DecompilerOptions.new.md): the object that holds the formatter
- [`decompile`](decompile.md): uses the settings
