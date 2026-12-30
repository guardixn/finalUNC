local PacketChecks = require("@finalUNC/Support/Network/PacketChecks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"raknet.send">

local ChannelNames: { string } = {
    "Chat",
    "Data",
    "DataImmediate",
    "DataUnreliable",
    "DataWithReceipt",
    "Isr",
    "Physics",
    "PhysicsTouches",
    "Security",
    "LowPrioritySecurity",
    "HighPrioritySecurity",
    "Input",
    "LargeReplicator",
    "Terrain",
}

local Definition: Types.Definition = {
    Name = "raknet.send",
    Category = "RakNet",
    Tier = "Extended",
    Aliases = { "raknet.Send", "RakNet.send", "RakNet.Send", "net.send" },
    Purpose = "Sends raw packet data to the server",
    Signature = "raknet.send(Data: buffer | string | {number}, Priority: number?, Reliability: number?, OrderingChannel: number?): ()",
    Blind = "A real packet can disconnect the player, so the checks never send one. They prove only that the function refuses a call with no data",
    Lane = "RakNet",
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "refuses a call with no data",
            Level = "Core",
            Expect = "an error for no argument and for nil",
            Fix = "Check that argument 1 holds bytes before you do any other work. A send with no data must not reach the peer",
            Run = function(Test: Test)
                RakNet.Require(Test)
                Test:Note("finalUNC did not send a packet, so it cannot prove that sending works")
                Test:Rejects("no argument", Test.Target)
                Test:Rejects("nil as the data", Test.Target, nil)
            end,
        },
        {
            Name = "refuses a function as the data",
            Level = "Strict",
            Expect = "an error, because a function has no bytes",
            Fix = "Use lua_type on argument 1 and accept only LUA_TSTRING, LUA_TBUFFER and LUA_TTABLE, or only LUA_TBUFFER for net.send. luaL_tolstring turns each value into text, and that text would go to the server",
            Run = function(Test: Test)
                RakNet.Require(Test)
                Test:Rejects("a function as the data", Test.Target, function() end)
            end,
        },
        {
            Name = "ChannelId has every channel",
            Level = "Strict",
            Expect = "on the net library, GetEnumItems of ChannelId lists the 14 documented channels, and ChannelId has a field with each name",
            Fix = "Make one object for each channel of the transport and give it the Name of the docs. A script picks the channel for net.send by that name",
            Run = function(Test: Test)
                RakNet.Require(Test)

                if Test.TargetName ~= "net.send" then
                    Test:Skip("only the net library of Volt uses ChannelId. This function takes a priority")
                end

                local Names: { string } = {}

                for _, v: any in PacketChecks.Channels(Test) do
                    table.insert(Names, v.Name)
                end

                for _, v: string in ChannelNames do
                    Test:Contains(Names, v, "the names of the channels")
                    Test:Equal(Test:Has("ChannelId")[v].Name, v, `the Name of ChannelId.{v}`)
                end
            end,
        },
    }),
}

return Definition
