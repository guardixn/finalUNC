# LuaStateProxy.new

Returns a `LuaStateProxy` for the Luau state that runs the code. It is the same as `getluastate()` without an argument. This page also describes the members of the object.

**Optional** | [Actors](../README.md#actors)

## Syntax

```luau
LuaStateProxy.new(): LuaStateProxy?
```

## Example

```luau
local State = LuaStateProxy.new()

print(State.IsActorState, State.Id == getluastate().Id) --> false true

State.Event:Connect(function(Text)
    print(Text) --> hello
end)
State.Event:Fire("hello")
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | `LuaStateProxy?` | The current state |

## Behavior

| Member | Type | Description |
| --- | --- | --- |
| `Id` | `number` | Identifies the state. Read-only, and the same number in every state |
| `IsActorState` | `boolean` | `true` for a state of an Actor, `false` for the main state. Read-only |
| `Event` | signal | Crosses states. It has `Connect` and `Fire` |
| `GetActors` | `(self) -> {Actor}` | The Actors of this state |
| `Execute` | `(self, Source: string, ...any) -> ()` | Runs source in this state |

- In an Actor, the function gives the state of that Actor.
- A listener of `Event` runs in the state that connected it.
- On Athena, `Event` has no `Fire`, because only the executor fires it.
- Compare two proxies by `Id`. Only Saiko documents that `==` works.

[getluastate](getluastate.md), [getgamestate](getgamestate.md) and [getactorstates](getactorstates.md) give the same kind of object.

## How to build it

1. Read the `global_State` of the thread that calls. The same function is also registered in each Actor VM, so a stored main state is wrong there.
2. Make a userdata with a metatable. Answer `Id` and `IsActorState` in `__index`, and raise an error in `__newindex`.
3. For `Event`, keep one list of listeners for each `Id` in C++, with the state of each listener. On `Fire`, queue one call on each of these states.

> [!TIP]
> Do not skip the listeners of the state that fires. A script can use `Event` in one state only.

## What finalUNC checks

Executors do not agree whether an Actor fires its own `Event` or the one of the main state. The check across states fires both and listens to both. One message that arrives is enough.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"LuaStateProxy.new"}}
```

**Core checks (1)**

<details>
<summary>gives the current state</summary>

**Expected:** outside an Actor, an object with a number in Id, and with IsActorState exactly false

**How to fix:** Make the proxy for the global\_State of the calling thread. Put a stable number in Id and a boolean in IsActorState

</details>

**Edge cases (5)**

<details>
<summary>is the same state as getluastate</summary>

**Expected:** the Id is equal to the Id of getluastate()

**How to fix:** Call the same C++ function from both. The word new makes a new object, not a new state and not a new Id

</details>
<details>
<summary>Id is read-only</summary>

**Expected:** after a script tries to write to Id, a new object still has the old number

**How to fix:** Answer Id from an \_\_index function and give the metatable a \_\_newindex that raises an error. A plain table lets one script change the Id for all others

</details>
<details>
<summary>gives the Actor state in an Actor</summary>

**Expected:** in an Actor, IsActorState is true and the Id is not the Id of the main state

**How to fix:** Read the state from the lua\_State that calls the function. Do not store the main state when you register the library

</details>
<details>
<summary>Event passes a value to a listener</summary>

**Expected:** a function that is connected to Event gets the value that the same state fires

**How to fix:** Send the event to all listeners, also to the listeners in the state that fires. A forwarder that skips the source state loses them

</details>
<details>
<summary>Event crosses from an Actor to the main state</summary>

**Expected:** a listener on the main state gets a value that an Actor fires, on the Event of the Actor or of the main state

**How to fix:** Keep the listeners of each Id in one C++ list that all states share, and queue one call on the state of each listener. A list in the registry of one VM never reaches another VM

</details>
<!-- checks:end -->

## See also

- [getluastate](getluastate.md): the state of an Actor or a script
- [createcommchannel](createcommchannel.md): another way to send values
