# The net library

Volt 1.4 replaced `raknet` with a new library named `net`. It does the same work with other names, so finalUNC tests it with the same entries. This page describes `net` and shows how both libraries count.

## How finalUNC counts the two libraries

Each ability counts one time. An executor needs only one of the two libraries, and it loses nothing for the names of the other one.

| Entry | `raknet` name | `net` name |
| --- | --- | --- |
| [raknet.is_enabled](raknet.is_enabled.md) | `raknet.is_enabled`, `raknet.enabled` | `net.is_available` |
| [raknet.send](raknet.send.md) | `raknet.send` | `net.send` |
| [raknet.receive](raknet.receive.md) | `raknet.receive` | `net.receive` |
| [RakNet.OnPacketSend](RakNet.OnPacketSend.md) | `RakNet.OnPacketSend` | `net.on_send` |
| [RakNet.OnPacketReceive](RakNet.OnPacketReceive.md) | `RakNet.OnPacketReceive` | `net.on_receive` |

There are two ways to see packets: hook functions with an add and a remove, or signals with `Connect`. An executor with only one way gets **Skipped** for the other one, and a skipped entry is not in the score:

| The executor has | Tested | Skipped |
| --- | --- | --- |
| Only hook functions, such as Saiko, Potassium and Lynx | The 4 hook entries | The 2 signal entries |
| Only signals, such as Volt 1.4 | The 2 signal entries | The 4 hook entries |
| Both, such as Real | All 6 | None |
| Neither | None | None. All 6 are Missing |

## Members of net

| Name | Type | Description |
| --- | --- | --- |
| `net.is_available` | `() -> boolean` | Tells if the library is on. It works while the library is off |
| `net.on_send` | signal | Fires before the client sends a packet |
| `net.on_receive` | signal | Fires when a packet of the server arrives |
| `net.send` | `(Data: buffer, Channel: ChannelId) -> ()` | Sends data to the server |
| `net.receive` | `(Data: buffer, Channel: ChannelId) -> ()` | Gives data to the client as if the server sent it |

## The Packet of net

| Method | Description |
| --- | --- |
| `GetData(): buffer` | A copy of the bytes |
| `SetData(Data: buffer)` | Replaces the bytes |
| `GetChannel(): ChannelId` | The channel of the packet |
| `SetChannel(Channel: ChannelId)` | Changes the channel |
| `Block()` | Stops the packet |

The packet expires when the callback ends. It has no `AsString`, `Size` or `PacketId`. Those are fields of a [RakNetPacket](Packet.md).

## ChannelId

`ChannelId` is a global list of the channels. `ChannelId:GetEnumItems()` gives all of them, and each one has a `Name`:

`Chat`, `Data`, `DataImmediate`, `DataUnreliable`, `DataWithReceipt`, `Isr`, `Physics`, `PhysicsTouches`, `Security`, `LowPrioritySecurity`, `HighPrioritySecurity`, `Input`, `LargeReplicator`, `Terrain`

## Example

This script works with both libraries and only reads:

```luau
local Bytes = 0

if net and net.is_available() then
    local Connection = net.on_send:Connect(function(Packet)
        Bytes += buffer.len(Packet:GetData())
    end)

    task.wait(2)
    Connection:Disconnect()
elseif raknet then
    local function Count(Packet)
        Bytes += Packet.Size
    end

    raknet.add_send_hook(Count)
    task.wait(2)
    raknet.remove_send_hook(Count)
end

print(Bytes > 0) --> true
```

> [!WARNING]
> A wrong packet can disconnect the client or break the game. finalUNC only watches. It never sends, changes or blocks a packet.

## See also

- [RakNetPacket](Packet.md): the packet object of the older library
- [Volt docs of net](https://volt.rs/docs/net)
