# getgamestate

Returns the [LuaStateProxy](LuaStateProxy.new.md) of the main Luau state. Code in an Actor uses it to run source outside the Actor.

**Optional** | [Actors](../README.md#actors) | Also named `get_game_state`

## Syntax

```luau
getgamestate(): LuaStateProxy?
```

## Example

```luau
local State = getgamestate()

print(State.IsActorState) --> false
print(State.Id == getluastate().Id) --> true
State:Execute([[print("hello", ...)]], 5) --> hello 5
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | `LuaStateProxy?` | The main state, or `nil` if it is not available. Lynx gives a `thread` |

## Behavior

- `IsActorState` is `false`.
- On the main state, the `Id` is equal to `getluastate().Id`. In an Actor, it is still the `Id` of the main state.
- `Execute` runs source on the main state.
- `GetActors` gives a list. On Volt it is always empty. Athena documents the Actors that the state owns.

## How to build it

1. Get the main VM from `ScriptContext`. The state that calls can be an Actor, and the CoreScripts have another VM.
2. Use the same table of `Id` numbers as [getluastate](getluastate.md).
3. On the current state, `Execute` is a load and a `task.spawn`. From an Actor, put the source in a queue for the main scheduler.

> [!WARNING]
> In the parallel phase, other OS threads run at the same time. Do not touch the main VM directly from an Actor.

## What finalUNC checks

If the function gives a thread, as on Lynx, only the first check runs.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getgamestate"}}
```

**Core checks (2)**

<details>
<summary>gives the main state</summary>

**Expected:** an object with a number in Id, and with IsActorState exactly false. Lynx documents a thread, which passes too

**How to fix:** Make a LuaStateProxy for the main game VM of ScriptContext, and set IsActorState to false

</details>
<details>
<summary>is the state that the main code runs in</summary>

**Expected:** outside an Actor, the Id is equal to the Id of getluastate()

**How to fix:** Give both functions one table of states with one Id for each global\_State. If the Ids differ, one function makes a new entry or reads another VM, such as the VM of the CoreScripts

</details>

**Edge cases (3)**

<details>
<summary>gives the main state in an Actor</summary>

**Expected:** in an Actor, the Id is still the Id of the main state

**How to fix:** Do not use the state that calls. Store the main global\_State once, or get it from ScriptContext, and share the Ids between all states

</details>
<details>
<summary>GetActors gives a list</summary>

**Expected:** a table with only Actors in it. On Volt it is always empty for the main state

**How to fix:** Return a new table on each call. A nil for a state without Actors stops each script that loops over the result

</details>
<details>
<summary>Execute runs source on the main state</summary>

**Expected:** the source runs outside an Actor and gets its argument

**How to fix:** On the current state, load the source and start it with the scheduler, as loadstring and task.spawn do. Do not send it to the first Actor

</details>
<!-- checks:end -->

## See also

- [getluastate](getluastate.md): the state of an Actor or a script
- [LuaStateProxy.new](LuaStateProxy.new.md): the members of the object
