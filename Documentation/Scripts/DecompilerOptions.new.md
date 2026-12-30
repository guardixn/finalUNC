# DecompilerOptions.new

Makes an options object for `decompile`. It starts with the settings of the user, so you change only the fields that you need.

**Optional** | [Scripts](../README.md#scripts)

## Syntax

```luau
DecompilerOptions.new(): DecompilerOptions
```

## Example

```luau
local Options = DecompilerOptions.new()

Options.Inliner = true
Options.Formatter.AppendSemicolons = true

local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(string.find(decompile(Animate, Options), ";", 1, true) ~= nil) -- true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Options` | `DecompilerOptions` | A new object with the fields below |

## Behavior

| Field | Type | Effect when it is on |
| --- | --- | --- |
| `SmartVariableRenamer` | `boolean` | Local variables get names from their use |
| `FunctionDeclarations` | `boolean` | Writes `function Name()` where possible |
| `ConstantFolding` | `boolean` | Calculates constant expressions |
| `ConditionSimplifier` | `boolean` | Removes comparisons that are not needed |
| `Inliner` | `boolean` | Replaces temporary variables with their values |
| `RecoverInlinedCalls` | `boolean` | Restores calls that the compiler inlined |
| `TypeInference` | `boolean` | Finds the types of variables |
| `StringInterpolation` | `boolean` | Writes format calls as backtick strings |
| `KnownConstants` | `boolean` | Writes names such as `math.pi` for known numbers |
| `Formatter` | `DecompilerFormatter` | Holds the format settings |

- The first values come from the settings of the user, so there is no fixed default.
- Each call gives a separate object with its own `Formatter`.
- A change to the object does not change the settings of the user.

## How to build it

Allocate a new object, copy each setting into it, and make a new `DecompilerFormatter` for the field `Formatter`.

> [!WARNING]
> A reference to the settings of the user is not enough. One script then changes the result of all other scripts.

Copy the options when `decompile` starts its work on another thread. The script can change the object while the work runs.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"DecompilerOptions.new"}}
```

**Core checks (2)**

<details>
<summary>has the documented fields</summary>

**Expected:** each switch is a boolean, and Formatter has a number in IndentWidth

**How to fix:** Copy every switch of the current settings into the new object, and make a DecompilerFormatter for the field Formatter

</details>
<details>
<summary>keeps the values that you set</summary>

**Expected:** each switch gives the opposite value after you write the opposite value

**How to fix:** Store each written switch under its own name in the object. A write must not go to another switch

</details>

**Edge cases (2)**

<details>
<summary>makes separate objects</summary>

**Expected:** a change to one object changes neither another object nor the settings for the next object

**How to fix:** Copy the settings in each call, with a new Formatter too. Do not give a reference to the settings of the user

</details>
<details>
<summary>decompile uses the options</summary>

**Expected:** the text has more semicolons when Formatter.AppendSemicolons is true

**How to fix:** Read the options object in argument 2 of decompile. Do not use only the settings of the user

</details>
<!-- checks:end -->

## See also

- [`decompile`](decompile.md): takes the options as argument 2
- [`DecompilerFormatter.new`](DecompilerFormatter.new.md): makes a format object alone
- [`SaveInstanceOptions.new`](SaveInstanceOptions.new.md): holds these options too, for the source in the file
