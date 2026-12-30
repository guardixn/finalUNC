local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"raknet.receive">

local Definition: Types.Definition = {
    Name = "raknet.receive",
    Category = "RakNet",
    Tier = "Optional",
    Aliases = { "RakNet.receive", "net.receive" },
    Purpose = "Makes the client handle data as if the server sent it",
    Signature = "raknet.receive(Data: buffer | string): ()",
    Blind = "A packet that is not well formed disconnects the client, so the checks never pass one in. They prove only that the function refuses a call with no data",
    Lane = "RakNet",
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "refuses a call with no data",
            Level = "Core",
            Expect = "an error for no argument and for nil",
            Fix = "Check that argument 1 holds bytes before you do any other work. An empty packet in the receive queue makes the client read a message id that does not exist",
            Run = function(Test: Test)
                RakNet.Require(Test)
                Test:Note("finalUNC did not pass a packet to the client, so it cannot prove that this function works")
                Test:Rejects("no argument", Test.Target)
                Test:Rejects("nil as the data", Test.Target, nil)
            end,
        },
        {
            Name = "refuses a function as the data",
            Level = "Strict",
            Expect = "an error, because a function has no bytes",
            Fix = "Use lua_type on argument 1 and accept only the types that hold bytes. luaL_tolstring turns each value into text, and the client would read that text as a packet",
            Run = function(Test: Test)
                RakNet.Require(Test)
                Test:Rejects("a function as the data", Test.Target, function() end)
            end,
        },
    }),
}

return Definition
