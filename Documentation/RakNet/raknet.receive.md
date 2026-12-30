# raknet.receive

Makes the client handle data as if the server sent it. Lynx documents it, and Volt has it as `net.receive`.

**Optional** | [RakNet](../README.md#raknet) | Also named `RakNet.receive`, `net.receive`

> [!WARNING]
> A packet that is not well formed disconnects the client. finalUNC never passes one in.

## Syntax

```luau
raknet.receive(Data: buffer | string): ()
net.receive(Data: buffer, Channel: ChannelId): ()
```

## Example

```luau
print(pcall(raknet.receive)) --> false invalid argument #1
```

The text of the error depends on the executor. The example passes no data on purpose.

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `buffer` or `string` | The payload. The first byte is the message id. Lynx also takes an array of bytes, and `net.receive` takes only a buffer |
| `Channel` | `ChannelId` | Only for `net.receive` |

## Returns

Nothing on Volt. Lynx returns `true` when it accepts the data.

## Behavior

- The data does not go to the server.
- The client handles it as a received packet.
- On Lynx, empty data and more than 1 MB of data are refused.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or has another type | An error |

## How to build it

1. Check the type of argument 1 with `lua_type`, and refuse empty data. The client reads the first byte without a check for the length.
2. Allocate the packet with the allocator of the peer, because the client frees it there.
3. Put the packet in the receive queue on the thread that reads the queue.

## What finalUNC checks

**The checks do not prove that this function works.** They prove that it refuses a call without data. A function that always raises an error also passes them.

They count only in the finalUNC lobby, after a hook of the same library saw [the data of a remote](raknet.addsendhook.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"raknet.receive"}}
```

**Core checks (1)**

<details>
<summary>refuses a call with no data</summary>

**Expected:** an error for no argument and for nil

**How to fix:** Check that argument 1 holds bytes before you do any other work. An empty packet in the receive queue makes the client read a message id that does not exist

</details>

**Edge cases (1)**

<details>
<summary>refuses a function as the data</summary>

**Expected:** an error, because a function has no bytes

**How to fix:** Use lua\_type on argument 1 and accept only the types that hold bytes. luaL\_tolstring turns each value into text, and the client would read that text as a packet

</details>
<!-- checks:end -->

## See also

- [raknet.send](raknet.send.md): the other direction
- [raknet.addreceivehook](raknet.addreceivehook.md): sees received packets
