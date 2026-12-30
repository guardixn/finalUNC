# getfpscap

Returns the frame rate limit that is set now. A script needs it to restore the limit of the user after a change.

**Extended** | [Miscellaneous](../README.md#miscellaneous) | Also named `get_fps_cap`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Real, Athena, Lynx, Solara, Potassium and Wave have it.

## Syntax

```luau
getfpscap(): number
```

## Example

```luau
local Old = getfpscap()

setfpscap(45)
print(getfpscap()) --> 45
setfpscap(Old)
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Fps` | `number` | The limit in frames per second. |

## Behavior

- The result is the limit, not the measured frame rate.
- After `setfpscap(0)`, the result can be 0, infinity or a very large number.

## How to build it

Read the place that [setfpscap](setfpscap.md) writes. If you store the frame interval, return `1 / Interval`. Return 0 when there is no limit, so that a script can give the result back to `setfpscap`.

Do not return the measured rate. An older Wave page describes the function in that way, but then a script cannot restore the limit.

The checks also look if the game slows down after `setfpscap(30)`. Two functions that only share a number are not a limit, and then the result is skipped.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getfpscap"}}
```

**Core checks (1)**

<details>
<summary>gives the value from setfpscap</summary>

**Expected:** the number from setfpscap for two different caps, and setfpscap(30) really slows the game down

**How to fix:** Read the same place that setfpscap writes, convert the frame interval back with 1 / Interval, and push the result with lua\_pushnumber

</details>

**Edge cases (2)**

<details>
<summary>the old cap is gone after setfpscap(0)</summary>

**Expected:** after setfpscap(0) the result is a number, such as 0 or infinity, but not the old cap of 53

**How to fix:** Store the new state also when the cap is removed. Return 0 for no cap, which is the value that a script gives to setfpscap

</details>
<details>
<summary>is the cap and not the measured rate</summary>

**Expected:** the value stays exactly the same for a quarter of a second

**How to fix:** Return the stored cap. The measured rate changes in each frame, such as 36.8 and then 37.1, and belongs to another function

</details>
<!-- checks:end -->

## See also

- [setfpscap](setfpscap.md)
