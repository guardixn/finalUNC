# RakNet.OnPacketReceive

A signal that passes each packet from the server. It does the work of [raknet.addreceivehook](raknet.addreceivehook.md), with a connection that you can close.

**Optional** | RakNet | Aliases: `raknet.OnPacketReceive`, `net.on_receive`

## Syntax

```luau
RakNet.OnPacketReceive:Connect(Callback: (Packet: RakNetPacket) -> ()): RakNetSignalConnection
net.on_receive:Connect(Callback: (Packet: Packet) -> ()): VoltConnection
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

- The listener runs before the game handles the packet.
- After `Disconnect`, it gets nothing more and `Connected` is `false`.
- The signal can be silent on some transports, as [raknet.addreceivehook](raknet.addreceivehook.md) explains.
- On Real, the signal does not exist while the library is off.

## Errors

The docs name no error. Give `Connect` a function.

## Example

```luau
local Signal = net and net.on_receive or RakNet.OnPacketReceive
local Count = 0
local Connection = Signal:Connect(function(Packet)
    Count += 1
end)

task.wait(2)
Connection:Disconnect()
print(Connection.Connected) --> false
```

## Notes for executor developers

1. Use the same native hook and the same list as `raknet.addreceivehook`.
2. Give each connection its own id, and look for the entry when a script reads `Connected`.
3. Set the identity and the caller flag on the thread of the listener. The thread that receives packets has neither.
4. Close the packet object after the last listener returns.

## What finalUNC checks

The checks only watch. An executor that has only hook functions is skipped here, because [raknet.addreceivehook](raknet.addreceivehook.md) counts it. If no packet of the server is visible at all, the checks of the traffic are skipped.

These checks count only in the finalUNC lobby, where the hook must see [the data of a remote](raknet.addsendhook.md#what-finalunc-checks). In other games they are skipped, and only a wrong result shows.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| passes the packets of the server | Core | at least 3 packets with 2 different payloads, if a callback of raknet.addreceivehook gets them too | Call the listeners of this signal from the same place as the callbacks of raknet.addreceivehook. With only the net library, call them from the function that gives a packet to the game |
| sees the data of a remote | Core | in the finalUNC lobby, random bytes that a RemoteFunction brings back are in the packets | Hook the place where each decrypted message goes to the game. If only small packets arrive here, you hook one of several receive functions |
| Disconnect stops the listener | Core | no packet after Disconnect, while a new listener still gets packets | Let the connection keep the id of its own entry, and erase that entry in Disconnect |
| each packet has its bytes | Core | AsString gives a string with at least 1 byte. On the net library, GetData gives a buffer with at least 1 byte | Copy the payload with its length when the script reads it. An empty result means that you read the packet after its data was moved or freed |
| GetChannel gives a ChannelId | Core | on the net library, the result is equal to one of the values in ChannelId:GetEnumItems() | Map the native channel number to your one ChannelId object for it. A number or a new object is never equal to ChannelId.Data |
| Connected follows the connection | Strict | Connected is true after Connect and false after Disconnect | Look for the entry of the connection when a script reads Connected. A field that you set only in Connect stays true |
| the listener has the rights of your script | Strict | checkcaller is true in the listener, and the listener can read each protected property that your script can read | Take the executor flag, the identity and the capabilities of the thread that called Connect, and set them on the thread that runs the listener |
<!-- checks:end -->

## See also

- [RakNet.OnPacketSend](RakNet.OnPacketSend.md): the other direction
- [The net library](net.md): how both libraries count
