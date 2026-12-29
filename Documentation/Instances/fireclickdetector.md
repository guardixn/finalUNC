# fireclickdetector

Fires an event of a `ClickDetector` as if the local player clicked it. The player can be anywhere, and the mouse does not move.

**Standard** | Instances | Alias: `fire_click_detector`

## Syntax

```luau
fireclickdetector(Detector: ClickDetector, Distance: number?, Event: string?): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Detector` | `ClickDetector` | The detector to fire |
| `Distance` | `number?` | The distance that the engine gets for the click. Leave it out if you do not need it |
| `Event` | `string?` | `"MouseClick"` (default), `"RightMouseClick"`, `"MouseHoverEnter"` or `"MouseHoverLeave"` |

## Returns

Nothing.

## Behavior

- One call fires one event, one time, with `Players.LocalPlayer` as the only argument. A real click does the same when the button goes up.
- Without `Distance`, the detector fires from each place in the map. sUNC calls the default infinite, and Volt, Real and Athena say 0. You see no difference.
- With a `Distance` above `MaxActivationDistance`, executors differ.
- No property of the detector changes.
- A click also reaches the server, so the game reacts as if you clicked.
- With deferred signals, the connected functions run shortly after the call and not inside it.

## Errors

| When | What happens |
| --- | --- |
| `Detector` is not a `ClickDetector` | An error |
| `Event` has an unknown name | An error in Lynx. Real does nothing |

## Example

```luau
local Detector = Instance.new("ClickDetector")

Detector.MouseClick:Connect(function(Player)
    print("left click", Player == game:GetService("Players").LocalPlayer)
end)
Detector.RightMouseClick:Connect(function()
    print("right click")
end)

fireclickdetector(Detector) --> left click true
fireclickdetector(Detector, 0, "RightMouseClick") --> right click
```

## Notes for executor developers

1. Check the class of argument 1. Read the distance with `luaL_optnumber` and the event with `luaL_optstring`.
2. Get the C++ object of `Players.LocalPlayer`.
3. Call the native function of `RBX::ClickDetector` for this event. `fireMouseClick` takes the detector, the distance and the player. The two hover functions have no distance.

Common mistakes:

- `MaxActivationDistance` is set to a large number and restored. A `Changed` handler sees both writes.
- The camera moves and mouse input is sent. This needs the window focus and fails at a large distance.
- The third argument is ignored, or all four events fire.

> [!WARNING]
> Do not write this function in Luau. A loop over `getconnections` does not wake a thread in `MouseClick:Wait()`, and the server gets nothing.

## What finalUNC checks

In the finalUNC lobby, the server has its own detector, counts each click and tells finalUNC the number. This proves that your click arrived.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| fires MouseClick with the local player | Core | MouseClick fires for a detector near the player, and its argument is Players.LocalPlayer | Call the native function RBX::ClickDetector::fireMouseClick with the distance and with the C++ object of Players.LocalPlayer |
| works when the player is not in range | Core | MouseClick fires for a detector that is 10000 studs above the map, with MaxActivationDistance 10 | Do not measure the distance from the character. If the caller gives no distance, use a value that the engine accepts for each detector, such as 0 |
| reaches the server | Core | in the lobby, the server counts a MouseClick of its own ClickDetector | Use the click function of the engine, which also sends MouseActionReplicated. firesignal and a loop over getconnections run only the functions of the client |
| RightMouseClick fires only that event | Strict | the third argument RightMouseClick fires RightMouseClick one time, and no other event | Read argument 3 with luaL_optstring, compare it with each event name, and call the native function for a right click |
| MouseHoverEnter fires only that event | Strict | the third argument MouseHoverEnter fires MouseHoverEnter one time, and no other event | Call the native hover function. It takes only the player and no distance, so it needs its own function type |
| MouseHoverLeave fires only that event | Strict | the third argument MouseHoverLeave fires MouseHoverLeave one time, and no other event | Call the native function for the end of a hover. Do not fire MouseHoverEnter first |
| one call fires one MouseClick | Strict | a call with no event name fires MouseClick exactly one time, and no other event | Use only one path to fire the event. A native call plus a loop over the connections runs each handler two times |
| each call fires again | Strict | three calls give three MouseClick events | Do not add a cooldown, and do not disconnect or disable the connections after the first call |
| nil as the distance uses the default | Strict | (Detector, nil, "RightMouseClick") fires RightMouseClick and raises no error | Use luaL_optnumber for argument 2. luaL_checknumber raises an error for nil |
| works for a detector with no parent | Strict | MouseClick fires for a ClickDetector that is not in the game tree | Do not read the position of the parent part. The native function needs only the detector, the distance and the player |
| wakes a thread that waits for the event | Strict | MouseClick:Wait() returns Players.LocalPlayer | Fire the engine signal. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing |
| writes no property | Strict | no property of the detector changes during the call, and its part does not move | Give the distance to the native function as an argument. If you set MaxActivationDistance or Parent and then restore it, a Changed handler of the game sees it |
| rejects a value that is not a ClickDetector | Strict | nil, a string and a table each raise an error | Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror |
| rejects an Instance of a wrong class | Strict | a Part in place of the ClickDetector raises an error | Check IsA("ClickDetector") before you cast the pointer. The native function reads and calls members that a Part does not have, and that can crash the client |
<!-- checks:end -->

## See also

- [fireproximityprompt](fireproximityprompt.md) and [firetouchinterest](firetouchinterest.md): the same idea for prompts and touches
- [replicatesignal](../Signals/replicatesignal.md): sends the event to the server without the local part
