local PacketChecks = require("@finalUNC/Support/Network/PacketChecks")
local PacketRecorder = require("@finalUNC/Support/Network/PacketRecorder")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"RakNet.OnPacketSend">

local Definition: Types.Definition = {
    Name = "RakNet.OnPacketSend",
    Category = "RakNet",
    Tier = "Extended",
    Aliases = {
        "raknet.OnPacketSend",
        "net.on_send",
        "raknet.addsendhook",
        "raknet.add_send_hook",
        "RakNet.add_send_hook",
    },
    IsValue = true,
    Purpose = "A signal that passes each packet before the client sends it",
    Signature = "RakNet.OnPacketSend:Connect(Callback: (Packet: RakNetPacket) -> ()): RakNetSignalConnection",
    Lane = "PacketsSent",
    Timeout = 25,
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "passes the packets of the client",
            Level = "Core",
            Expect = "at least 3 packets with 2 different payloads, if a callback of raknet.addsendhook gets them too",
            Fix = "Call the listeners of this signal from the same place as the callbacks of raknet.addsendhook. With only the net library, call them from the function that sends a packet",
            Run = function(Test: Test)
                RakNet.CheckTraffic(Test, "Send")
            end,
        },
        {
            Name = "sees the data of a remote",
            Level = "Core",
            Expect = "in the finalUNC lobby, random bytes that a RemoteFunction sends are in the packets",
            Fix = "Hook the function that gives each message to the peer, before it is encrypted. If only small packets arrive here, you hook the acknowledgements or one of several send functions",
            Run = function(Test: Test)
                RakNet.CheckRemote(Test, "Send")
            end,
        },
        {
            Name = "Disconnect stops the listener",
            Level = "Core",
            Expect = "no packet after Disconnect, while a new listener still gets packets",
            Fix = "Let the connection keep the id of its own entry, and erase that entry in Disconnect",
            Run = function(Test: Test)
                PacketChecks.CheckRemoval(Test, "Send")
            end,
        },
        {
            Name = "each packet has its bytes",
            Level = "Core",
            Expect = "AsString gives a string with at least 1 byte. On the net library, GetData gives a buffer with at least 1 byte",
            Fix = "Copy the payload with its length when the script reads it. An empty result means that you read the packet after its data was moved or freed",
            Run = function(Test: Test)
                PacketChecks.CheckPayload(Test, "Send")
            end,
        },
        {
            Name = "GetChannel gives a ChannelId",
            Level = "Core",
            Expect = "on the net library, the result is equal to one of the values in ChannelId:GetEnumItems()",
            Fix = "Map the native channel number to your one ChannelId object for it. A number or a new object is never equal to ChannelId.Data",
            Run = function(Test: Test)
                PacketChecks.CheckChannel(Test, "Send")
            end,
        },
        {
            Name = "Connected follows the connection",
            Level = "Strict",
            Expect = "Connected is true after Connect and false after Disconnect",
            Fix = "Look for the entry of the connection when a script reads Connected. A field that you set only in Connect stays true",
            Run = function(Test: Test)
                PacketChecks.CheckConnected(Test, "Send")
            end,
        },
        {
            Name = "the listener has the rights of your script",
            Level = "Strict",
            Expect = "checkcaller is true in the listener, and the listener can read each protected property that your script can read",
            Fix = "Take the executor flag, the identity and the capabilities of the thread that called Connect, and set them on the thread that runs the listener",
            Run = function(Test: Test)
                PacketChecks.CheckRights(Test, "Send")
            end,
        },
        {
            Name = "GetData makes a new buffer",
            Level = "Strict",
            Expect = "on the net library, two calls of GetData give two different buffers",
            Fix = "Make a buffer with lua_newbuffer on each call and copy the bytes into it. With one shared buffer, a script that writes to its copy changes the real packet",
            Run = function(Test: Test)
                for _, v: PacketRecorder.Sample in PacketChecks.NetTraffic(Test, "Send").Samples do
                    Test:True(v.IsNewBuffer, "the second result of Packet:GetData is another buffer")
                end
            end,
        },
        {
            Name = "the packet expires after the listener",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "on the net library, GetData raises an error or gives nil when the listener has ended",
            Fix = "Set a closed flag in the packet object when the last listener returns, and look at it in each method. The native packet is freed then, so a late read crashes the client",
            Run = function(Test: Test)
                PacketChecks.NetTraffic(Test, "Send")

                local Recorder = RakNet.Listen(Test, "Send")

                Recorder.KeepsLast = true
                Test:Until(function()
                    return Recorder.Last
                end, 5)

                local Packet = Recorder.Last

                PacketChecks.Remove(Test, Recorder)

                if not Packet then
                    Test:Skip("the client sent no packet in 5 seconds")
                end

                Test:GivesNone("GetData after the listener ended", function(): any
                    return Packet:GetData()
                end)
            end,
        },
    }),
}

return Definition
