local Teleport = require("@finalUNC/Support/Client/Teleport")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getteleportqueue">

local Definition: Types.Definition = {
    Name = "getteleportqueue",
    Category = "Miscellaneous",
    Tier = "Optional",
    Lane = "Teleport",
    Purpose = "Returns a list of the code that waits for the next teleport",
    Signature = "getteleportqueue(): {string}",
    Blind = "Without the Teleport setting, the checks cannot prove that the code in this list runs after a teleport",
    Cases = {
        {
            Name = "shows new code",
            Level = "Core",
            Expect = "a table that has only strings, and the code after queueonteleport is one of them. With Teleport = true, this code also runs after a teleport",
            Fix = "At each call, make a new table and push each code of the list that queueonteleport fills with lua_pushlstring. Return an empty table when nothing waits, not nil",
            Run = function(Test: Test)
                local Before, Code: string = Test:Runs("the call", Test.Target), Teleport.NewCode()
                local Queue = Test:Need("queueonteleport")

                Test:Type(Before, "table", "the result")

                for Key: unknown, Value: unknown in next, Before do
                    Test:True(
                        type(Key) == "number" and type(Value) == "string",
                        "each entry is a string with a number as its key"
                    )
                end

                Teleport.Keep(Test)
                Queue(Code)
                Test:True(
                    table.find(Test:Type(Test.Target(), "table", "the result"), Code) ~= nil,
                    "the list has the same text that was queued"
                )
                Teleport.NeedProof(Test)
            end,
        },
        {
            Name = "is empty after the queue was cleared",
            Level = "Strict",
            Expect = "a list with 0 entries after clearqueueonteleport",
            Fix = "Read the same native list that clearqueueonteleport empties",
            Run = function(Test: Test)
                Teleport.Protect(Test)

                local Queue, Clear = Test:Need("queueonteleport"), Test:Need("clearqueueonteleport")

                Queue(Teleport.NewCode())
                Clear()

                local List = Test.Target()

                Test:Type(List, "table", "the result")
                Test:Equal(#List, 0, "the number of entries")
            end,
        },
    },
}

return Definition
