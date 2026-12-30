local PacketChecks = require("@finalUNC/Support/Network/PacketChecks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"raknet.removesendhook">

local Definition: Types.Definition = {
    Name = "raknet.removesendhook",
    Category = "RakNet",
    Tier = "Extended",
    Aliases = { "raknet.remove_send_hook", "RakNet.remove_send_hook", "net.on_send" },
    IsValue = true,
    Purpose = "Stops one callback that raknet.addsendhook added",
    Signature = "raknet.removesendhook(Callback: (Packet: RakNetPacket) -> ()): ()",
    Lane = "PacketsSent",
    Timeout = 25,
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "stops the callback",
            Level = "Core",
            Expect = "the callback gets no packet after its removal, while a new hook still gets packets",
            Fix = "Find the entry by the closure, for example with lua_topointer. A new lua_ref for the argument gives another number each time, so a comparison of refs finds nothing",
            Run = function(Test: Test)
                PacketChecks.CheckRemoval(Test, "Send")
            end,
        },
        {
            Name = "keeps the other hooks",
            Level = "Strict",
            Expect = "a second callback still gets packets after the removal of the first one",
            Fix = "Erase only the entry of the given callback. Do not clear the list and do not remove the native hook while the list has entries",
            Run = function(Test: Test)
                PacketChecks.CheckOthersStay(Test, "Send")
            end,
        },
        {
            Name = "ignores a function that is not a hook",
            Level = "Strict",
            Expect = "no error for a function that was never added",
            Fix = "Return with no work when the search finds no entry. Do not erase at the end iterator, because that crashes the client",
            Run = function(Test: Test)
                RakNet.Require(Test)
                Test:Runs("the removal of a function that was never added", Test.Target, function() end)
            end,
        },
        {
            Name = "the callback can be added again",
            Level = "Strict",
            Expect = "after a removal and a new add, the same callback gets packets again",
            Fix = "Delete the entry fully on removal. If you only mark it as removed, the next add sees the old mark or thinks that the callback is already in the list",
            Run = function(Test: Test)
                PacketChecks.CheckAddAgain(Test, "Send")
            end,
        },
    }),
}

return Definition
