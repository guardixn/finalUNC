local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getactorfromthread">

local Definition: Types.Definition = {
    Name = "getactorfromthread",
    Category = "Actors",
    Tier = "Optional",
    Aliases = {
        "get_actor_from_thread",
        "getthreadactor",
        "get_thread_actor",
        "getactorfromstate",
        "actor.getactorfromthread",
    },
    Purpose = "Returns the Actor that a thread runs in, or nil",
    Signature = "getactorfromthread(Target: thread): Actor?",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives the Actor of a thread in an Actor",
            Level = "Core",
            Expect = "in an Actor, the result for the current thread is that Actor",
            Fix = "Read the Actor reference in the extra space of the given thread, lock it, and push it with pushInstance. A new userdata for the same Actor is not equal to the Instance of the game",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "getactorfromthread",
                    NeedsActor = true,
                    Body = [[local Result = Target(coroutine.running())
    Report:SetAttribute("Type", typeof(Result))
    Report:SetAttribute("Same", Result == Report.Actor.Value)]],
                })

                Test:Equal(Report:GetAttribute("Type"), "Instance", "the type of the result in the Actor")
                Test:True(Report:GetAttribute("Same"), "the result is the Actor that runs the code")
            end,
        },
        {
            Name = "gives nil for a thread of the main state",
            Level = "Core",
            Expect = "nil for the current thread and for a new coroutine, also after an Actor ran code",
            Fix = "Return nil when the Actor reference of the thread is empty. Do not return the last Actor that you used",
            Run = function(Test: Test)
                Actors.WarmUp(Test)
                Test:Equal(Test.Target(coroutine.running()), nil, "the result for the current thread")
                Test:Equal(Test.Target(coroutine.create(function() end)), nil, "the result for a new coroutine")
            end,
        },
        {
            Name = "works for a coroutine in an Actor",
            Level = "Strict",
            Expect = "a new coroutine in the Actor gives the same Actor",
            Fix = "Read the extra space of the coroutine, which the userthread callback of the engine fills from its parent. Do not search a list that has only the threads that the executor made",
            Run = function(Test: Test)
                local Report = Actors.Run(Test, {
                    Uses = "getactorfromthread",
                    NeedsActor = true,
                    Body = [[local Result = coroutine.wrap(function()
        return Target(coroutine.running())
    end)()
    Report:SetAttribute("Same", Result == Report.Actor.Value)]],
                })

                Test:True(Report:GetAttribute("Same"), "the result in the coroutine is the Actor that runs the code")
            end,
        },
        {
            Name = "does not mix two Actors",
            Level = "Strict",
            Expect = "Actor A still gives A after code ran in Actor B",
            Fix = "Do not keep a map from global_State to one Actor. Roblox can put more than one Actor in the same VM, so only the reference in the thread itself is correct",
            Run = function(Test: Test)
                local First = Actors.Launch(Test, {
                    Script = true,
                    Uses = "getactorfromthread",
                    NeedsActor = true,
                    Body = [[repeat
        task.wait()
    until Report:GetAttribute("Go") or os.clock() - Begin > 15
    Report:SetAttribute("Same", Target(coroutine.running()) == Report.Actor.Value)]],
                })

                Actors.Run(Test, {
                    Uses = "getactorfromthread",
                    NeedsActor = true,
                    Body = [[Target(coroutine.running())]],
                })
                First.Report:SetAttribute("Go", true)
                Test:True(Actors.Finish(Test, First.Report):GetAttribute("Same"), "the result in Actor A is Actor A")
            end,
        },
        {
            Name = "uses its argument and not the current thread",
            Level = "Strict",
            Expect = "from the main state, the threads of getactorthreads give Actors",
            Fix = "Read the lua_State from argument 1 with lua_tothread. If you read the state that calls you, the result is always nil on the main state",
            Run = function(Test: Test)
                local GetThreads = Test:Need("getactorthreads")

                Actors.Hold(Test)

                local Success: boolean, List: any = pcall(GetThreads)

                if not Success or type(List) ~= "table" or type(List[1]) ~= "thread" then
                    Test:Skip("getactorthreads gives no threads here, so there is no other thread to ask for")
                end

                local Found: number = 0

                for _, v: any in List do
                    local Result = Test.Target(v)

                    if Result == nil then
                        continue
                    end

                    Test:Type(Result, "Instance", "the result for a thread of an Actor state")
                    Test:Equal(Result.ClassName, "Actor", "the ClassName of the result")
                    Found += 1
                end

                Test:Differs(Found, 0, "the number of threads that gave an Actor")
            end,
        },
        {
            Name = "refuses a value that is not a thread",
            Level = "Strict",
            Expect = "an error for a table and for an Instance. Nil is not tested, because on Lynx it means the current thread",
            Fix = "Check argument 1 with luaL_checktype(L, 1, LUA_TTHREAD). lua_tothread gives a null pointer for other types, and reading its extra space crashes the client",
            Run = function(Test: Test)
                Test:Rejects("a table as the thread", Test.Target, {})
                Test:Rejects("an Instance as the thread", Test.Target, workspace)
            end,
        },
    }),
}

return Definition
