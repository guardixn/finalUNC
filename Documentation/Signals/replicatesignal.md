# replicatesignal

Sends a signal and its values to the server. The server then acts as if the engine of your client sent the event, for example after a real click.

**Standard** | [Signals](../README.md#signals) | Also named `replicate_signal`, `replicateevent`

## Syntax

```luau
replicatesignal(Signal: RBXScriptSignal, ...: any): ()
```

## Example

```luau
local Player = game:GetService("Players").LocalPlayer
local Detector = workspace:FindFirstChildWhichIsA("ClickDetector", true)

if Detector then
    replicatesignal(Detector.MouseActionReplicated, Player, 0) -- the server sees a click
    print(pcall(replicatesignal, Detector.MouseActionReplicated)) --> false and an error about the values
    print((pcall(replicatesignal, Detector.ChildAdded, Player))) --> false
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | A signal that the client can send to the server |
| `...` | `any` | The values of the event. Their number and types must match the event |

## Behavior

- Only some events go to the server, such as `GuiObject.MouseWheelForward`, `GuiButton.MouseButton1Click` and `ClickDetector.MouseActionReplicated`. Ask [cansignalreplicate](cansignalreplicate.md) first.
- Use an instance that the server knows. For one that only your client has, the call can do nothing or raise an error.
- The server can still ignore the event.
- The functions that are connected on your client can also run. Executors differ.

> [!WARNING]
> Some of these events have a real effect in the game. `Player.Kill` kills your character.

## Errors

| When | What happens |
| --- | --- |
| The signal cannot go to the server | An error |
| There are too few values | An error |
| A value has a wrong type | An error |
| There are too many values | An error in most executors. Real drops the extra ones |

## How to build it

1. Read the flag for replication to the server from the event descriptor. Raise an error if it is not set.
2. Compare the number of values with the signature before you convert anything.
3. Convert each value to the type of its parameter. Raise an error if that fails.
4. Send the event with the replicator of the client.

Common mistakes:

- Too few values are read past the end of the stack. Too many are written past the end of the argument array. Both can crash the client.
- A text such as `Frame.MouseWheelForward` is looked up. The event belongs to `GuiObject`, and `Frame` inherits it.
- The connected functions run on the client, and nothing is sent. This is what [firesignal](firesignal.md) does.

## What finalUNC checks

In the finalUNC lobby, the server picks two numbers and says if they arrive with an event of its own Frame. It also counts the clicks of its ClickDetector. In other games no script can see if something arrives, so the main checks look for wrong answers and are skipped if there is none.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"replicatesignal"}}
```

**Core checks (4)**

<details>
<summary>accepts a signal that replicates</summary>

**Expected:** Frame.MouseWheelForward with two whole numbers raises no error. Outside the lobby, an error about the Frame is allowed, because the server does not know it

**How to fix:** Read the replication flag from the event descriptor. GuiObject owns this event, so a lookup with the class name Frame does not find it. Do not raise the same error for each call

</details>
<details>
<summary>values reach the server</summary>

**Expected:** in the lobby, the server gets MouseWheelForward of its own Frame with the two numbers that it picked

**How to fix:** Send the event with the replicator of the client, as the engine does for real input. A local call of the event stays on the client

</details>
<details>
<summary>rejects a signal that cannot replicate</summary>

**Expected:** Folder.ChildAdded with a correct value raises an error

**How to fix:** Raise an error when the event descriptor does not allow client to server replication. Do not run the local functions instead

</details>
<details>
<summary>rejects missing values</summary>

**Expected:** Frame.MouseWheelForward raises an error with no value and with one value, because it needs two

**How to fix:** Compare lua\_gettop minus one with the parameter count of the event signature before you convert the values

</details>

**Edge cases (4)**

<details>
<summary>clicks a ClickDetector of the server</summary>

**Expected:** in the lobby, MouseActionReplicated with (LocalPlayer, 0) gives the server one more MouseClick

**How to fix:** Accept hidden events too, and convert a Player to a shared pointer to the instance before you send it

</details>
<details>
<summary>rejects values of a wrong type</summary>

**Expected:** a word and a table raise an error for an event that needs two numbers

**How to fix:** Convert each value to the type in the event signature, and raise an error if the conversion fails. Do not send a default value such as 0

</details>
<details>
<summary>rejects an event with free values</summary>

**Expected:** BindableEvent.Event raises an error, because it never goes to the server

**How to fix:** Check the replication flag for each event, also for events that accept any values

</details>
<details>
<summary>survives too many values</summary>

**Expected:** five values for an event that needs two raise an error or lose the last three. The client does not crash, and the next call is checked again

**How to fix:** Raise an error if the value count is not the parameter count, or stop at the parameter count. If you copy more values than the signature has, you write past the argument array

</details>
<!-- checks:end -->

## See also

- [cansignalreplicate](cansignalreplicate.md): tests a signal
- [getsignalargumentsinfo](getsignalargumentsinfo.md): shows the values of an event
- [fireclickdetector](../Instances/fireclickdetector.md): a click with the local part
