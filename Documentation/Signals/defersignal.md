# defersignal

Runs all Luau functions that are connected to a signal, but not at once. They start after the current thread yields or ends, as with `task.defer`.

**Optional** | [Signals](../README.md#signals) | Also named `defer_signal`

## Syntax

```luau
defersignal(Signal: RBXScriptSignal, ...: any): ()
```

## Example

```luau
local Event = Instance.new("BindableEvent")

Event.Event:Connect(function(Text)
    print("got", Text)
end)

defersignal(Event.Event, "hello")
print("first")
task.wait()
--> first
--> got hello
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Signal` | `RBXScriptSignal` | The signal whose functions you want to run |
| `...` | `any` | The values for the functions. You can leave them out |

## Behavior

- Nothing runs before `defersignal` returns.
- Each connected function runs one time and gets all your values. A nil value counts.
- Only the signal of this instance fires. The event does not really happen, and the server gets nothing.
- In Lynx, a `Once` connection closes when the call is made, not when its function runs.

## Errors

No document describes the errors. Lynx and Wave expect a signal as argument 1.

## How to build it

1. Find the slot list, as in [firesignal](firesignal.md).
2. Copy all values with the count from `lua_gettop`, and keep references to them.
3. Give each function its own thread and put it into the queue of `task.defer`.

Common mistakes:

- It is a second name for `firesignal`, so the functions run too early.
- The values stay on the stack of the caller. That stack is gone when the functions run.
- Only the first connection runs.
- The function calls `BindableEvent:Fire` with `task.defer`, so it works for a `BindableEvent` only.

## What finalUNC checks

The first check defers `Sound.DidLoop` of a new `Sound` with a random text and a random number. Nothing in Luau can cause this event with these values, so the function must really call what is connected.

In the finalUNC lobby, a private function of a game script counts its calls. The server picks how often finalUNC calls `defersignal` and compares the count.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"defersignal"}}
```

**Core checks (3)**

<details>
<summary>runs each connected function once</summary>

**Expected:** Sound.DidLoop of a new Sound has three connected functions. Each one runs one time with the random text and the random number of the call

**How to fix:** Walk the whole slot list of the signal and give each function to task.defer, with its own thread and all values. task.defer with BindableEvent.Fire works for BindableEvents only

</details>
<details>
<summary>runs the function of a game script</summary>

**Expected:** in the lobby, a private function of the script Vault runs one time for each call. The server picks how often this check calls defersignal, and compares the count

**How to fix:** Defer each function that belongs to the Luau state of the caller, whoever connected it. Do not skip the connections of the game

</details>
<details>
<summary>waits for the current thread</summary>

**Expected:** the function did not run on the line after the call, and it runs later

**How to fix:** Put the calls into the queue of task.defer. This function must not be a second name for firesignal

</details>

**Edge cases (2)**

<details>
<summary>keeps the number of values</summary>

**Expected:** defersignal(Signal, "x", nil, 3, nil) gives the function exactly these 4 values

**How to fix:** Copy all values from the stack with the count from lua\_gettop, and keep references to them until the call

</details>
<details>
<summary>fires only the given signal</summary>

**Expected:** the same event of a second instance does not fire

**How to fix:** Find the slot list from the instance and the event descriptor in the signal, not from the event name

</details>
<!-- checks:end -->

## See also

- [firesignal](firesignal.md): runs the functions at once
- [Connection](Connection.md): `Defer` does the same for one connection
