local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getcurrentactor">

local Definition: Types.Definition = {
    Name = "getcurrentactor",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "get_current_actor", "actor.getcurrentactor" },
    Purpose = "Returns the Actor that the current code runs in, or nil on the main state",
    Signature = "getcurrentactor(): Actor?",
    Lane = "Actors",
    Timeout = 20,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives the Actor that runs the code",
            Level = "Core",
            Expect = "in an Actor, the result is that Actor",
            Fix = "Read the Actor reference in the extra space of the calling thread, lock it, and push it with pushInstance. A new userdata for the same Actor is not equal to the Instance of the game",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "getcurrentactor",
                    NeedsActor = true,
                    Body = [[local Result = Target()
    Report:SetAttribute("Type", typeof(Result))
    Report:SetAttribute("Same", Result == Report.Actor.Value)]],
                })

                Test:Equal(Report:GetAttribute("Type"), "Instance", "the type of the result in the Actor")
                Test:True(Report:GetAttribute("Same"), "the result is the Actor that runs the code")
            end,
        },
        {
            Name = "gives nil on the main state",
            Level = "Core",
            Expect = "nil outside an Actor, also after an Actor ran code",
            Fix = "Return nil when the calling thread has no Actor reference. Do not return the last Actor that you used",
            Run = function(Test: Test)
                Actors.WarmUp(Test)
                Test:Equal(Test.Target(), nil, "the result on the main state")
            end,
        },
        {
            Name = "works in a coroutine in an Actor",
            Level = "Strict",
            Expect = "a new coroutine in the Actor gives the same Actor",
            Fix = "Read the extra space of the thread that calls, which the userthread callback of the engine fills from its parent. Do not search a list that has only the threads that the executor made",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "getcurrentactor",
                    NeedsActor = true,
                    Body = [[local Result = coroutine.wrap(function()
        return Target()
    end)()
    Report:SetAttribute("Same", Result == Report.Actor.Value)]],
                })

                Test:True(Report:GetAttribute("Same"), "the result in the coroutine is the Actor that runs the code")
            end,
        },
    }),
}

return Definition
