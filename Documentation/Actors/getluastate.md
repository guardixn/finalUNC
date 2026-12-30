# getluastate

Returns a [LuaStateProxy](LuaStateProxy.new.md) for the state of an Actor, of a script, or of the current code. Use it to compare two states or to run source in one.

**Optional** | [Actors](../README.md#actors) | Also named `get_lua_state`

## Syntax

```luau
getluastate(Target: (Actor | LuaSourceContainer)?): LuaStateProxy?
```

## Example

```luau
local Main = getluastate()
local State = getluastate(getactors()[1])

print(Main.IsActorState) --> false
print(State.IsActorState, State.Id == Main.Id) --> true false
State:Execute([[print("argument:", ...)]], 42) --> argument: 42
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `Actor`, `LuaSourceContainer` or `nil` | The object to look up. Without it, the function uses the current state |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | `LuaStateProxy?` | The state, or `nil` if there is none. Lynx gives a `thread` |

## Behavior

- Without an argument on the main state, `IsActorState` is `false`.
- For an Actor that runs code, `IsActorState` is `true` and the `Id` is another number.
- A script in an Actor has the state of its Actor. A script outside an Actor has the main state.
- The `Id` of a state does not change, and each state reads the same number for it.
- For an Actor in which no script ran, Saiko gives `nil`. Lynx makes a state or raises an error.

## Errors

Athena raises an error if `Target` is not an Actor or a script. The other pages name no error.

## How to build it

1. Keep one table in C++ from `global_State` to a number. Take the numbers from a counter, and let all states read the same table.
2. For an Actor, get its state from `ScriptContext`. For a script, find the Actor above it first.
3. Let `Execute` use the code of [runonactor](runonactor.md), so the arguments cross in the same way.

> [!TIP]
> Do not keep a raw `lua_State*` in the proxy. The state can close first. Store the `Id`, and look up the state on each use.

## What finalUNC checks

If the function gives a thread, as on Lynx, the checks of `Id`, `GetActors` and `Execute` are skipped. The two checks for scripts are exact in the finalUNC lobby. In other games they are skipped if the function gives `nil`.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getluastate"}}
```

**Core checks (2)**

<details>
<summary>gives the main state with no argument</summary>

**Expected:** an object with a number in Id, and with IsActorState exactly false. Lynx documents the current thread, which passes too

**How to fix:** Make a LuaStateProxy for the global\_State of the calling thread. Put a stable number in Id and a boolean in IsActorState

</details>
<details>
<summary>gives the state of an Actor</summary>

**Expected:** for an Actor that runs code, IsActorState is true and the Id is not the Id of the main state

**How to fix:** When argument 1 is an Actor, get its state from ScriptContext. Do not ignore the argument and return the current state

</details>

**Edge cases (6)**

<details>
<summary>gives the main state for a script outside an Actor</summary>

**Expected:** a LocalScript that runs outside an Actor has the same Id as the main state

**How to fix:** When argument 1 is a script, ask the engine for the state of that script. Do not refuse a script and do not look only through the Actor states

</details>
<details>
<summary>gives the Actor state for a script in an Actor</summary>

**Expected:** a script in an Actor has the same Id as its Actor

**How to fix:** Look for an Actor above the script with Instance:GetActor, and return the state of that Actor

</details>
<details>
<summary>the Id does not change</summary>

**Expected:** two calls give the same Id for the same state

**How to fix:** Make the Id once for each global\_State and store it. The address or a counter of the proxy object gives a new Id for each call

</details>
<details>
<summary>the Id is the same in every state</summary>

**Expected:** the Id that the Actor reads for itself is the Id that the main state reads for the Actor

**How to fix:** Keep the list of Ids in C++ and share it between all states. A list for each VM starts again at 1 and gives two states the same Id

</details>
<details>
<summary>GetActors contains the Actor</summary>

**Expected:** the list of the state has the Actor that you asked for

**How to fix:** Collect all Actors whose thread belongs to this global\_State. One state can serve more than one Actor, so a single stored Actor is not enough

</details>
<details>
<summary>Execute runs source with arguments</summary>

**Expected:** the source runs in the state of the Actor and gets the string and the table

**How to fix:** Use the same code as runonactor: load the source on the target state and push each argument again there. A copied pointer prints correctly but is not equal to a literal in the Actor

</details>
<!-- checks:end -->

## See also

- [getgamestate](getgamestate.md): always the main state
- [getactorstates](getactorstates.md): all Actor states
- [LuaStateProxy.new](LuaStateProxy.new.md): the members of the object
