# raknet.addsendhook

Calls a function for each packet before the client sends it. A script uses it to study what the client tells the server.

**Extended** | [RakNet](../README.md#raknet) | Also named `raknet.add_send_hook`, `RakNet.add_send_hook`

## Syntax

```luau
raknet.addsendhook(Callback: (Packet: RakNetPacket) -> ()): ()
```

## Example

```luau
local Count = 0

local function Listen(Packet)
    Count += 1
end

raknet.addsendhook(Listen)
task.wait(2)
raknet.removesendhook(Listen)
print(Count > 0) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Callback` | `(Packet: RakNetPacket) -> ()` | Gets one [RakNetPacket](Packet.md) for each packet |

## Returns

Nothing on most executors. Real and Lynx return the callback.

## Behavior

- The callback runs one time for each packet. A connected client sends all the time, also when the player does nothing.
- The packet is valid only while the callback runs.
- More than one callback can be active.
- The callback runs with the rights of your script.
- A second add of the same function does not add a second callback on Saiko, Lynx and Real.
- Most executors have a setting for this library, and it is often off. Ask [raknet.is_enabled](raknet.is_enabled.md) first.

> [!WARNING]
> Packet hooks can lead to a disconnect or a ban. Use them only if you accept that risk.

## Errors

| When | What happens |
| --- | --- |
| `Callback` is not a function | An error |
| The library is off | An error on Saiko, no effect on Lynx, and no function at all on Athena and Real |

## How to build it

1. Hook the `Send` function of the RakNet peer. The first byte is still a message id there. Below that layer the data is encrypted.
2. Copy the bytes before you run Luau code. The client can send from another OS thread, and that thread must not enter the VM without its lock.
3. Hold each callback with `lua_ref`, in a list with a mutex.
4. Run each callback on a thread with the identity and the caller flag of a script, and protect it with `lua_pcall`. An error must not lose the packet.

Common mistakes:

- One slot for the callback removes the hook of another script.
- `Size` gives bits, or `AsString` stops at the first zero byte. The page [RakNetPacket](Packet.md) explains each field.

## What finalUNC checks

The checks only watch. They never change, block or send a packet, and the report never shows payload bytes. If the library is off, they are skipped. An executor that has only `net.on_send` gets no result here, because [RakNet.OnPacketSend](RakNet.OnPacketSend.md) counts it.

An executor could also invent packets, and a script would not notice. So finalUNC calls a RemoteFunction of its own lobby with 480 random bytes, and the hook must see them. If no packet shows the bytes in plain form, finalUNC compares how much data passes during the call and before it, 12 times.

Other games have no remote that may carry test data. The checks are skipped there, and only a wrong result shows.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"raknet.addsendhook"}}
```

**Core checks (4)**

<details>
<summary>gets the packets of the client</summary>

**Expected:** at least 3 packets with 2 different payloads, because a connected client always sends

**How to fix:** Hook the Send function of the RakNet peer and call each callback of your list from there. A callback that you store and never call, or one made-up packet, is not enough

</details>
<details>
<summary>sees the data of a remote</summary>

**Expected:** in the finalUNC lobby, random bytes that a RemoteFunction sends are in the packets

**How to fix:** Hook the function that gives each message to the peer, before it is encrypted. If only small packets arrive here, you hook the acknowledgements or one of several send functions

</details>
<details>
<summary>AsBuffer has the bytes of AsString</summary>

**Expected:** both fields have the same length and the same bytes for each packet

**How to fix:** Make the buffer with lua\_newbuffer and copy the payload into it with memcpy. A buffer with the correct size and only zeros means that the copy is missing. AsString needs lua\_pushlstring, because strlen stops at the first zero byte

</details>
<details>
<summary>Size is the number of bytes</summary>

**Expected:** Size is equal to the length of AsString for each packet. If Truncated is true, Size can be larger

**How to fix:** A RakNet BitStream counts bits. Use (bits + 7) \>\> 3 to get the bytes

</details>

**Edge cases (8)**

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

**How to fix:** Run the callback on a thread that you make like a script thread: copy the executor flag, the identity and the capabilities. A plain lua\_newthread from the network code has none of them

</details>
<details>
<summary>shows how the packet is sent</summary>

**Expected:** Priority is 0 to 3, Reliability is 0 to 7 and OrderingChannel is 0 to 31, all whole numbers. On Lynx, -1 is correct when Transport is RbxTransport

**How to fix:** Read the three values from the arguments of the Send function, in the order of its declaration. A value outside its range usually means that you read the wrong register or stack slot

</details>
<details>
<summary>the packet has SetData and Block</summary>

**Expected:** both members are functions. The check does not call them

**How to fix:** Add SetData and Block to the packet object, so that a script can change or stop a packet

</details>
<details>
<summary>AsString can be read two times</summary>

**Expected:** two reads in one callback give the same bytes

**How to fix:** Copy the bytes from the data pointer of the BitStream. BitStream::Read moves the read offset, so a second read starts at the end and gives nothing

</details>
<details>
<summary>two hooks work at the same time</summary>

**Expected:** both callbacks get packets

**How to fix:** Keep the callbacks in a list. One slot for the callback removes the hook of another script

</details>
<details>
<summary>refuses a value that is not a function</summary>

**Expected:** an error for a table, a string, a number and nil

**How to fix:** Check argument 1 with luaL\_checktype(L, 1, LUA\_TFUNCTION) before you store it. If you store another value, the error comes later, in the network path, for each packet. If the library has a setting, turn it on before you run this check

</details>
<!-- checks:end -->

## See also

- [raknet.removesendhook](raknet.removesendhook.md): stops the callback
- [raknet.addreceivehook](raknet.addreceivehook.md): the other direction
- [The net library](net.md): how both libraries count
