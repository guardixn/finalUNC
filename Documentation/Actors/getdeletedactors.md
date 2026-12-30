# getdeletedactors

Returns Actors that are gone from the game but still have a Luau state. Some games destroy an Actor right after its scripts start, and then no search of the game finds that code.

**Optional** | [Actors](../README.md#actors) | Also named `get_deleted_actors`

## Syntax

```luau
getdeletedactors(): {Actor | thread}
```

## Example

```luau
for _, Entry in getdeletedactors() do
    if type(Entry) == "thread" then
        runonthread(Entry, [[print("still alive")]]) --> still alive
    end
end
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{Actor \| thread}` | One entry for each deleted Actor. It is empty when there is nothing to report, and never `nil` |

| Executor | Type of an entry |
| --- | --- |
| Athena, Lynx, Real | `thread` |
| Saiko | `Actor` |
| Potassium, old Wave | `userdata` |

## Behavior

- An Actor that is in the game is not in the list.
- Real lists a state only when its Actor is freed from memory. Lynx and Saiko also list an Actor that has no parent and still exists.
- A script does not know when Roblox frees an Actor, so an entry can appear late.

## How to build it

1. Walk the Actor state list of `ScriptContext`.
2. Add an entry if the weak Actor pointer is expired, or if the Actor is no longer in the DataModel.
3. Give threads. A script can use them with `runonthread`, and an expired Actor has no Instance to give.

Common mistake: locking an expired weak pointer gives a null pointer. Check it before you use it.

> [!NOTE]
> A function that always returns an empty table passes, because no script can force Roblox to free an Actor.

## What finalUNC checks

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getdeletedactors"}}
```

**Core checks (1)**

<details>
<summary>gives a list of Actors or threads</summary>

**Expected:** a table. Each entry is an Actor, a thread or a userdata, because executors differ

**How to fix:** Return a new table on each call, also when nothing is deleted. A nil in place of an empty table stops each script that loops over the result

</details>

**Edge cases (1)**

<details>
<summary>does not list an Actor that is in the game</summary>

**Expected:** the test Actor is not in the list while it is in the game and runs code

**How to fix:** Before you add an Actor, check that its weak pointer is expired or that it is no longer a descendant of the DataModel. The full state list belongs in getactors

</details>
<!-- checks:end -->

## See also

- [getactors](getactors.md): the Actors that are in the game
- [getactorthreads](getactorthreads.md): every Actor state
