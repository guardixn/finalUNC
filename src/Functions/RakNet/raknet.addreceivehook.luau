local PacketChecks = require("@finalUNC/Support/Network/PacketChecks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"raknet.addreceivehook">

local Definition: Types.Definition = {
    Name = "raknet.addreceivehook",
    Category = "RakNet",
    Tier = "Optional",
    Aliases = { "raknet.add_receive_hook", "raknet.add_recv_hook", "RakNet.add_receive_hook", "net.on_receive" },
    IsValue = true,
    Purpose = "Calls a function for each packet that the client gets from the server",
    Signature = "raknet.addreceivehook(Callback: (Packet: RakNetPacket) -> ()): ()",
    Lane = "PacketsReceived",
    Timeout = 20,
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "gets the packets of the server",
            Level = "Core",
            Expect = "at least 3 packets with 2 different payloads. No packet at all gives a skip, because some transports hide them, but only if the function refuses a table as the callback",
            Fix = "Call the callbacks from the function where the peer gives a packet to the game. One made-up packet after each add is not traffic of the server",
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
            Name = "AsBuffer has the bytes of AsString",
            Level = "Core",
            Expect = "both fields have the same length and the same bytes for each packet",
            Fix = "Make the buffer with lua_newbuffer and copy the payload into it with memcpy. AsString needs lua_pushlstring, because strlen stops at the first zero byte",
            Run = function(Test: Test)
                PacketChecks.CheckBuffer(Test, "Receive")
            end,
        },
        {
            Name = "Size is the number of bytes",
            Level = "Core",
            Expect = "Size is equal to the length of AsString for each packet. If Truncated is true, Size can be larger",
            Fix = "Use the length field of the received Packet structure, not its bitSize field. If you have only bits, use (bits + 7) >> 3",
            Run = function(Test: Test)
                PacketChecks.CheckSize(Test, "Receive")
            end,
        },
        {
            Name = "PacketId is the first byte",
            Level = "Strict",
            Expect = "PacketId is equal to the first byte of the payload. A missing field gives only a note",
            Fix = "Read byte 0 of the payload as a uint8_t. Do not skip a timestamp message, and do not use a constant",
            Run = function(Test: Test)
                PacketChecks.CheckPacketId(Test, "Receive")
            end,
        },
        {
            Name = "AsArray has one number for each byte",
            Level = "Strict",
            Expect = "entry 1 is the first byte, and each entry is equal to the same byte of AsString",
            Fix = "Read each byte as a uint8_t and write it with lua_rawseti at the index i + 1. A signed char gives negative numbers for bytes from 128",
            Run = function(Test: Test)
                PacketChecks.CheckArray(Test, "Receive")
            end,
        },
        {
            Name = "the callback has the rights of your script",
            Level = "Strict",
            Expect = "checkcaller is true in the callback, and the callback can read each protected property that your script can read",
            Fix = "Set the executor flag, the identity and the capabilities on the thread of the callback before you resume it. The receive path often has its own thread, so correct it there too",
            Run = function(Test: Test)
                PacketChecks.CheckRights(Test, "Receive")
            end,
        },
        {
            Name = "refuses a value that is not a function",
            Level = "Strict",
            Expect = "an error for a table, a string, a number and nil",
            Fix = "Check argument 1 with luaL_checktype(L, 1, LUA_TFUNCTION) before you store it. If you store another value, the error comes later, in the network path, for each packet. If the library has a setting, turn it on before you run this check",
            Run = function(Test: Test)
                PacketChecks.CheckBadCallbacks(Test, "Receive")
            end,
        },
    }),
}

return Definition
