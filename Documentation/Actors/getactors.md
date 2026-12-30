# getactors

Returns the Actors that have a Luau state, which means that a script ran in them. It is the usual first step before [runonactor](runonactor.md).

**Standard** | [Actors](../README.md#actors) | Also named `get_actors`, `actor.getactors`

## Syntax

```luau
getactors(): {Actor}
```

## Example

```luau
for _, Actor in getactors() do
    print(Actor.ClassName, Actor:GetFullName()) --> Actor Workspace.Enemy.Actor
end
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Actors` | `{Actor}` | A list of Actors. It is empty when no Actor is active, and never `nil` |

## Behavior

- Each entry is the Instance of the game, so `==` works.
- An Actor that starts later is in the list of the next call.
- The order is not defined.
- An Actor without a state is not in the list on Volt, Synapse X V3 and Real. Saiko lists all Actors of the game.
- When an Actor is destroyed and its state still runs, Lynx puts the thread of the state in the list. Look at `typeof` before you use an entry.

## How to build it

1. Walk the list of Actor states in `ScriptContext` on each call.
2. Read the weak Actor pointer in the extra space of each thread and lock it. Skip the entry if the Actor is gone.
3. Push the Actor with `pushInstance`.

Common mistakes:

- The list has only the Actors that your own `runonactor` used. Scripts need the ones that the game started.
- The list is filled one time, when the executor starts.
- The entries are new userdata. They print the correct name, but they are not equal to the Instance of the game.

## What finalUNC checks

Only the finalUNC lobby has Actors that surely run scripts of the game. The check for them is skipped in other games.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getactors"}}
```

**Core checks (3)**

<details>
<summary>finds an Actor that runs code</summary>

**Expected:** a new Actor is in the list while code runs in it

**How to fix:** Walk the live list of Actor states in ScriptContext on each call. A list that you fill when the executor starts, or an empty table, misses each Actor that appears later

</details>
<details>
<summary>finds the Actors of the game</summary>

**Expected:** in the finalUNC lobby, both Actors that run scripts of the game are in the list

**How to fix:** Take the list from ScriptContext. A list with only the Actors that your own runonactor used misses the ones that the game started, and a script needs exactly those

</details>
<details>
<summary>contains only Actors</summary>

**Expected:** each Instance in the list has the class Actor. Lynx adds a thread for a state whose Actor is gone, which passes too

**How to fix:** Read the weak Actor pointer of each state, lock it, and push it with pushInstance. Do not return the thread or a raw pointer, and skip a state whose Actor is gone

</details>

**Edge cases (2)**

<details>
<summary>an entry works with runonactor</summary>

**Expected:** runonactor can start code with the entry of the test Actor

**How to fix:** Push the same Instance that the game has. If you make your own object for the entry, it has the correct name but the class check in runonactor refuses it

</details>
<details>
<summary>does not list other containers of scripts</summary>

**Expected:** a Model with a LocalScript in it is not in the list

**How to fix:** Take the entries from the Actor states and not from a search for parents of scripts

</details>
<!-- checks:end -->

## See also

- [getactorstates](getactorstates.md): one object for each state
- [getdeletedactors](getdeletedactors.md): Actors that are gone from the game
- [on_actor_added](on_actor_added.md): reports new Actors
