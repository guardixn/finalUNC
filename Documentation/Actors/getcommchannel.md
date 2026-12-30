# getcommchannel

Finds a channel of [createcommchannel](createcommchannel.md) by its id. Code in an Actor calls it to get an object that it can fire.

**Standard** | [Actors](../README.md#actors) | Also named `get_comm_channel`, `actor.getcommchannel`, `syn.get_comm_channel`

## Syntax

```luau
getcommchannel(Id: number | string): CommChannel?
```

## Example

```luau
local Id, Channel = createcommchannel()

Channel.Event:Connect(print)
getcommchannel(Id):Fire("hello", 5) --> hello 5
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Id` | `number \| string` | The first result of `createcommchannel` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Channel` | `CommChannel?` | An object with `Fire`. Most executors give a `BindableEvent` |

## Behavior

- It works in an Actor and on the main state.
- `Fire` reaches the listeners of that id and no others.
- You can ask for the same id again, also from more than one Actor.
- On Volt and Athena, the result has another type than the object from `createcommchannel`. Do not compare the two.

## Errors

| When | What happens |
| --- | --- |
| No channel has this id | `nil` on Saiko, Lynx and Real. An error on Volt and Athena |

## How to build it

1. Lock the map that `createcommchannel` fills. An Actor can read it in the parallel phase while the main state adds a channel.
2. Search with `find`. The `[]` operator of `std::map` makes an empty entry for an unknown id.
3. Push the object on the state that calls. A userdata of another VM is not valid there.

Common mistake: each call makes a new forwarder. Two forwarders send each message two times.

## What finalUNC checks

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getcommchannel"}}
```

**Core checks (2)**

<details>
<summary>finds the channel in the main state</summary>

**Expected:** a Fire on the result reaches the listener of that id and no other listener

**How to fix:** Look up the id in the map that createcommchannel fills, and push the object of that entry. One signal for all channels sends each message to every listener

</details>
<details>
<summary>finds the channel in an Actor</summary>

**Expected:** an Actor that gets the id as an argument can fire the channel, and the main state gets the value

**How to fix:** Keep the channels in a C++ map with a mutex, not in the Lua registry, because each VM has its own registry. Hold the shared pointer of the object in the map and push it on the state that calls

</details>

**Edge cases (3)**

<details>
<summary>can find the same channel again</summary>

**Expected:** two results for one id each send one message to the same listener

**How to fix:** Do not remove the entry from the map when a script reads it, and do not make a new forwarder for each call. Two forwarders give each message two times

</details>
<details>
<summary>gives no channel for an unknown id</summary>

**Expected:** nil or an error for the id -1. The docs of executors allow both

**How to fix:** Use find on the map and return nil when there is no entry. The \[\] operator of std::map makes an empty entry, and a script then gets a channel that nobody listens to

</details>
<details>
<summary>two Actors can use one channel</summary>

**Expected:** the listener gets the message of each Actor

**How to fix:** Let each state push its own object for the same entry. A userdata that you keep from the first Actor belongs to the VM of that Actor

</details>
<!-- checks:end -->

## See also

- [createcommchannel](createcommchannel.md): makes the channel
- [runonactor](runonactor.md): passes the id to the Actor
