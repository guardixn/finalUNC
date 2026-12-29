# RakNetPacket

The object that a packet hook gets. It holds the bytes of one packet and tells how the client sends it. A callback of [raknet.addsendhook](raknet.addsendhook.md), [raknet.addreceivehook](raknet.addreceivehook.md) or a RakNet signal gets it.

This page has no checks of its own. The pages of the hooks list the checks of these fields. The `net` library of Volt has [another packet object](net.md#the-packet-of-net).

## Fields

| Name | Type | Description |
| --- | --- | --- |
| `AsString` | `string` | The payload. It can contain zero bytes |
| `AsBuffer` | `buffer` | The same bytes as a buffer |
| `AsArray` | `{number}` | The same bytes, 0 to 255. Index 1 is the first byte |
| `Size` | `number` | The number of bytes |
| `PacketId` | `number` | The first byte. Volt did not document this field |
| `Priority` | `number` | How urgent the packet is, from 0 (first) to 3 (last) |
| `Reliability` | `number` | The delivery mode, 0 to 7 |
| `OrderingChannel` | `number` | The channel for ordered packets, 0 to 31 |

Fields that only some executors have:

| Name | Executor | Description |
| --- | --- | --- |
| `Transport` | Lynx | `RakNet` or `RbxTransport`. For `RbxTransport`, the three send fields are -1 |
| `Truncated` | Athena | `true` when the object has only the first bytes. `Size` is then the real size |
| `Broadcast` | Athena, Real | `true` for a broadcast |
| `Data`, `ID`, `SystemIdentifier`, `ForceReceiptNumber` | Real | Other views of the packet |

On a received packet, the three send fields are `nil` on Saiko, 0 or -1 on Lynx and numbers on Real. finalUNC does not check them there.

## Methods

| Name | Description |
| --- | --- |
| `SetData(Data: buffer \| string \| {number})` | Replaces the payload |
| `Block()` | Stops the packet |

On most executors both work on the current packet. On Lynx they set a rule for later packets with the same id. On Athena they work only in a send hook.

> [!WARNING]
> A changed packet can disconnect the player or lead to a ban. finalUNC checks that both methods exist, and never calls them.

## Rules for a callback

- Copy the values that you need. The packet is valid only while the callback runs.
- Do not yield, and keep the callback short. The connection waits for it.
- Handle your own errors.
- Treat `AsBuffer` and `AsArray` as read-only. To change bytes for your own use, make a copy with `buffer.fromstring(Packet.AsString)`.

## Example

```luau
local Sizes = {}

local function Count(Packet)
    local Id = string.byte(Packet.AsString, 1) or 0

    Sizes[Id] = (Sizes[Id] or 0) + Packet.Size
end

raknet.add_send_hook(Count)
task.wait(5)
raknet.remove_send_hook(Count)

for Id, Total in Sizes do
    print(`packet {Id}: {Total} bytes`) --> packet 131: 2048 bytes
end
```

The ids and the numbers depend on the game.

## Notes for executor developers

| Field | How to build it | Common mistake |
| --- | --- | --- |
| `Size` | `(bits + 7) >> 3`, because a RakNet `BitStream` counts bits | The number of bits |
| `AsString` | `lua_pushlstring` with the length | `strlen` stops at the first zero byte |
| `AsBuffer` | `lua_newbuffer`, then `memcpy` | A new buffer has only zeros |
| `AsArray` | Read each byte as `uint8_t` | A signed `char` gives negative numbers |
| All | Copy from the data pointer | `BitStream::Read` moves the read offset, so the second read gives nothing |

> [!TIP]
> Mark the object as closed when the callback returns, and raise an error on a later read. A native pointer that you keep points to freed memory.

## See also

- [raknet.addsendhook](raknet.addsendhook.md): sees packets of the client
- [raknet.addreceivehook](raknet.addreceivehook.md): sees packets of the server
- [The net library](net.md): the newer library of Volt
