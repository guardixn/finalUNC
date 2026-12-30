# setproximitypromptduration

Changes how many seconds a player must hold the key of a `ProximityPrompt`. With 0, the first key press triggers it. A write to `Prompt.HoldDuration` does the same in each executor.

**Optional** | [Instances](../README.md#instances) | Also named `set_proximity_prompt_duration`

## Syntax

```luau
setproximitypromptduration(Prompt: ProximityPrompt, Duration: number): ()
```

## Example

```luau
local Prompt = Instance.new("ProximityPrompt")
Prompt.HoldDuration = 5

setproximitypromptduration(Prompt, 0)
print(Prompt.HoldDuration) --> 0
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Prompt` | `ProximityPrompt` | The prompt to change |
| `Duration` | `number` | The new hold time in seconds. 0 is allowed |

## Behavior

- `Prompt.HoldDuration` has the new value after the call. Other prompts do not change.
- The change exists only on your client.
- A negative number, NaN or infinity has no defined result.

## Errors

| When | What happens |
| --- | --- |
| `Prompt` is not a `ProximityPrompt` | An error |

## How to build it

1. Check the class of argument 1.
2. Read argument 2 with `luaL_checknumber`.
3. Write the `HoldDuration` property.

Common mistakes:

- The number goes into a private table, and the property stays the same.
- 0 counts as "no value".
- The class is not checked. A write to a wrong object corrupts memory.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"setproximitypromptduration"}}
```

**Core checks (1)**

<details>
<summary>changes HoldDuration</summary>

**Expected:** HoldDuration is the number of the call, a random one with a fraction such as 3.5

**How to fix:** Write the HoldDuration property of the prompt. Do not keep the number in a table of your own

</details>

**Edge cases (4)**

<details>
<summary>accepts 0</summary>

**Expected:** HoldDuration goes from 5 to 0, so the prompt needs no hold

**How to fix:** Do not read 0 as a missing argument. Use luaL\_checknumber for argument 2

</details>
<details>
<summary>changes only the prompt that you give</summary>

**Expected:** HoldDuration of a second prompt stays 5

**How to fix:** Write the member of the given object. Do not change the default value of the class

</details>
<details>
<summary>rejects a value that is not a ProximityPrompt</summary>

**Expected:** nil, a string and a table each raise an error

**How to fix:** Check the userdata tag of argument 1 before you read the pointer, and call luaL\_argerror

</details>
<details>
<summary>rejects an Instance of a wrong class</summary>

**Expected:** a Part in place of the ProximityPrompt raises an error

**How to fix:** Check IsA("ProximityPrompt") before you write the member. A write to a wrong class corrupts memory

</details>
<!-- checks:end -->

## See also

- [getproximitypromptduration](getproximitypromptduration.md): reads the value
- [fireproximityprompt](fireproximityprompt.md): triggers without a hold
