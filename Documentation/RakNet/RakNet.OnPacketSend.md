# RakNet.OnPacketSend

A signal that passes each packet before the client sends it. It does the work of [raknet.addsendhook](raknet.addsendhook.md), with a connection that you can close.

**Extended** | RakNet | Aliases: `raknet.OnPacketSend`, `net.on_send`

## Syntax

```luau
RakNet.OnPacketSend:Connect(Callback: (Packet: RakNetPacket) -> ()): RakNetSignalConnection
net.on_send:Connect(Callback: (Packet: Packet) -> ()): VoltConnection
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

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| passes the packets of the client | Core | at least 3 packets with 2 different payloads, if a callback of raknet.addsendhook gets them too | Call the listeners of this signal from the same place as the callbacks of raknet.addsendhook. With only the net library, call them from the function that sends a packet |
| sees the data of a remote | Core | in the finalUNC lobby, random bytes that a RemoteFunction sends are in the packets | Hook the function that gives each message to the peer, before it is encrypted. If only small packets arrive here, you hook the acknowledgements or one of several send functions |
| Disconnect stops the listener | Core | no packet after Disconnect, while a new listener still gets packets | Let the connection keep the id of its own entry, and erase that entry in Disconnect |
| each packet has its bytes | Core | AsString gives a string with at least 1 byte. On the net library, GetData gives a buffer with at least 1 byte | Copy the payload with its length when the script reads it. An empty result means that you read the packet after its data was moved or freed |
| GetChannel gives a ChannelId | Core | on the net library, the result is equal to one of the values in ChannelId:GetEnumItems() | Map the native channel number to your one ChannelId object for it. A number or a new object is never equal to ChannelId.Data |
| Connected follows the connection | Strict | Connected is true after Connect and false after Disconnect | Look for the entry of the connection when a script reads Connected. A field that you set only in Connect stays true |
| the listener has the rights of your script | Strict | checkcaller is true in the listener, and the listener can read each protected property that your script can read | Take the executor flag, the identity and the capabilities of the thread that called Connect, and set them on the thread that runs the listener |
| GetData makes a new buffer | Strict | on the net library, two calls of GetData give two different buffers | Make a buffer with lua_newbuffer on each call and copy the bytes into it. With one shared buffer, a script that writes to its copy changes the real packet |
| the packet expires after the listener | Strict | on the net library, GetData raises an error or gives nil when the listener has ended | Set a closed flag in the packet object when the last listener returns, and look at it in each method. The native packet is freed then, so a late read crashes the client |
<!-- checks:end -->

## See also

- [RakNet.OnPacketReceive](RakNet.OnPacketReceive.md): the other direction
- [The net library](net.md): how both libraries count
