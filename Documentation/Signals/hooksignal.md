# hooksignal

Puts your function between a signal and its connections. It sees each call first and decides if the connected function runs.

**Optional** | [Signals](../README.md#signals) | Also named `hook_signal`

## Syntax

```luau
type SignalInfo = {
    Connection: Connection,
    Function: ((...any) -> ...any)?,
    Index: number?
}

hooksignal(Signal: RBXScriptSignal, Hook: (Info: SignalInfo, ...any) -> boolean): ()
```

## Example

```luau
local Value = Instance.new("NumberValue")

Value.Changed:Connect(function(New)
    print("Changed to", New)
end)

hooksignal(Value.Changed, function(Info, New)
    return New < 10
end)

Value.Value = 5
task.wait() --> Changed to 5
Value.Value = 50
task.wait() -- the function does not run
restoresignal(Value.Changed)
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal to hook |
| `Hook` | `(Info: SignalInfo, ...any) -> boolean` | Runs before each connected function. `true` lets that function run, `false` blocks it |

## Returns

Nothing in Synapse X V3. Athena returns `true`, and Lynx returns a function that calls the original.

`Info` tells the hook about the call. The values of the event come after it.

| Field | Type | Description |
| --- | --- | --- |
| `Connection` | [Connection](Connection.md) | The connection that is about to run. In Athena and Lynx it can be the `RBXScriptConnection` |
| `Function` | `function?` | The connected function. Nil for a thread in `Signal:Wait()` |
| `Index` | `number?` | The position of the connection, from 0 or from 1. Athena does not have it |

## Behavior

- The hook runs one time for each Luau connection, and its answer counts only for that connection.
- It stays until [restoresignal](restoresignal.md) removes it.
- Only this event of this instance is hooked. Engine and CoreScript connections are not.
- After `true`, Synapse X V3 and Lynx pass extra results of the hook to the function in place of the event values. Athena does not.
- A hook that returns nothing blocks the call.
- In Lynx, a second hook on the same signal raises an error, and connections that are made later are not hooked.

> [!WARNING]
> Return `true` or `false` in each case, and do not yield in the hook. Athena runs the original function if the hook yields or raises an error.

## Errors

| When | What happens |
| --- | --- |
| `Signal` is not a signal of the engine | An error in Athena and Lynx |
| `Hook` is not a function | An error in Athena |

## How to build it

1. Store the hook under the instance pointer and the event descriptor. All instances of a class share the descriptor.
2. Walk the Luau slots of the signal. Save the function and the call function of each one, then replace the call function.
3. In the replacement, push the info table and the event values, and call the hook with the identity of its own script.
4. Read the first result by its index. The value on the top of the stack is the last result.
5. If it is true, run the saved function.

Common mistakes:

- The hook is freed after the first event.
- `Info.Function` is your replacement and not the original.
- You add your own connection and leave the originals active, so they run anyway.
- The hook makes one decision for the whole signal.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"hooksignal"}}
```

**Core checks (4)**

<details>
<summary>calls the hook with the info and the event values</summary>

**Expected:** for NumberValue.Value = 5, the hook gets an info value first and then 5

**How to fix:** Replace the call of each Luau slot of this signal. Push the info table first, then the values of the event

</details>
<details>
<summary>false blocks the connection</summary>

**Expected:** the hook runs and returns false, so the connected function does not run

**How to fix:** Call the original function only after the hook returned true. If you add your own connection and leave the original active, the original still runs

</details>
<details>
<summary>true runs the connection with the event values</summary>

**Expected:** the hook returns true, so the connected function runs one time with 5

**How to fix:** After the hook returns true, run the original function one time with the values of the event. Do not pass the info table to it

</details>
<details>
<summary>stays active after the first event</summary>

**Expected:** two events call the hook two times and the connected function two times

**How to fix:** Keep the slot replaced and keep the reference to the hook until restoresignal. Do not free the reference after the first call

</details>

**Edge cases (8)**

<details>
<summary>decides for each connection</summary>

**Expected:** with two connections, the hook runs two times and lets only the first function run

**How to fix:** Call the hook one time for each Luau slot and use its answer only for that slot. Do not make one decision for the whole signal

</details>
<details>
<summary>Info.Function is the connected function</summary>

**Expected:** Info.Function is the same function object that the script gave to Connect

**How to fix:** Save the closure reference of the slot before you replace its call, and push that reference. Do not push your own replacement

</details>
<details>
<summary>Info.Connection is the connection</summary>

**Expected:** Info.Connection is an object of getconnections with the connected Function, or the RBXScriptConnection from Connect

**How to fix:** Make the same Connection object for the slot that getconnections makes, and put it in the info table

</details>
<details>
<summary>Info.Index is the position of the connection</summary>

**Expected:** if the info has Index, it is 0 or 1 for the only connection of a signal

**How to fix:** Count the slots during the dispatch and put the number in the info table. You can also leave the field out, as Athena does

</details>
<details>
<summary>leaves other instances alone</summary>

**Expected:** the same event of a second instance runs its function and does not call the hook

**How to fix:** Store the hook for the instance pointer together with the event descriptor. All instances of a class share the descriptor

</details>
<details>
<summary>uses the first return value of the hook</summary>

**Expected:** false, true blocks the connection, and true, false runs it

**How to fix:** Read the first result of the hook, not the value on the top of the stack. Set a fixed result count in lua\_pcall, or use the index of the first result

</details>
<details>
<summary>hook keeps the rights of its script</summary>

**Expected:** the hook can call Instance:GetDebugId(), as it can in a normal thread

**How to fix:** Run the hook in a thread that has the identity and the capabilities of the thread that called hooksignal, not those of the event

</details>
<details>
<summary>keeps the number of event values</summary>

**Expected:** for Fire(1, nil, "z"), the hook gets the info and 3 values, and the connected function gets 3 values

**How to fix:** Use the real stack count for the event values, also when one of them is nil

</details>
<!-- checks:end -->

## See also

- [restoresignal](restoresignal.md): removes the hook
- [issignalhooked](issignalhooked.md): tells if there is one
- [getconnections](getconnections.md): turns single connections off
