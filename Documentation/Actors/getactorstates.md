# getactorstates

Returns one [LuaStateProxy](LuaStateProxy.new.md) for each Actor state. Use it to run the same setup in every Actor of the game.

**Optional** | [Actors](../README.md#actors) | Also named `get_actor_states`

## Syntax

```luau
getactorstates(): {LuaStateProxy}
```

## Example

```luau
for _, State in getactorstates() do
    State:Execute([[print("ready:", getcurrentactor())]]) --> ready: Actor
end
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `States` | `{LuaStateProxy}` | One object for each Actor state. Lynx and Real give threads, because the name is an alias of [getactorthreads](getactorthreads.md) there |

## Behavior

- Each entry has `IsActorState == true`. The main state is not in the list. Madium adds it, so look at `IsActorState` before you use an entry.
- `GetActors` of an entry gives the Actors of that state.
- One state can serve more than one Actor, so there can be fewer states than Actors. In Studio with Roblox 0.751, each new Actor with a script gets a new state until there are 64, and then the states are used again.
- A new state is in the list of the next call.

## How to build it

1. Walk the Actor state list of `ScriptContext` on each call.
2. Make one entry for each `global_State`, not one for each Actor.
3. Skip the main VM. Scripts install hooks in each entry, and the main state would get them two times.
4. Use the same `Id` numbers as [getluastate](getluastate.md).

## What finalUNC checks

If this name and [getactorthreads](getactorthreads.md) are one function that gives threads, only `getactorthreads` counts. The check for the states of the game needs the finalUNC lobby.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getactorstates"}}
```

**Core checks (1)**

<details>
<summary>lists the states of running Actors</summary>

**Expected:** at least one entry while an Actor runs code, and each entry is a state object

**How to fix:** Walk the Actor state list of ScriptContext on each call and make one LuaStateProxy for each global\_State. Do not return the Actor Instances

</details>

**Edge cases (4)**

<details>
<summary>each state is an Actor state</summary>

**Expected:** Id is a number and IsActorState is exactly true for each entry. Madium adds the main state one time, which passes too

**How to fix:** Set IsActorState when you make the proxy, from the list that you found the state in

</details>
<details>
<summary>each state has its own Id</summary>

**Expected:** no two entries have the same Id, and no Actor state has the Id of getgamestate()

**How to fix:** Give each global\_State one number when you see it first. A constant, or a counter for each VM, gives two states the same Id

</details>
<details>
<summary>one state has the test Actor</summary>

**Expected:** GetActors of one entry contains the Actor that runs code now

**How to fix:** Read the list again on each call. A list from the start of the executor does not have the state of an Actor that started later

</details>
<details>
<summary>finds the states of the game</summary>

**Expected:** in the finalUNC lobby, both Actors that run scripts of the game belong to a state in the list

**How to fix:** Read the states from ScriptContext. If you record a state only when your own runonactor uses it, the list has no state that the game made

</details>
<!-- checks:end -->

## See also

- [getactors](getactors.md): the Actors and not their states
- [on_actor_state_created](on_actor_state_created.md): reports new states
