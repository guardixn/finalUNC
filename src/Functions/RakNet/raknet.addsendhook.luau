local PacketChecks = require("@finalUNC/Support/Network/PacketChecks")
local PacketRecorder = require("@finalUNC/Support/Network/PacketRecorder")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"raknet.addsendhook">

local function CheckRange(Test: Test, Sample: PacketRecorder.Sample, Field: string, Maximum: number): ()
    local Value: number = Test:Type(Sample.Fields[Field], "number", `Packet.{Field}`)
    local Minimum: number = Sample.Fields.Transport == "RbxTransport" and -1 or 0

    if Value % 1 ~= 0 or Value < Minimum or Value > Maximum then
        Test:Fail(`Packet.{Field}`, `a whole number from {Minimum} to {Maximum}`, tostring(Value))
    end
end

local Definition: Types.Definition = {
    Name = "raknet.addsendhook",
    Category = "RakNet",
    Tier = "Extended",
    Aliases = { "raknet.add_send_hook", "RakNet.add_send_hook", "net.on_send" },
    IsValue = true,
    Purpose = "Calls a function for each packet before the client sends it",
    Signature = "raknet.addsendhook(Callback: (Packet: RakNetPacket) -> ()): ()",
    Lane = "PacketsSent",
    Timeout = 20,
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "gets the packets of the client",
            Level = "Core",
            Expect = "at least 3 packets with 2 different payloads, because a connected client always sends",
            Fix = "Hook the Send function of the RakNet peer and call each callback of your list from there. A callback that you store and never call, or one made-up packet, is not enough",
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
            Name = "AsBuffer has the bytes of AsString",
            Level = "Core",
            Expect = "both fields have the same length and the same bytes for each packet",
            Fix = "Make the buffer with lua_newbuffer and copy the payload into it with memcpy. A buffer with the correct size and only zeros means that the copy is missing. AsString needs lua_pushlstring, because strlen stops at the first zero byte",
            Run = function(Test: Test)
                PacketChecks.CheckBuffer(Test, "Send")
            end,
        },
        {
            Name = "Size is the number of bytes",
            Level = "Core",
            Expect = "Size is equal to the length of AsString for each packet. If Truncated is true, Size can be larger",
            Fix = "A RakNet BitStream counts bits. Use (bits + 7) >> 3 to get the bytes",
            Run = function(Test: Test)
                PacketChecks.CheckSize(Test, "Send")
            end,
        },
        {
            Name = "PacketId is the first byte",
            Level = "Strict",
            Expect = "PacketId is equal to the first byte of the payload. A missing field gives only a note",
            Fix = "Read byte 0 of the payload as a uint8_t. Do not skip a timestamp message, and do not use a constant",
            Run = function(Test: Test)
                PacketChecks.CheckPacketId(Test, "Send")
            end,
        },
        {
            Name = "AsArray has one number for each byte",
            Level = "Strict",
            Expect = "entry 1 is the first byte, and each entry is equal to the same byte of AsString",
            Fix = "Read each byte as a uint8_t and write it with lua_rawseti at the index i + 1. A signed char gives negative numbers for bytes from 128",
            Run = function(Test: Test)
                PacketChecks.CheckArray(Test, "Send")
            end,
        },
        {
            Name = "the callback has the rights of your script",
            Level = "Strict",
            Expect = "checkcaller is true in the callback, and the callback can read each protected property that your script can read",
            Fix = "Run the callback on a thread that you make like a script thread: copy the executor flag, the identity and the capabilities. A plain lua_newthread from the network code has none of them",
            Run = function(Test: Test)
                PacketChecks.CheckRights(Test, "Send")
            end,
        },
        {
            Name = "shows how the packet is sent",
            Level = "Strict",
            Expect = "Priority is 0 to 3, Reliability is 0 to 7 and OrderingChannel is 0 to 31, all whole numbers. On Lynx, -1 is correct when Transport is RbxTransport",
            Fix = "Read the three values from the arguments of the Send function, in the order of its declaration. A value outside its range usually means that you read the wrong register or stack slot",
            Run = function(Test: Test)
                for _, v: PacketRecorder.Sample in RakNet.Traffic(Test, "Send").Samples do
                    CheckRange(Test, v, "Priority", 3)
                    CheckRange(Test, v, "Reliability", 7)
                    CheckRange(Test, v, "OrderingChannel", 31)
                end
            end,
        },
        {
            Name = "the packet has SetData and Block",
            Level = "Strict",
            Expect = "both members are functions. The check does not call them",
            Fix = "Add SetData and Block to the packet object, so that a script can change or stop a packet",
            Run = function(Test: Test)
                for _, v: PacketRecorder.Sample in RakNet.Traffic(Test, "Send").Samples do
                    Test:Equal(v.Fields.SetData, "function", "the type of Packet.SetData")
                    Test:Equal(v.Fields.Block, "function", "the type of Packet.Block")
                end
            end,
        },
        {
            Name = "AsString can be read two times",
            Level = "Strict",
            Expect = "two reads in one callback give the same bytes",
            Fix = "Copy the bytes from the data pointer of the BitStream. BitStream::Read moves the read offset, so a second read starts at the end and gives nothing",
            Run = function(Test: Test)
                for _, v: PacketRecorder.Sample in RakNet.Traffic(Test, "Send").Samples do
                    Test:True(
                        v.Again == PacketChecks.Payload(Test, v),
                        "the second read of AsString is equal to the first"
                    )
                end
            end,
        },
        {
            Name = "two hooks work at the same time",
            Level = "Strict",
            Expect = "both callbacks get packets",
            Fix = "Keep the callbacks in a list. One slot for the callback removes the hook of another script",
            Run = function(Test: Test)
                local First = PacketChecks.Hook(Test, "Send")
                local Second = RakNet.Listen(Test, "Send")
                local Before: number = First.Count

                Test:Until(function()
                    return First.Count > Before and Second.Count > 0
                end, 5)

                if First.Count == Before and Second.Count == 0 then
                    Test:Skip("the client sent no packet in 5 seconds, so there is nothing to compare")
                end

                Test:Differs(First.Count - Before, 0, "the packets of the first callback after the second hook")
                Test:Differs(Second.Count, 0, "the packets of the second callback")
            end,
        },
        {
            Name = "refuses a value that is not a function",
            Level = "Strict",
            Expect = "an error for a table, a string, a number and nil",
            Fix = "Check argument 1 with luaL_checktype(L, 1, LUA_TFUNCTION) before you store it. If you store another value, the error comes later, in the network path, for each packet. If the library has a setting, turn it on before you run this check",
            Run = function(Test: Test)
                PacketChecks.CheckBadCallbacks(Test, "Send")
            end,
        },
    }),
}

return Definition
