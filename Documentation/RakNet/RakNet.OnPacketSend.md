# RakNet.OnPacketSend

A signal that passes each packet before the client sends it. It does the work of [raknet.addsendhook](raknet.addsendhook.md), with a connection that you can close.

**Extended** | [RakNet](../README.md#raknet) | Also named `raknet.OnPacketSend`, `net.on_send`

## Syntax

```luau
RakNet.OnPacketSend:Connect(Callback: (Packet: RakNetPacket) -> ()): RakNetSignalConnection
net.on_send:Connect(Callback: (Packet: Packet) -> ()): VoltConnection
```

## Example

```luau
local Signal = net and net.on_send or RakNet.OnPacketSend
local Count = 0
local Connection = Signal:Connect(function(Packet)
    Count += 1
end)

task.wait(2)
Connection:Disconnect()
print(Count > 0, Connection.Connected) --> true false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Callback` | `(Packet) -> ()` | Gets a [RakNetPacket](Packet.md) on Real, and a [Packet of net](net.md#the-packet-of-net) on Volt |

## Returns

| Member | Type | Description |
| --- | --- | --- |
| `Connected` | `boolean` | `true` while the connection is active |
| `Disconnect` | `(self) -> ()` | Removes the listener |

## Behavior

- The listener runs one time for each packet that the client sends.
- After `Disconnect`, it gets nothing more and `Connected` is `false`.
- The packet is valid only while the listener runs.
- The listener has the rights of your script.
- On Real, the signal does not exist while the library is off.

## Errors

The docs name no error. Give `Connect` a function.

## How to build it

1. Use one native hook for this signal and for `raknet.addsendhook`. Two hooks on one function are slow and hard to remove.
2. Give each connection its own id. If you compare functions, two connections with the same function close together.
3. Run the listener on a thread with the identity and the caller flag of the thread that called `Connect`.
4. Close the packet object after the last listener returns.

> [!NOTE]
> `GetData` of `net` returns a copy. If it returns a view of the real bytes, a script that only wants to read can change the packet.

## What finalUNC checks

The checks only watch. They never change, block or send a packet. An executor that has only hook functions is skipped here, because [raknet.addsendhook](raknet.addsendhook.md) counts it. If the executor has both and only the signal is silent, the check fails.

These checks count only in the finalUNC lobby, where the hook must see [the data of a remote](raknet.addsendhook.md#what-finalunc-checks). In other games they are skipped, and only a wrong result shows.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"RakNet.OnPacketSend"}}
```

**Core checks (5)**

<details>
<summary>passes the packets of the client</summary>

**Expected:** at least 3 packets with 2 different payloads, if a callback of raknet.addsendhook gets them too

**How to fix:** Call the listeners of this signal from the same place as the callbacks of raknet.addsendhook. With only the net library, call them from the function that sends a packet

</details>
<details>
<summary>sees the data of a remote</summary>

**Expected:** in the finalUNC lobby, random bytes that a RemoteFunction sends are in the packets

**How to fix:** Hook the function that gives each message to the peer, before it is encrypted. If only small packets arrive here, you hook the acknowledgements or one of several send functions

</details>
<details>
<summary>Disconnect stops the listener</summary>

**Expected:** no packet after Disconnect, while a new listener still gets packets

**How to fix:** Let the connection keep the id of its own entry, and erase that entry in Disconnect

</details>
<details>
<summary>each packet has its bytes</summary>

**Expected:** AsString gives a string with at least 1 byte. On the net library, GetData gives a buffer with at least 1 byte

**How to fix:** Copy the payload with its length when the script reads it. An empty result means that you read the packet after its data was moved or freed

</details>
<details>
<summary>GetChannel gives a ChannelId</summary>

**Expected:** on the net library, the result is equal to one of the values in ChannelId:GetEnumItems()

**How to fix:** Map the native channel number to your one ChannelId object for it. A number or a new object is never equal to ChannelId.Data

</details>

**Edge cases (4)**

<details>
<summary>Connected follows the connection</summary>

**Expected:** Connected is true after Connect and false after Disconnect

**How to fix:** Look for the entry of the connection when a script reads Connected. A field that you set only in Connect stays true

</details>
<details>
<summary>the listener has the rights of your script</summary>

**Expected:** checkcaller is true in the listener, and the listener can read each protected property that your script can read

**How to fix:** Take the executor flag, the identity and the capabilities of the thread that called Connect, and set them on the thread that runs the listener

</details>
<details>
<summary>GetData makes a new buffer</summary>

**Expected:** on the net library, two calls of GetData give two different buffers

**How to fix:** Make a buffer with lua\_newbuffer on each call and copy the bytes into it. With one shared buffer, a script that writes to its copy changes the real packet

</details>
<details>
<summary>the packet expires after the listener</summary>

**Expected:** on the net library, GetData raises an error or gives nil when the listener has ended

**How to fix:** Set a closed flag in the packet object when the last listener returns, and look at it in each method. The native packet is freed then, so a late read crashes the client

</details>
<!-- checks:end -->

## See also

- [RakNet.OnPacketReceive](RakNet.OnPacketReceive.md): the other direction
- [The net library](net.md): how both libraries count
