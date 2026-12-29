# on_actor_added

A `BindableEvent` that fires for each new Actor when its Luau state is ready. Connect to it to run setup code in each Actor that the game adds. Volt and Madium have this form.

**Extended** | Actors

## Syntax

```luau
on_actor_added: BindableEvent
```

## Parameters

A function that you connect to `Event` gets:

| Name | Type | Description |
| --- | --- | --- |
| `Actor` | `Actor` | The new Actor |

## Returns

`Event:Connect` returns an `RBXScriptConnection`.

## Behavior

- The event fires after the state is ready, so [runonactor](runonactor.md) works in the callback.
- The global is the `BindableEvent`, so connect to its `Event`. The global [on_actor_state_created](on_actor_state_created.md) has `Connect` itself.
- On Volcano, `on_actor_added` is a function: `on_actor_added(Callback)`. finalUNC accepts both forms.
- An Actor that existed before the connection is not reported. Use [getactors](getactors.md) for those.

## Errors

`Connect` raises an error if the argument is not a function.

## Example

```luau
on_actor_added.Event:Connect(function(Actor)
    runonactor(Actor, [[print("ready:", getcurrentactor())]]) --> ready: Actor
end)
```

## Notes for executor developers

1. Make the `BindableEvent` when the executor starts, and hold a reference to it.
2. Register your functions in the new state first, then fire. Callbacks usually call `runonactor` at once.
3. Fire for each Actor, also when it shares a VM with another Actor.

## What finalUNC checks

The checks start code in a new Actor and look at the value that arrives. If the event is silent, finalUNC compares the lists of [getactorstates](getactorstates.md) from before and after. A new state without an event is a failure. If your executor cannot show the states, the check is skipped.

In Studio with Roblox 0.751, a new Actor with a script gets its own state until there are 64. After that, Roblox uses the old states again.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| accepts a listener | Core | on_actor_added.Event:Connect accepts a function. A function that takes the listener passes too, as Volcano documents it | Make one BindableEvent when the executor starts, keep a reference to it, and put the BindableEvent itself in the global, not its Event |
| passes the Actor | Core | the event fires for an Actor that gets a new Luau state, and the first value is an Instance of the class Actor | Fire the event for each new state, after your functions are in it. Push the Actor with pushInstance in the state of the listener. Do not pass the thread, the name or a raw pointer |
<!-- checks:end -->

## See also

- [on_actor_state_created](on_actor_state_created.md): a similar signal on more executors
- [getactors](getactors.md): the Actors that exist already
