local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isparallel">

local Definition: Types.Definition = {
    Name = "isparallel",
    Category = "Actors",
    Tier = "Extended",
    Aliases = { "is_parallel", "checkparallel", "check_parallel" },
    Purpose = "Tells if the current code runs in a parallel phase",
    Signature = "isparallel(): boolean",
    Lane = "Actors",
    Timeout = 20,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "is false on the main state",
            Level = "Core",
            Expect = "exactly false outside an Actor",
            Fix = "Return a boolean with lua_pushboolean and return 1 value. The main state never runs in a parallel phase",
            Run = function(Test: Test)
                Test:False(Test.Target(), "the result on the main state")
            end,
        },
        {
            Name = "follows the phase",
            Level = "Core",
            Expect = "false in the serial phase, true after task.desynchronize, and false again after task.synchronize",
            Fix = "Read the execution phase of the DataModel, or the parallel flag that the scheduler sets while it runs the thread. The Actor pointer of the thread is not enough, because Actor code also runs in the serial phase",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "isparallel",
                    Body = [[local Before = Target()
    EnterParallel()
    local During = Target()
    task.synchronize()
    local After = Target()
    Report:SetAttribute("Before", Before)
    Report:SetAttribute("During", During)
    Report:SetAttribute("After", After)]],
                })

                Test:False(Report:GetAttribute("Before"), "the result in the serial phase")
                Test:True(Report:GetAttribute("During"), "the result after task.desynchronize")
                Test:False(Report:GetAttribute("After"), "the result after task.synchronize")
            end,
        },
        {
            Name = "is true in a ConnectParallel callback",
            Level = "Strict",
            Expect = "true in the callback, with no call to task.desynchronize",
            Fix = "Read the flag of the engine. A wrapper around task.desynchronize and task.synchronize does not see a callback that the engine starts in the parallel phase",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "isparallel",
                    Body = [[local Ran, Result = false, nil
    local Signal = game:GetService("RunService").Heartbeat
    local Connected, Connection = pcall(function()
        return Signal:ConnectParallel(function()
            if not Ran then
                Ran = true
                Result = Target()
            end
        end)
    end)
    local Start = os.clock()
    repeat
        task.wait()
    until not Connected or Ran or os.clock() - Start > 3
    if Connected then
        Connection:Disconnect()
    end
    Report:SetAttribute("Ran", Ran)
    Report:SetAttribute("Result", Result)]],
                })

                if not Report:GetAttribute("Ran") then
                    Test:Skip("ConnectParallel did not run a callback for this thread")
                end

                Test:True(Report:GetAttribute("Result"), "the result in the callback")
            end,
        },
        {
            Name = "is true in a coroutine of parallel code",
            Level = "Strict",
            Expect = "true in a new coroutine that parallel code resumes",
            Fix = "Do not store the flag for each coroutine. A coroutine runs in the phase of the code that resumes it, so read the phase of the DataModel",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "isparallel",
                    Body = [[EnterParallel()
    local Result = coroutine.wrap(function()
        return Target()
    end)()
    task.synchronize()
    Report:SetAttribute("Result", Result)]],
                })

                Test:True(Report:GetAttribute("Result"), "the result in the coroutine")
            end,
        },
    }),
}

return Definition
