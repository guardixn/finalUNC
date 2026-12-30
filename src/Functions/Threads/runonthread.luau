local Actors = require("@finalUNC/Support/Actors/Actors")
local Env = require("@finalUNC/Shared/Env")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"runonthread">

local ReportArguments: string = [[
    local Name, Number, Missing, Last = ...

    Folder:SetAttribute("Name", Name)
    Folder:SetAttribute("Number", Number)
    Folder:SetAttribute("Missing", Missing == nil)
    Folder:SetAttribute("Last", Last)
    Folder:SetAttribute("Count", select("#", ...))
]]

local ReportSecret: string = [[
    pcall(task.synchronize)

    if shared.TestbedSecret then
        Folder:SetAttribute("Secret", shared.TestbedSecret)
    end
]]

local function ActorHandles(Test: Test): { unknown }
    local Handles: { unknown } = {}

    for _, Name: string in { "getactorthreads", "getactorstates" } do
        local Success: boolean, List: any = pcall((Env.Find(Name)))

        for _, v: unknown in Success and type(List) == "table" and List or {} do
            table.insert(Handles, v)
        end
    end

    if #Handles == 0 then
        Test:Skip("this check also needs getactorthreads or getactorstates for a thread of an Actor")
    end

    return Handles
end

local Definition: Types.Definition = {
    Name = "runonthread",
    Category = "Threads",
    Tier = "Optional",
    Aliases = { "run_on_thread", "actor.runonthread" },
    Purpose = "Compiles source text and runs it in the Lua state and the context of a given thread",
    Signature = "runonthread(Thread: thread | LuaStateProxy | userdata, Source: string, ...: any): ()",
    Timeout = 15,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "runs the source",
            Level = "Core",
            Expect = "the source runs and sets an attribute on a Folder in less than 2 seconds",
            Fix = "Compile the source, load it into a new thread of the given state, copy the context of the given thread, and start it",
            Run = function(Test: Test)
                Test:Type(Threads.RunHandle(Test), "table", "the kind of the first argument that works")
            end,
        },
        {
            Name = "reaches the Luau state of an Actor",
            Level = "Core",
            Expect = "with the thread of an Actor, the source can enter a parallel phase. In the finalUNC lobby it also reads the value that the script of the Actor put into shared, and the server knows this value",
            Fix = "Load the bytecode into a new thread of the given state with luau_load. A loadstring in the state of the caller sees another shared table",
            Run = function(Test: Test)
                if not Lobby.Exists() then
                    Actors.Hold(Test)
                    Actors.CheckHandles(Test, ActorHandles(Test))
                    return
                end

                local Folder, Source: string = Threads.Mailbox(Test)

                for _, v: unknown in ActorHandles(Test) do
                    pcall(Test.Target, v, `{Source} {ReportSecret}`)
                end

                Test:Until(function(): unknown
                    return Folder:GetAttribute("Secret")
                end)
                Test:Type(Folder:GetAttribute("Secret"), "string", "the value that the source read from shared")
                Judge.CheckAnswer(Test, "Actor", Folder:GetAttribute("Secret"), "the value from shared")
            end,
        },
        {
            Name = "gives the extra arguments to the source",
            Level = "Strict",
            Expect = "the values after the source arrive in ... with their types, and nil keeps its place",
            Fix = "Push every value after the source on the new thread before you resume it. Use lua_gettop to count, because nil is a valid value",
            Run = function(Test: Test)
                local Handle = Threads.RunHandle(Test)
                local Folder, Source: string = Threads.Mailbox(Test)

                Test:Runs(
                    Test.TargetName,
                    Test.Target,
                    Handle.Value,
                    `{Source} {ReportArguments}`,
                    "Text",
                    7,
                    nil,
                    true
                )
                Test:Until(function()
                    return Folder:GetAttribute("Count") ~= nil
                end)
                Test:Same(Folder:GetAttributes(), {
                    Name = "Text",
                    Number = 7,
                    Missing = true,
                    Last = true,
                    Count = 4,
                }, "the arguments that the source got")
            end,
        },
        {
            Name = "runs the source once",
            Level = "Strict",
            Expect = "one call runs the source exactly once",
            Fix = "Resume the new thread directly or give it to the scheduler, but not both",
            Run = function(Test: Test)
                local Handle = Threads.RunHandle(Test)
                local Folder, Source: string = Threads.Mailbox(Test)

                Test:Runs(
                    Test.TargetName,
                    Test.Target,
                    Handle.Value,
                    `{Source} Folder:SetAttribute("Runs", (Folder:GetAttribute("Runs") or 0) + 1)`
                )
                Test:Until(function()
                    return Folder:GetAttribute("Runs") ~= nil
                end)

                for _ = 1, 5 do
                    task.wait()
                end

                Test:Equal(Folder:GetAttribute("Runs"), 1, "the number of runs")
            end,
        },
        {
            Name = "leaves the given thread alone",
            Level = "Strict",
            Expect = "a coroutine that waits in coroutine.yield is still suspended and continues with its own values",
            Fix = "Do not resume the given thread and do not push values on its stack. Make a new thread from its state and copy the context",
            Run = function(Test: Test)
                local Handle = Threads.RunHandle(Test)

                if not Handle.IsOwn then
                    Test:Skip("this executor does not take a thread of the script here")
                end

                local Folder, Source: string = Threads.Mailbox(Test)
                local Thread: thread = Threads.NewThread(Test)

                Test:Runs(Test.TargetName, Test.Target, Thread, `{Source} Folder:SetAttribute("Ran", true)`)
                Test:True(
                    Test:Until(function()
                        return Folder:GetAttribute("Ran")
                    end),
                    "the source runs"
                )
                Test:Equal(coroutine.status(Thread), "suspended", "the status of the given thread")
                Test:Same(
                    table.pack(coroutine.resume(Thread, "Go")),
                    table.pack(true, "Go"),
                    "the results of the given thread"
                )
            end,
        },
        {
            Name = "refuses wrong types",
            Level = "Strict",
            Expect = "a number as the thread and a table as the source each raise an error",
            Fix = "Check both arguments before you compile. A silent return hides the mistake from the user",
            Run = function(Test: Test)
                local Handle = Threads.RunHandle(Test)

                Test:Rejects("a number as the thread", Test.Target, 1, "return")
                Test:Rejects("a table as the source", Test.Target, Handle.Value, {})
            end,
        },
    }),
}

return Definition
