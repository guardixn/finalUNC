# getproximitypromptduration

Returns how many seconds a player must hold the key of a `ProximityPrompt`. `Prompt.HoldDuration` gives the same value in each executor.

**Optional** | [Instances](../README.md#instances) | Also named `get_proximity_prompt_duration`

## Syntax

```luau
getproximitypromptduration(Prompt: ProximityPrompt): number
```

## Example

```luau
local Prompt = Instance.new("ProximityPrompt")
Prompt.HoldDuration = 2.5

print(getproximitypromptduration(Prompt)) --> 2.5
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Prompt` | `ProximityPrompt` | The prompt to read |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Duration` | `number` | The value of `Prompt.HoldDuration` in seconds. A new prompt gives 0 |

## Behavior

- Each call reads the current value.
- The prompt does not need a parent.

## Errors

| When | What happens |
| --- | --- |
| `Prompt` is not a `ProximityPrompt` | An error |

## How to build it

1. Check the class of the argument.
2. Read the `HoldDuration` member. The engine stores it as a 32-bit float.
3. Push it with `lua_pushnumber`.

Common mistakes:

- A constant 0 comes back.
- The value becomes an integer, so 0.5 turns into 0.
- The class is not checked, so the memory of another object type is read.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getproximitypromptduration"}}
```

**Core checks (1)**

<details>
<summary>returns HoldDuration</summary>

**Expected:** the number that this check wrote to HoldDuration, a random one with a fraction such as 7.25

**How to fix:** Read the HoldDuration property of the prompt and push it as a number. Do not return the default of 0

</details>

**Edge cases (2)**

<details>
<summary>follows a change of HoldDuration</summary>

**Expected:** 0 for a new prompt, and 0.5 after HoldDuration = 0.5

**How to fix:** Read the property on each call. Do not keep the first value, and do not round it to a whole number

</details>
<details>
<summary>rejects a value that is not a ProximityPrompt</summary>

**Expected:** a Part, nil and a string each raise an error

**How to fix:** Check the Instance tag and then IsA("ProximityPrompt") before you read the member

</details>
<!-- checks:end -->

## See also

- [setproximitypromptduration](setproximitypromptduration.md): writes the value
- [fireproximityprompt](fireproximityprompt.md): triggers without a hold
