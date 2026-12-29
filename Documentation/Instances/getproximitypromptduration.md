# getproximitypromptduration

Returns how many seconds a player must hold the key of a `ProximityPrompt`. `Prompt.HoldDuration` gives the same value in each executor.

**Extended** | Instances | Alias: `get_proximity_prompt_duration`

## Syntax

```luau
getproximitypromptduration(Prompt: ProximityPrompt): number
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

## Example

```luau
local Prompt = Instance.new("ProximityPrompt")
Prompt.HoldDuration = 2.5

print(getproximitypromptduration(Prompt)) --> 2.5
```

## Notes for executor developers

1. Check the class of the argument.
2. Read the `HoldDuration` member. The engine stores it as a 32-bit float.
3. Push it with `lua_pushnumber`.

Common mistakes:

- A constant 0 comes back.
- The value becomes an integer, so 0.5 turns into 0.
- The class is not checked, so the memory of another object type is read.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns HoldDuration | Core | the number that this check wrote to HoldDuration, a random one with a fraction such as 7.25 | Read the HoldDuration property of the prompt and push it as a number. Do not return the default of 0 |
| follows a change of HoldDuration | Strict | 0 for a new prompt, and 0.5 after HoldDuration = 0.5 | Read the property on each call. Do not keep the first value, and do not round it to a whole number |
| rejects a value that is not a ProximityPrompt | Strict | a Part, nil and a string each raise an error | Check the Instance tag and then IsA("ProximityPrompt") before you read the member |
<!-- checks:end -->

## See also

- [setproximitypromptduration](setproximitypromptduration.md): writes the value
- [fireproximityprompt](fireproximityprompt.md): triggers without a hold
