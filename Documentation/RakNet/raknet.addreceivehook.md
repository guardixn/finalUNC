# raknet.addreceivehook

Calls a function for each packet that the client gets from the server. A script uses it to study what the server sends.

**Optional** | [RakNet](../README.md#raknet) | Also named `raknet.add_receive_hook`, `raknet.add_recv_hook`, `RakNet.add_receive_hook`

## Syntax

```luau
raknet.addreceivehook(Callback: (Packet: RakNetPacket) -> ()): ()
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"raknet.addreceivehook"}}
```

**Core checks (4)**

<details>
<summary>gets the packets of the server</summary>

**Expected:** at least 3 packets with 2 different payloads. No packet at all gives a skip, because some transports hide them, but only if the function refuses a table as the callback

**How to fix:** Call the callbacks from the function where the peer gives a packet to the game. One made-up packet after each add is not traffic of the server

</details>
<details>
<summary>sees the data of a remote</summary>

**Expected:** in the finalUNC lobby, random bytes that a RemoteFunction brings back are in the packets

**How to fix:** Hook the place where each decrypted message goes to the game. If only small packets arrive here, you hook one of several receive functions

</details>
<details>
<summary>AsBuffer has the bytes of AsString</summary>

**Expected:** both fields have the same length and the same bytes for each packet

**How to fix:** Make the buffer with lua\_newbuffer and copy the payload into it with memcpy. AsString needs lua\_pushlstring, because strlen stops at the first zero byte

</details>
<details>
<summary>Size is the number of bytes</summary>

**Expected:** Size is equal to the length of AsString for each packet. If Truncated is true, Size can be larger

**How to fix:** Use the length field of the received Packet structure, not its bitSize field. If you have only bits, use (bits + 7) \>\> 3

</details>

**Edge cases (4)**

<details>
<summary>PacketId is the first byte</summary>

**Expected:** PacketId is equal to the first byte of the payload. A missing field gives only a note

**How to fix:** Read byte 0 of the payload as a uint8\_t. Do not skip a timestamp message, and do not use a constant

</details>
<details>
<summary>AsArray has one number for each byte</summary>

**Expected:** entry 1 is the first byte, and each entry is equal to the same byte of AsString

**How to fix:** Read each byte as a uint8\_t and write it with lua\_rawseti at the index i + 1. A signed char gives negative numbers for bytes from 128

</details>
<details>
<summary>the callback has the rights of your script</summary>

**Expected:** checkcaller is true in the callback, and the callback can read each protected property that your script can read

**How to fix:** Set the executor flag, the identity and the capabilities on the thread of the callback before you resume it. The receive path often has its own thread, so correct it there too

</details>
<details>
<summary>refuses a value that is not a function</summary>

**Expected:** an error for a table, a string, a number and nil

**How to fix:** Check argument 1 with luaL\_checktype(L, 1, LUA\_TFUNCTION) before you store it. If you store another value, the error comes later, in the network path, for each packet. If the library has a setting, turn it on before you run this check

</details>
<!-- checks:end -->

## See also

- [raknet.removereceivehook](raknet.removereceivehook.md): stops the callback
- [raknet.addsendhook](raknet.addsendhook.md): the other direction
- [The net library](net.md): how both libraries count
