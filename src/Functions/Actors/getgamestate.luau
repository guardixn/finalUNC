local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getgamestate">

local Definition: Types.Definition = {
    Name = "getgamestate",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "get_game_state" },
    Purpose = "Returns the state object of the main Luau state, from any state",
    Signature = "getgamestate(): LuaStateProxy?",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives the main state",
            Level = "Core",
            Expect = "an object with a number in Id, and with IsActorState exactly false. Lynx documents a thread, which passes too",
            Fix = "Make a LuaStateProxy for the main game VM of ScriptContext, and set IsActorState to false",
            Run = function(Test: Test)
                ActorStates.CheckMainState(Test, Test.Target())
            end,
        },
        {
            Name = "is the state that the main code runs in",
            Level = "Core",
            Expect = "outside an Actor, the Id is equal to the Id of getluastate()",
            Fix = "Give both functions one table of states with one Id for each global_State. If the Ids differ, one function makes a new entry or reads another VM, such as the VM of the CoreScripts",
            Run = function(Test: Test)
                local Id: number = ActorStates.IdOf(Test, Test.Target(), "the result of getgamestate")
                local Current: number = ActorStates.IdOf(Test, Test:Need("getluastate")(), "the result of getluastate")

                Test:Equal(Id, Current, "the Id of getgamestate, compared with getluastate")
            end,
        },
        {
            Name = "gives the main state in an Actor",
            Level = "Strict",
            Expect = "in an Actor, the Id is still the Id of the main state",
            Fix = "Do not use the state that calls. Store the main global_State once, or get it from ScriptContext, and share the Ids between all states",
            Run = function(Test: Test)
                local Id: number = ActorStates.IdOf(Test, Test.Target(), "the main state")
                local Report = Actors.Run(Test, {
                    Uses = "getgamestate",
                    Body = [[local State = Target()
    Report:SetAttribute("Id", State.Id)
    Report:SetAttribute("IsActorState", State.IsActorState)]],
                })

                Test:Equal(Report:GetAttribute("Id"), Id, "the Id that the Actor reads")
                Test:False(Report:GetAttribute("IsActorState"), "the IsActorState that the Actor reads")
            end,
        },
        {
            Name = "GetActors gives a list",
            Level = "Strict",
            Expect = "a table with only Actors in it. On Volt it is always empty for the main state",
            Fix = "Return a new table on each call. A nil for a state without Actors stops each script that loops over the result",
            Run = function(Test: Test)
                local State = ActorStates.StateObject(Test, Test.Target())
                local List = Test:Runs("GetActors on the main state", function()
                    return State:GetActors()
                end)

                for Position: number, v: unknown in Test:Type(List, "table", "the result of GetActors") do
                    local Entry = Test:Type(v, "Instance", `entry {Position}`)

                    Test:Equal(Entry.ClassName, "Actor", `the ClassName of entry {Position}`)
                end
            end,
        },
        {
            Name = "Execute runs source on the main state",
            Level = "Strict",
            Expect = "the source runs outside an Actor and gets its argument",
            Fix = "On the current state, load the source and start it with the scheduler, as loadstring and task.spawn do. Do not send it to the first Actor",
            Run = function(Test: Test)
                local State = ActorStates.StateObject(Test, Test.Target())
                local Report, Source: string = Actors.Prepare(Test, {
                    Body = [[Report:SetAttribute("Text", (...) == "x")
    Report:SetAttribute("Moved", CanEnterParallel())]],
                })

                Test:Runs("Execute on the main state", function()
                    State:Execute(Source, "x")
                end)
                Actors.Finish(Test, Report)
                Test:True(Report:GetAttribute("Text"), 'the argument is equal to "x"')
                Test:False(Report:GetAttribute("Moved"), "task.desynchronize works in the source")
            end,
        },
    }),
}

return Definition
