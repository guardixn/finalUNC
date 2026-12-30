local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getactorthreads">

local Definition: Types.Definition = {
    Name = "getactorthreads",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "get_actor_threads", "actor.getactorthreads" },
    Purpose = "Returns one handle for each Actor state, for use with runonthread",
    Signature = "getactorthreads(): {thread}",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "lists the states of running Actors",
            Level = "Core",
            Expect = "at least one entry while an Actor runs code, and each entry is a thread or a state object",
            Fix = "Walk the Actor state list of ScriptContext on each call and push the main thread of each state. An Instance belongs in getactors, not here",
            Run = function(Test: Test)
                Actors.HoldNew(Test)
                ActorStates.Threads(Test)
            end,
        },
        {
            Name = "does not list threads of the main state",
            Level = "Strict",
            Expect = "the current thread and a new coroutine are not in the list",
            Fix = "Read only the Actor states of ScriptContext. Do not reuse the list of getallthreads, because it also has the coroutines of the main VM",
            Run = function(Test: Test)
                local Other: thread = coroutine.create(function() end)

                Actors.HoldNew(Test)

                local List: { any } = ActorStates.Threads(Test)

                Test:Lacks(List, coroutine.running(), "the list, compared with the current thread")
                Test:Lacks(List, Other, "the list, compared with a new coroutine of the main state")
            end,
        },
        {
            Name = "a handle works with runonthread",
            Level = "Strict",
            Expect = "runonthread can start code with a handle, and that code runs in another state than the main state",
            Fix = "Let runonthread accept a thread of another global_State. Make the new thread from the given handle with lua_newthread, so it gets the Actor of the handle, and do not compare the handle with the current VM",
            Run = function(Test: Test)
                local RunOnThread = Test:Need("runonthread")

                Actors.HoldNew(Test)

                local Key: string = Actors.MarkShared(Test)
                local Problem: string = "the source never started"

                for Position: number, v: any in ActorStates.Threads(Test) do
                    if Position > 5 then
                        break
                    end

                    local Report, Source: string = Actors.Prepare(Test, {
                        Body = [[Report:SetAttribute("InMain", shared[Report:GetAttribute("Key")] ~= nil)]],
                        Values = {
                            Key = Key,
                        },
                    })

                    local Success: boolean, Result: any = pcall(RunOnThread, v, Source)

                    if not Success then
                        Problem = `the error "{tostring(Result)}"`
                    end

                    if
                        Success
                        and Test:Until(function()
                            return Report:GetAttribute("Started")
                        end, 2)
                    then
                        Actors.Finish(Test, Report)
                        Test:False(Report:GetAttribute("InMain"), "the source sees the shared table of the main state")
                        return
                    end
                end

                Test:Fail("runonthread with the handles of the list", "at least one handle starts the source", Problem)
            end,
        },
    }),
}

return Definition
