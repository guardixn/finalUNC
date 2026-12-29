# raknet.addreceivehook

Calls a function for each packet that the client gets from the server. A script uses it to study what the server sends.

**Optional** | RakNet | Aliases: `raknet.add_receive_hook`, `raknet.add_recv_hook`, `RakNet.add_receive_hook`

## Syntax

```luau
raknet.addreceivehook(Callback: (Packet: RakNetPacket) -> ()): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Callback` | `(Packet: RakNetPacket) -> ()` | Gets one [RakNetPacket](Packet.md) for each packet |

## Returns

Nothing on Potassium, Saiko and Athena. Real, Ionize and Lynx return the callback.

## Behavior

- The callback runs before the game handles the packet.
- `Priority`, `Reliability` and `OrderingChannel` can be `nil`, because they tell how a packet is sent.
- The hook can be silent. Saiko and Athena document that it depends on the transport of the client.
- A slow callback holds up all traffic from the server.

> [!WARNING]
> Packet hooks can lead to a disconnect or a ban. Use them only if you accept that risk.

## Errors

| When | What happens |
| --- | --- |
| `Callback` is not a function | An error |
| The library is off | An error on Saiko, no effect on Lynx, and no function at all on Athena and Real |

## Example

```luau
local Bytes = 0

local function Listen(Packet)
    Bytes += Packet.Size
end

raknet.addreceivehook(Listen)
task.wait(2)
raknet.removereceivehook(Listen)
print(Bytes > 0) --> true
```

On a transport that hides received packets, the example prints `false`.

## Notes for executor developers

1. Hook the function where the peer gives a packet to the game, after decryption.
2. Use the `length` field of the `Packet` structure of RakNet. The field `bitSize` counts bits.
3. Copy the bytes, and run the callback on a thread with the identity and the caller flag of a script.
4. Keep the callbacks in a list with a mutex, as for [raknet.addsendhook](raknet.addsendhook.md).

> [!NOTE]
> Do not put a made-up packet in the queue when a script adds a hook. A script cannot tell it from data of the server, and the check asks for different packets.

## What finalUNC checks

The checks only watch, and the report never shows payload bytes. If the library is off or the hook is silent, they are skipped. A silent hook fails when it also accepts a table as the callback, because an empty function does the same. An executor that has only `net.on_receive` gets no result here, because [RakNet.OnPacketReceive](RakNet.OnPacketReceive.md) counts it.

These checks count only in the finalUNC lobby, where the hook must see [the data of a remote](raknet.addsendhook.md#what-finalunc-checks). In other games they are skipped, and only a wrong result shows.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gets the packets of the server | Core | at least 3 packets with 2 different payloads. No packet at all gives a skip, because some transports hide them, but only if the function refuses a table as the callback | Call the callbacks from the function where the peer gives a packet to the game. One made-up packet after each add is not traffic of the server |
| sees the data of a remote | Core | in the finalUNC lobby, random bytes that a RemoteFunction brings back are in the packets | Hook the place where each decrypted message goes to the game. If only small packets arrive here, you hook one of several receive functions |
| AsBuffer has the bytes of AsString | Core | both fields have the same length and the same bytes for each packet | Make the buffer with lua_newbuffer and copy the payload into it with memcpy. AsString needs lua_pushlstring, because strlen stops at the first zero byte |
| Size is the number of bytes | Core | Size is equal to the length of AsString for each packet. If Truncated is true, Size can be larger | Use the length field of the received Packet structure, not its bitSize field. If you have only bits, use (bits + 7) >> 3 |
| PacketId is the first byte | Strict | PacketId is equal to the first byte of the payload. A missing field gives only a note | Read byte 0 of the payload as a uint8_t. Do not skip a timestamp message, and do not use a constant |
| AsArray has one number for each byte | Strict | entry 1 is the first byte, and each entry is equal to the same byte of AsString | Read each byte as a uint8_t and write it with lua_rawseti at the index i + 1. A signed char gives negative numbers for bytes from 128 |
| the callback has the rights of your script | Strict | checkcaller is true in the callback, and the callback can read each protected property that your script can read | Set the executor flag, the identity and the capabilities on the thread of the callback before you resume it. The receive path often has its own thread, so correct it there too |
| refuses a value that is not a function | Strict | an error for a table, a string, a number and nil | Check argument 1 with luaL_checktype(L, 1, LUA_TFUNCTION) before you store it. If you store another value, the error comes later, in the network path, for each packet. If the library has a setting, turn it on before you run this check |
<!-- checks:end -->

## See also

- [raknet.removereceivehook](raknet.removereceivehook.md): stops the callback
- [raknet.addsendhook](raknet.addsendhook.md): the other direction
- [The net library](net.md): how both libraries count
