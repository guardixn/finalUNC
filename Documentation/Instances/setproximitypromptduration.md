# setproximitypromptduration

Changes how many seconds a player must hold the key of a `ProximityPrompt`. With 0, the first key press triggers it. A write to `Prompt.HoldDuration` does the same in each executor.

**Extended** | Instances | Alias: `set_proximity_prompt_duration`

## Syntax

```luau
setproximitypromptduration(Prompt: ProximityPrompt, Duration: number): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Prompt` | `ProximityPrompt` | The prompt to change |
| `Duration` | `number` | The new hold time in seconds. 0 is allowed |

## Returns

Nothing.

## Behavior

- `Prompt.HoldDuration` has the new value after the call. Other prompts do not change.
- The change exists only on your client.
- A negative number, NaN or infinity has no defined result.

## Errors

| When | What happens |
| --- | --- |
| `Prompt` is not a `ProximityPrompt` | An error |

## Example

```luau
local Prompt = Instance.new("ProximityPrompt")
Prompt.HoldDuration = 5

setproximitypromptduration(Prompt, 0)
print(Prompt.HoldDuration) --> 0
```

## Notes for executor developers

1. Check the class of argument 1.
2. Read argument 2 with `luaL_checknumber`.
3. Write the `HoldDuration` property.

Common mistakes:

- The number goes into a private table, and the property stays the same.
- 0 counts as "no value".
- The class is not checked. A write to a wrong object corrupts memory.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| changes HoldDuration | Core | HoldDuration is the number of the call, a random one with a fraction such as 3.5 | Write the HoldDuration property of the prompt. Do not keep the number in a table of your own |
| accepts 0 | Strict | HoldDuration goes from 5 to 0, so the prompt needs no hold | Do not read 0 as a missing argument. Use luaL_checknumber for argument 2 |
| changes only the prompt that you give | Strict | HoldDuration of a second prompt stays 5 | Write the member of the given object. Do not change the default value of the class |
| rejects a value that is not a ProximityPrompt | Strict | nil, a string and a table each raise an error | Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror |
| rejects an Instance of a wrong class | Strict | a Part in place of the ProximityPrompt raises an error | Check IsA("ProximityPrompt") before you write the member. A write to a wrong class corrupts memory |
<!-- checks:end -->

## See also

- [getproximitypromptduration](getproximitypromptduration.md): reads the value
- [fireproximityprompt](fireproximityprompt.md): triggers without a hold
