# raknet.send

Sends raw packet data to the server. A script needs it only to speak the network protocol of Roblox directly.

**Extended** | [RakNet](../README.md#raknet) | Also named `raknet.Send`, `RakNet.send`, `RakNet.Send`, `net.send`

> [!WARNING]
> A wrong packet can disconnect the player or lead to a ban. finalUNC never sends one.

## Syntax

```luau
raknet.send(Data: buffer | string | {number}, Priority: number?, Reliability: number?, OrderingChannel: number?): ()
net.send(Data: buffer, Channel: ChannelId): ()
```

## Example

```luau
print(pcall(raknet.send)) --> false invalid argument #1
```

The text of the error depends on the executor. The example sends nothing on purpose.

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `buffer`, `string` or `{number}` | The payload. The numbers in an array are 0 to 255. `net.send` takes only a buffer |
| `Priority` | `number?` | 0 to 3. The default is 2 on Athena, Lynx, Saiko and Real |
| `Reliability` | `number?` | 0 to 7. The default is 3 on these executors |
| `OrderingChannel` | `number?` | 0 to 31. The default is 0 on these executors |
| `Channel` | `ChannelId` | Only for `net.send`, such as `ChannelId.Data` |

## Returns

Nothing on most executors. Athena and Lynx return `true` when they accept the packet.

## Behavior

- The first byte of the payload is the message id.
- Empty data is refused on Athena, Lynx and Saiko. Saiko also refuses ids below `0x1B`, because RakNet uses them itself.
- On Saiko, the packet does not pass the send hooks.
- Volt has a list of [channels](net.md#channelid) in place of the last three numbers.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing or has another type | An error |

## How to build it

1. Check the type of argument 1 with `lua_type`. `lua_tolstring` turns a number into text, so `raknet.send(5)` would send the character `5`.
2. Refuse empty data, and refuse array entries that are not whole numbers from 0 to 255. A cast to `uint8_t` turns 256 into 0.
3. Check the ranges of the other arguments. The peer uses the channel as an index into an array.
4. Give the packet to the peer on the thread that the engine uses for it.

## What finalUNC checks

**The checks do not prove that sending works.** Each packet goes to the real server, so there is no safe way to send one. They prove that the function refuses a call without data. A function that always raises an error also passes them.

They count only in the finalUNC lobby, after a hook of the same library saw [the data of a remote](raknet.addsendhook.md#what-finalunc-checks).

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"raknet.send"}}
```

**Core checks (1)**

<details>
<summary>refuses a call with no data</summary>

**Expected:** an error for no argument and for nil

**How to fix:** Check that argument 1 holds bytes before you do any other work. A send with no data must not reach the peer

</details>

**Edge cases (2)**

<details>
<summary>refuses a function as the data</summary>

**Expected:** an error, because a function has no bytes

**How to fix:** Use lua\_type on argument 1 and accept only LUA\_TSTRING, LUA\_TBUFFER and LUA\_TTABLE, or only LUA\_TBUFFER for net.send. luaL\_tolstring turns each value into text, and that text would go to the server

</details>
<details>
<summary>ChannelId has every channel</summary>

**Expected:** on the net library, GetEnumItems of ChannelId lists the 14 documented channels, and ChannelId has a field with each name

**How to fix:** Make one object for each channel of the transport and give it the Name of the docs. A script picks the channel for net.send by that name

</details>
<!-- checks:end -->

## See also

- [raknet.receive](raknet.receive.md): the other direction
- [The net library](net.md): `net.send` and its channels
