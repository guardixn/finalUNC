local PacketChecks = require("@finalUNC/Support/Network/PacketChecks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"RakNet.OnPacketReceive">

local Definition: Types.Definition = {
    Name = "RakNet.OnPacketReceive",
    Category = "RakNet",
    Tier = "Optional",
    Aliases = {
        "raknet.OnPacketReceive",
        "net.on_receive",
        "raknet.addreceivehook",
        "raknet.add_receive_hook",
        "raknet.add_recv_hook",
        "RakNet.add_receive_hook",
    },
    IsValue = true,
    Purpose = "A signal that passes each packet that the client gets from the server",
    Signature = "RakNet.OnPacketReceive:Connect(Callback: (Packet: RakNetPacket) -> ()): RakNetSignalConnection",
    Lane = "PacketsReceived",
    Timeout = 25,
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "passes the packets of the server",
            Level = "Core",
            Expect = "at least 3 packets with 2 different payloads, if a callback of raknet.addreceivehook gets them too",
            Fix = "Call the listeners of this signal from the same place as the callbacks of raknet.addreceivehook. With only the net library, call them from the function that gives a packet to the game",
            Run = function(Test: Test)
                RakNet.CheckTraffic(Test, "Receive")
            end,
        },
        {
            Name = "sees the data of a remote",
            Level = "Core",
            Expect = "in the finalUNC lobby, random bytes that a RemoteFunction brings back are in the packets",
            Fix = "Hook the place where each decrypted message goes to the game. If only small packets arrive here, you hook one of several receive functions",
            Run = function(Test: Test)
                RakNet.CheckRemote(Test, "Receive")
            end,
        },
        {
            Name = "Disconnect stops the listener",
            Level = "Core",
            Expect = "no packet after Disconnect, while a new listener still gets packets",
            Fix = "Let the connection keep the id of its own entry, and erase that entry in Disconnect",
            Run = function(Test: Test)
                PacketChecks.CheckRemoval(Test, "Receive")
            end,
        },
        {
            Name = "each packet has its bytes",
            Level = "Core",
            Expect = "AsString gives a string with at least 1 byte. On the net library, GetData gives a buffer with at least 1 byte",
            Fix = "Copy the payload with its length when the script reads it. An empty result means that you read the packet after its data was moved or freed",
            Run = function(Test: Test)
                PacketChecks.CheckPayload(Test, "Receive")
            end,
        },
        {
            Name = "GetChannel gives a ChannelId",
            Level = "Core",
            Expect = "on the net library, the result is equal to one of the values in ChannelId:GetEnumItems()",
            Fix = "Map the native channel number to your one ChannelId object for it. A number or a new object is never equal to ChannelId.Data",
            Run = function(Test: Test)
                PacketChecks.CheckChannel(Test, "Receive")
            end,
        },
        {
            Name = "Connected follows the connection",
            Level = "Strict",
            Expect = "Connected is true after Connect and false after Disconnect",
            Fix = "Look for the entry of the connection when a script reads Connected. A field that you set only in Connect stays true",
            Run = function(Test: Test)
                PacketChecks.CheckConnected(Test, "Receive")
            end,
        },
        {
            Name = "the listener has the rights of your script",
            Level = "Strict",
            Expect = "checkcaller is true in the listener, and the listener can read each protected property that your script can read",
            Fix = "Take the executor flag, the identity and the capabilities of the thread that called Connect, and set them on the thread that runs the listener",
            Run = function(Test: Test)
                PacketChecks.CheckRights(Test, "Receive")
            end,
        },
    }),
}

return Definition
