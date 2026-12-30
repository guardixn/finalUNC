local Actors = require("@finalUNC/Support/Actors/Actors")
local Env = require("@finalUNC/Shared/Env")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getdeletedactors">

local Definition: Types.Definition = {
    Name = "getdeletedactors",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "get_deleted_actors" },
    Purpose = "Returns the Actors that are gone from the game but still have a Luau state",
    Signature = "getdeletedactors(): {Actor | thread}",
    Blind = "A script cannot know when Roblox frees a deleted Actor, so an empty list is not a proof of a fault",
    Lane = "Actors",
    Timeout = 20,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives a list of Actors or threads",
            Level = "Core",
            Expect = "a table. Each entry is an Actor, a thread or a userdata, because executors differ",
            Fix = "Return a new table on each call, also when nothing is deleted. A nil in place of an empty table stops each script that loops over the result",
            Run = function(Test: Test)
                for _, v: unknown in Test:Type(Test.Target(), "table", "the return value") do
                    Test:OneOf(type(v), { "thread", "userdata" }, "the type of an entry")

                    if typeof(v) == "Instance" then
                        Test:Equal(Env.Read(v, "ClassName"), "Actor", "the ClassName of an entry")
                    end
                end
            end,
        },
        {
            Name = "does not list an Actor that is in the game",
            Level = "Strict",
            Expect = "the test Actor is not in the list while it is in the game and runs code",
            Fix = "Before you add an Actor, check that its weak pointer is expired or that it is no longer a descendant of the DataModel. The full state list belongs in getactors",
            Run = function(Test: Test)
                local Actor = Actors.Hold(Test).Actor

                Test:Lacks(Test.Target(), Actor, "the list while the Actor is in the game")
            end,
        },
    }),
}

return Definition
