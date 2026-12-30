# createcommchannel

Makes a channel that carries values from an Actor to your script. Give the id to code in the Actor, and let it fire the channel with [getcommchannel](getcommchannel.md).

**Extended** | [Actors](../README.md#actors) | Also named `create_comm_channel`, `actor.createcommchannel`, `syn.create_comm_channel`

## Syntax

```luau
createcommchannel(): (number | string, CommChannel)
```

## Example

```luau
local Id, Channel = createcommchannel()

Channel.Event:Connect(function(Name, Position)
    print(Name, Position) --> origin 0, 0, 0
end)

runonactor(getactors()[1], [[
    getcommchannel(...):Fire("origin", Vector3.new(0, 0, 0))
]], Id)
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Id` | `number \| string` | The id of the channel. Volcano and Madium use a string, all others a number |
| `Channel` | `CommChannel` | An object with an `Event`. It is a `BindableEvent` on Potassium, Saiko, Lynx and Real, and a receiver object on Volt and Athena |

## Behavior

- `Channel.Event:Connect(Callback)` adds a listener. It gets the values of each `Fire`.
- A message reaches only the listeners of its own channel, one time each.
- Strings, numbers, booleans, `nil`, Instances and types such as `Vector3` keep their value.
- A table arrives as a copy without its metatable. Do not mix array entries with string keys.
- The listener runs on the state that connected it.
- The order of messages is not promised.

Connect before you fire, because a message without a listener can be lost.

## How to build it

1. Make a `BindableEvent`. It crosses VMs, copies tables, and its `Fire` is safe in the parallel phase.
2. Keep its shared pointer in a C++ map from id to event, with a mutex. Each VM has its own Lua registry, so a table there is not visible in an Actor.
3. Take the id from a counter that only grows.
4. Push the id and then the object, and return 2.

If you write your own channel, copy nested tables, keep the length of strings, and keep the number of values.

> [!WARNING]
> Do not call the listener from the thread that fires. Queue the message for the state of the listener. Two OS threads in one VM corrupt its memory.

## What finalUNC checks

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"createcommchannel"}}
```

**Core checks (4)**

<details>
<summary>gives an id and a channel</summary>

**Expected:** two values: a number or a string, and an object with an Event that has Connect

**How to fix:** Push the id and then the channel object, and return 2. The easy channel object is a BindableEvent, because it already has Event and Fire

</details>
<details>
<summary>each channel has its own id</summary>

**Expected:** two calls give two different ids

**How to fix:** Take the id from a counter that only grows. The size of the list plus 1 repeats an id after a channel is removed

</details>
<details>
<summary>carries values from an Actor</summary>

**Expected:** a listener on the main state gets the string, the number and the boolean that the Actor fired

**How to fix:** Keep the shared pointer of the channel object in a C++ map that all states can read. In the state of the sender, push the object again. In the state of the listener, push each value again before you call it

</details>
<details>
<summary>keeps two channels separate</summary>

**Expected:** each message reaches the listener of its own channel exactly one time

**How to fix:** Give each channel its own signal object. If each message arrives two times, you forward it in both directions, so mark the source state and do not send a message back to it

</details>

**Edge cases (7)**

<details>
<summary>reaches a listener in the Actor</summary>

**Expected:** code in the Actor connects to the channel, and it gets a text that the main state fires

**How to fix:** Keep a list of listeners for each Luau state. When a state fires, copy the values to every other state and run the listeners there, not only the ones of the state that made the channel

</details>
<details>
<summary>carries an Instance and a nil</summary>

**Expected:** workspace arrives as the same Instance, and a nil after it keeps its position

**How to fix:** Push the Instance with pushInstance in the state of the listener, and keep the number of values with the message. A list that ends at the first nil loses the values after it

</details>
<details>
<summary>keeps every byte of a string</summary>

**Expected:** a string with a zero byte arrives with the same length and bytes

**How to fix:** Store strings with their length, for example in a std::string, and push them with lua\_pushlstring. strlen stops at the first zero byte

</details>
<details>
<summary>carries a Vector3</summary>

**Expected:** Vector3.new(1, 2, 3) arrives as an equal Vector3

**How to fix:** Handle LUA\_TVECTOR, which holds its numbers in the value itself. Other Roblox types can go through a BindableEvent with no extra work

</details>
<details>
<summary>carries a nested table</summary>

**Expected:** a table with a table in it arrives as a copy with equal content

**How to fix:** Copy tables with a recursive function on the state of the listener. A nil in place of the table means that your copy function handles only simple values

</details>
<details>
<summary>works in a parallel phase</summary>

**Expected:** a BindableEvent channel can fire after task.desynchronize, and the message arrives

**How to fix:** Do not wrap Fire in a function that touches unsafe members. BindableEvent.Fire is safe in parallel, so give the Actor the plain Instance, and put a lock around your own channel map

</details>
<details>
<summary>the listener runs on the main state</summary>

**Expected:** the listener is not in an Actor, so task.desynchronize raises an error in it

**How to fix:** Do not call the listener from the thread that fires. Put the message in a queue, and let the scheduler of the state that connected call the listener. Two VMs that touch the same closure at the same time crash the client

</details>
<!-- checks:end -->

## See also

- [getcommchannel](getcommchannel.md): finds the channel from the other side
- [LuaStateProxy.new](LuaStateProxy.new.md): `Event` also crosses states
