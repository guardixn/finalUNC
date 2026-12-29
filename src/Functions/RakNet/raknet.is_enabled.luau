local PacketRecorder = require("@finalUNC/Support/PacketRecorder")
local Proof = require("@finalUNC/Support/Proof")
local RakNet = require("@finalUNC/Support/RakNet")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"raknet.is_enabled">

local Definition: Types.Definition = {
    Name = "raknet.is_enabled",
    Category = "RakNet",
    Tier = "Extended",
    Aliases = { "RakNet.is_enabled", "raknet.enabled", "RakNet.enabled", "raknet.isenabled", "net.is_available" },
    IsValue = true,
    Purpose = "Tells if the packet library is turned on",
    Signature = "raknet.is_enabled(): boolean",
    Lane = "RakNet",
    Cases = Proof.AfterEach(RakNet.NeedPackets, {
        {
            Name = "gives a boolean",
            Level = "Core",
            Expect = "exactly true or false, from a call or from the field itself. With false the check is skipped, because a function that always returns false looks the same",
            Fix = "Push the setting with lua_pushboolean and return 1 value. This function must also work while the library is off, so do not put it behind the check that the other functions have",
            Run = function(Test: Test)
                local Flag: any = Test.Target

                if type(Flag) == "function" then
                    Flag = Test:Runs(`{Test.TargetName} with no argument`, Flag)
                end

                Test:Type(Flag, "boolean", "the answer")

                if not Flag then
                    Test:Note("Some executors hide the other functions of the library while it is off")
                    Test:Skip("the packet library is off. Turn it on in the executor and run the test again")
                end
            end,
        },
        {
            Name = "true means that the library exists",
            Level = "Core",
            Expect = "when the answer is true, there is a function that adds a send hook, or a signal for sent packets",
            Fix = "Read the same setting that decides if you register the library. A constant true tells a script to use functions that are not there",
            Run = function(Test: Test)
                RakNet.Require(Test)
                Test:Differs(PacketRecorder.FindSender(), nil, "raknet.add_send_hook or net.on_send")
            end,
        },
    }),
}

return Definition
