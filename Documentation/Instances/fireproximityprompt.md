# fireproximityprompt

Triggers a `ProximityPrompt` at once. No key is held, and the distance does not matter.

**Standard** | [Instances](../README.md#instances) | Also named `fire_proximity_prompt`

## Syntax

```luau
fireproximityprompt(Prompt: ProximityPrompt): ()
```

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

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Prompt` | `ProximityPrompt` | The prompt to trigger |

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

## How to build it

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

In the finalUNC lobby, the trigger must reach the game server. A note says if it also accepted a prompt with a hold time and one that is out of range.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"fireproximityprompt"}}
```

**Core checks (5)**

<details>
<summary>fires Triggered with the local player</summary>

**Expected:** Triggered fires for a prompt near the player, and its argument is Players.LocalPlayer

**How to fix:** Call the native function that the engine runs after a complete hold, RBX::ProximityPrompt::onTriggered. If the argument is nil, the function did not get the local player

</details>
<details>
<summary>ignores HoldDuration</summary>

**Expected:** Triggered fires in less than 3 seconds for a prompt with a HoldDuration of 60 seconds

**How to fix:** Do not call InputHoldBegin and wait, because that is a real hold. Call the native function that runs after the hold

</details>
<details>
<summary>ignores distance and line of sight</summary>

**Expected:** Triggered fires for a prompt that is 10000 studs above the map, with MaxActivationDistance 1 and RequiresLineOfSight on

**How to fix:** Do not move the camera or the character, and do not send a key press. Those paths need a prompt that is visible and in range

</details>
<details>
<summary>writes no property</summary>

**Expected:** the event fires for a far prompt with a HoldDuration of 60 seconds, and no property of the prompt changes, not even for a short time

**How to fix:** Do not set HoldDuration, MaxActivationDistance, RequiresLineOfSight or Parent and then call InputHoldBegin. A Changed handler of the game sees each write, also when you restore the value, and your user sees the camera turn

</details>
<details>
<summary>reaches the server</summary>

**Expected:** in the lobby, the trigger of a prompt that needs no hold reaches the game server

**How to fix:** Use the trigger function of the engine, which also sends TriggeredActionReplicated. firesignal and a loop over getconnections run only the functions of the client

</details>

**Edge cases (8)**

<details>
<summary>one call fires one Triggered</summary>

**Expected:** the first call gives one event, and the second call gives one more

**How to fix:** Use only one path to fire the event. A native call plus firesignal gives two events. Do not keep a flag that stops the second call

</details>
<details>
<summary>fires PromptTriggered of the service</summary>

**Expected:** ProximityPromptService.PromptTriggered fires one time with the prompt and the local player, as it does for a real key

**How to fix:** Call the trigger function of the engine. A game can handle all prompts in one function of ProximityPromptService, and firesignal(Prompt.Triggered) does not reach it

</details>
<details>
<summary>works for a prompt in an Attachment</summary>

**Expected:** Triggered fires for a ProximityPrompt whose parent is an Attachment

**How to fix:** Do not read the parent as a BasePart. A prompt can also be in an Attachment or in a Model

</details>
<details>
<summary>wakes a thread that waits for the event</summary>

**Expected:** Triggered:Wait() returns Players.LocalPlayer

**How to fix:** Fire the engine signal. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing

</details>
<details>
<summary>leaves a disabled prompt disabled</summary>

**Expected:** Enabled stays false during and after the call. The event can fire or not, because no public source defines it

**How to fix:** Do not set Enabled to true for the call. A Changed handler of the game sees it, and an error in between leaves the prompt enabled

</details>
<details>
<summary>rejects a value that is not a ProximityPrompt</summary>

**Expected:** nil, a string and a table each raise an error

**How to fix:** Check the userdata tag of argument 1 before you read the pointer, and call luaL\_argerror

</details>
<details>
<summary>rejects an Instance of a wrong class</summary>

**Expected:** a Part in place of the ProximityPrompt raises an error

**How to fix:** Check IsA("ProximityPrompt") before you cast the pointer. The native function reads and calls members that a Part does not have, and that can crash the client

</details>
<details>
<summary>fires ten prompts in one frame</summary>

**Expected:** ten calls for ten prompts in a row give each prompt exactly one Triggered

**How to fix:** Finish each call on its own. If you keep one current prompt until the next frame, only the last prompt fires

</details>
<!-- checks:end -->

## See also

- [getproximitypromptduration](getproximitypromptduration.md): reads the hold time
- [fireclickdetector](fireclickdetector.md) and [firetouchinterest](firetouchinterest.md): the same idea for clicks and touches
