# on_actor_state_created

A signal that fires when a new Actor state appears, and passes its Actor. Use it to install hooks in an Actor early. Volt, Saiko, Athena, Lynx and Synapse X V3 document it.

**Optional** | Actors | Alias: `syn.on_actor_state_created`

## Syntax

```luau
on_actor_state_created: Signal<Actor>
```

## Parameters

A function that you connect gets:

| Name | Type | Description |
| --- | --- | --- |
| `Actor` | `Actor` | The Actor of the new state |

## Returns

`Connect` returns a connection with `Disconnect`.

## Behavior

- A state that existed before the connection is not reported.
- Volt and Synapse X V3 fire before the first script of the Actor runs. Saiko looks one time in each frame, so the first script can run before the callback.
- When Roblox puts a new Actor in a state that already exists, the signal is silent. In Studio with Roblox 0.751, this starts when there are 64 states.
- An Actor without a script gets no state. A `LocalScript` without code is enough.

## Errors

The docs name no error. Give `Connect` a function.

## Example

```luau
on_actor_state_created:Connect(function(Actor)
    runonactor(Actor, [[print("ready")]]) --> ready
end)
```

## Notes for executor developers

1. Hook the place where `ScriptContext` makes the state. Then you can fire before the first script. A list that you compare in each frame is easier, but late.
2. Fire for a new `global_State`. An event for each Actor is [on_actor_added](on_actor_added.md).
3. Push the Actor with `pushInstance` in the state of the listener, and call the listener on the thread of its own state.

## What finalUNC checks

The checks start code in a new Actor and look at the value that arrives. If the signal is silent, finalUNC compares the lists of [getactorstates](getactorstates.md) from before and after. A new state without a signal is a failure. If your executor cannot show the states, the check is skipped.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| accepts a listener | Core | on_actor_state_created:Connect accepts a function | Put a signal object with Connect in the global. A BindableEvent has no Connect, so if you use one, give its Event |
| passes the Actor | Core | the signal fires for an Actor that gets a new Luau state, and the first value is an Instance of the class Actor | Fire the signal for each new global_State. Push the Actor with pushInstance in the state of the listener. Do not pass the thread, the state object or a raw pointer |
<!-- checks:end -->

## See also

- [getactorstates](getactorstates.md): the states that exist already
- [on_actor_added](on_actor_added.md): fires for each Actor
