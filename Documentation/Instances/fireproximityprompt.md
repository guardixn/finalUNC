# fireproximityprompt

Triggers a `ProximityPrompt` at once. No key is held, and the distance does not matter.

**Standard** | Instances | Alias: `fire_proximity_prompt`

## Syntax

```luau
fireproximityprompt(Prompt: ProximityPrompt): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Prompt` | `ProximityPrompt` | The prompt to trigger |

## Returns

Nothing.

## Behavior

- `Triggered` fires one time for each call, with `Players.LocalPlayer` as the only argument.
- `ProximityPromptService.PromptTriggered` fires too, with the prompt and the player. A game can handle all its prompts there.
- `HoldDuration`, `MaxActivationDistance` and `RequiresLineOfSight` do not stop it, and none of them changes.
- The trigger also reaches the server, so the game reacts as if you held the key.
- `TriggerEnded` can follow or not. Executors differ. With a real key, it fires when the player lets go of the key.
- For a prompt with `Enabled = false`, no document says what happens. finalUNC writes the result as a note.
- With deferred signals, the connected functions run shortly after the call and not inside it.

## Errors

| When | What happens |
| --- | --- |
| `Prompt` is not a `ProximityPrompt` | An error |

## Example

```luau
local Part = Instance.new("Part")
Part.Anchored = true
Part.Position = Vector3.new(0, 5000, 0)
Part.Parent = workspace

local Prompt = Instance.new("ProximityPrompt")
Prompt.HoldDuration = 10
Prompt.Parent = Part
Prompt.Triggered:Connect(function(Player)
    print("triggered", Player == game:GetService("Players").LocalPlayer)
end)

fireproximityprompt(Prompt) --> triggered true
```

## Notes for executor developers

1. Check the class of the argument.
2. Call the native function that the engine runs after a complete hold. Executor developers know it as `RBX::ProximityPrompt::onTriggered`.
3. Make sure that `Triggered` passes `Players.LocalPlayer`, and that the server gets the trigger.

Common mistakes:

- `InputHoldBegin`, a wait and `InputHoldEnd`. This is a real hold: it takes time, and it does nothing for a prompt that is not on the screen. We tried it in Studio.
- `HoldDuration` and the other limits are lowered, the camera turns to the prompt, and `InputHoldBegin` triggers it. In Studio, this works for a prompt at any distance, also on the server. But a `Changed` handler sees each write, and the user sees the camera jump.
- `Enabled` is set to true for a disabled prompt.
- The native function runs and the signal is fired too, so each connected function runs two times.

> [!WARNING]
> Do not write this function in Luau. The server gets nothing from a loop over `getconnections`, and game scripts can see property writes.

## What finalUNC checks

One check fires a far prompt with a hold time of 60 seconds and watches its properties. A function that lowers the limits of the prompt first fails it.

In the finalUNC lobby, the server counts the triggers of its own prompts and tells finalUNC the number. A note says if it also accepted a prompt with a hold time and one that is out of range.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| fires Triggered with the local player | Core | Triggered fires for a prompt near the player, and its argument is Players.LocalPlayer | Call the native function that the engine runs after a complete hold, RBX::ProximityPrompt::onTriggered. If the argument is nil, the function did not get the local player |
| ignores HoldDuration | Core | Triggered fires in less than 3 seconds for a prompt with a HoldDuration of 60 seconds | Do not call InputHoldBegin and wait, because that is a real hold. Call the native function that runs after the hold |
| ignores distance and line of sight | Core | Triggered fires for a prompt that is 10000 studs above the map, with MaxActivationDistance 1 and RequiresLineOfSight on | Do not move the camera or the character, and do not send a key press. Those paths need a prompt that is visible and in range |
| writes no property | Core | the event fires for a far prompt with a HoldDuration of 60 seconds, and no property of the prompt changes, not even for a short time | Do not set HoldDuration, MaxActivationDistance, RequiresLineOfSight or Parent and then call InputHoldBegin. A Changed handler of the game sees each write, also when you restore the value, and your user sees the camera turn |
| reaches the server | Core | in the lobby, the server counts a trigger of its own prompt that needs no hold | Use the trigger function of the engine, which also sends TriggeredActionReplicated. firesignal and a loop over getconnections run only the functions of the client |
| one call fires one Triggered | Strict | the first call gives one event, and the second call gives one more | Use only one path to fire the event. A native call plus firesignal gives two events. Do not keep a flag that stops the second call |
| fires PromptTriggered of the service | Strict | ProximityPromptService.PromptTriggered fires one time with the prompt and the local player, as it does for a real key | Call the trigger function of the engine. A game can handle all prompts in one function of ProximityPromptService, and firesignal(Prompt.Triggered) does not reach it |
| wakes a thread that waits for the event | Strict | Triggered:Wait() returns Players.LocalPlayer | Fire the engine signal. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing |
| leaves a disabled prompt disabled | Strict | Enabled stays false during and after the call. The event can fire or not, because no public source defines it | Do not set Enabled to true for the call. A Changed handler of the game sees it, and an error in between leaves the prompt enabled |
| rejects a value that is not a ProximityPrompt | Strict | nil, a string and a table each raise an error | Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror |
| rejects an Instance of a wrong class | Strict | a Part in place of the ProximityPrompt raises an error | Check IsA("ProximityPrompt") before you cast the pointer. The native function reads and calls members that a Part does not have, and that can crash the client |
<!-- checks:end -->

## See also

- [getproximitypromptduration](getproximitypromptduration.md): reads the hold time
- [fireclickdetector](fireclickdetector.md) and [firetouchinterest](firetouchinterest.md): the same idea for clicks and touches
