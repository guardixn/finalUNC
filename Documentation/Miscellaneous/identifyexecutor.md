# identifyexecutor

Returns the name and the version of the executor that runs the script. Use it in error reports, or to show the name in a menu.

**Standard** | [Miscellaneous](../README.md#miscellaneous) | Also named `getexecutorname`

## Syntax

```luau
identifyexecutor(): (string, string)
```

## Example

```luau
local Name, Version = identifyexecutor()
local Report = `Error in {Name} {Version}`

print(type(Name), type(Version)) --> string string
print(#Report > 10) --> true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Name` | `string` | The name of the executor. It is not empty. |
| `Version` | `string` | The version, in any format. |

## Behavior

- The result is the same on each call in one session.
- sUNC needs both results. The older UNC script also accepts a missing version.
- `getexecutorname` is the same function in most executors. In Real it gives only the name.

> [!TIP]
> Do not use the name to decide if a function exists. Check the function itself, because executors change.

## How to build it

Push both values with `lua_pushstring`, and return 2 from the C function. Push the version as text, because the number 1.10 becomes 1.1. Register one C function under both names.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"identifyexecutor"}}
```

**Core checks (1)**

<details>
<summary>returns a name and a version</summary>

**Expected:** two strings, and the name is not empty

**How to fix:** Push two values with lua\_pushstring and return 2 from the C function. Push the version as text, not as a number

</details>

**Edge cases (3)**

<details>
<summary>gives the same result on each call</summary>

**Expected:** ten calls return the same name and the same version

**How to fix:** Store both strings one time when the executor starts. Do not make them from a random value or from the clock

</details>
<details>
<summary>ignores arguments</summary>

**Expected:** a call with an argument returns the same name

**How to fix:** Push the stored name. Do not return the value at stack index 1, which is the argument of the script

</details>
<details>
<summary>both names agree</summary>

**Expected:** identifyexecutor and getexecutorname return the same name

**How to fix:** Register one C function under both names, so a new version cannot change only one of them

</details>
<!-- checks:end -->

## See also

- [gethwid](gethwid.md) identifies the user
