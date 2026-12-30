local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getluastate">

local function CheckActorThread(Test: Test, State: thread, Actor: Actor): ()
    local GetActor = Test:Find("getactorfromthread")

    Test:Differs(State, coroutine.running(), "the thread of the Actor, compared with the current thread")

    if GetActor then
        Test:Equal(GetActor(State), Actor, "the Actor of the thread")
    end
end

local function ScriptOutsideActors(): LocalScript?
    local Folder: PlayerScripts? = GameModules.PlayerScripts()

    for _, v: Instance in Folder and Folder:GetDescendants() or {} do
        if v:IsA("LocalScript") and v.Enabled and not v:GetActor() then
            return v
        end
    end

    return nil
end

local function IdOfScript(Test: Test, Script: LuaSourceContainer): number
    local State = Test.Target(Script)

    if State == nil and not Lobby.Exists() then
        Test:Unproven("getluastate gives nil for the script, and only the finalUNC lobby has a script that surely runs")
    end

    return ActorStates.IdOf(Test, State, `the state of the script {Script.Name}`)
end

local Definition: Types.Definition = {
    Name = "getluastate",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "get_lua_state", "get_lua_State" },
    Purpose = "Returns the state object of an Actor, of a script, or of the current code",
    Signature = "getluastate(Target: (Actor | LuaSourceContainer)?): LuaStateProxy?",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives the main state with no argument",
            Level = "Core",
            Expect = "an object with a number in Id, and with IsActorState exactly false. Lynx documents the current thread, which passes too",
            Fix = "Make a LuaStateProxy for the global_State of the calling thread. Put a stable number in Id and a boolean in IsActorState",
            Run = function(Test: Test)
                local State: unknown = Test.Target()

                ActorStates.CheckMainState(Test, State)

                if type(State) == "thread" then
                    Test:Equal(State, coroutine.running(), "the thread that getluastate gives")
                end
            end,
        },
        {
            Name = "gives the state of an Actor",
            Level = "Core",
            Expect = "for an Actor that runs code, IsActorState is true and the Id is not the Id of the main state",
            Fix = "When argument 1 is an Actor, get its state from ScriptContext. Do not ignore the argument and return the current state",
            Run = function(Test: Test)
                local Actor = Actors.Hold(Test).Actor
                local State: any = Test.Target(Actor)

                if type(State) == "thread" then
                    CheckActorThread(Test, State, Actor)
                    return
                end

                local Id: number = ActorStates.IdOf(Test, State, "the state of the Actor")
                local MainId: number = ActorStates.IdOf(Test, Test.Target(), "the main state")

                Test:True(State.IsActorState, "IsActorState of the state of the Actor")
                Test:Differs(Id, MainId, "the Id of the Actor state, not the one of the main state")
            end,
        },
        {
            Name = "gives the main state for a script outside an Actor",
            Level = "Strict",
            Expect = "a LocalScript that runs outside an Actor has the same Id as the main state",
            Fix = "When argument 1 is a script, ask the engine for the state of that script. Do not refuse a script and do not look only through the Actor states",
            Run = function(Test: Test)
                local Script: LocalScript = Lobby.Find("Scripts", "Waiting")
                    or ScriptOutsideActors()
                    or Test:Skip("this game has no LocalScript in PlayerScripts")
                local MainId: number = ActorStates.IdOf(Test, Test.Target(), "the main state")

                Test:Equal(IdOfScript(Test, Script), MainId, `the Id for the script {Script.Name}`)
            end,
        },
        {
            Name = "gives the Actor state for a script in an Actor",
            Level = "Strict",
            Expect = "a script in an Actor has the same Id as its Actor",
            Fix = "Look for an Actor above the script with Instance:GetActor, and return the state of that Actor",
            Run = function(Test: Test)
                local Actor = Actors.InLobby("Parallel") or Actors.HoldNew(Test).Actor
                local Script: LocalScript = Actor:FindFirstChildWhichIsA("LocalScript", true)
                    or Test:Skip("the active Actor has no LocalScript in it")
                local Id: number = IdOfScript(Test, Script)
                local ActorId: number = ActorStates.IdOf(Test, Test.Target(Actor), "the state of the Actor")

                Test:Equal(Id, ActorId, "the Id for the script, compared with the Id for its Actor")
            end,
        },
        {
            Name = "the Id does not change",
            Level = "Strict",
            Expect = "two calls give the same Id for the same state",
            Fix = "Make the Id once for each global_State and store it. The address or a counter of the proxy object gives a new Id for each call",
            Run = function(Test: Test)
                local First: number = ActorStates.IdOf(Test, Test.Target(), "the main state")
                local Second: number = ActorStates.IdOf(Test, Test.Target(), "the main state")

                Test:Equal(Second, First, "the Id of the main state in two calls")
            end,
        },
        {
            Name = "the Id is the same in every state",
            Level = "Strict",
            Expect = "the Id that the Actor reads for itself is the Id that the main state reads for the Actor",
            Fix = "Keep the list of Ids in C++ and share it between all states. A list for each VM starts again at 1 and gives two states the same Id",
            Run = function(Test: Test)
                ActorStates.StateObject(Test, Test.Target())

                local Session = Actors.Launch(Test, {
                    Uses = "getluastate",
                    Hold = true,
                    Body = [[Report:SetAttribute("Id", Target().Id)]],
                })
                local Report = Actors.Finish(Test, Session.Report)
                local Id: number = ActorStates.IdOf(Test, Test.Target(Session.Actor), "the state of the Actor")

                Test:Equal(Report:GetAttribute("Id"), Id, "the Id that the Actor reads for its own state")
            end,
        },
        {
            Name = "GetActors contains the Actor",
            Level = "Strict",
            Expect = "the list of the state has the Actor that you asked for",
            Fix = "Collect all Actors whose thread belongs to this global_State. One state can serve more than one Actor, so a single stored Actor is not enough",
            Run = function(Test: Test)
                local Actor = Actors.Hold(Test).Actor
                local State = ActorStates.StateObject(Test, Test.Target(Actor))

                Test:Contains(State:GetActors(), Actor, "the result of GetActors")
            end,
        },
        {
            Name = "Execute runs source with arguments",
            Level = "Strict",
            Expect = "the source runs in the state of the Actor and gets the string and the table",
            Fix = "Use the same code as runonactor: load the source on the target state and push each argument again there. A copied pointer prints correctly but is not equal to a literal in the Actor",
            Run = function(Test: Test)
                local State = ActorStates.StateObject(Test, Test.Target(Actors.Hold(Test).Actor))
                local Report, Source: string = Actors.Prepare(Test, {
                    Body = [[local A, B = ...
    Report:SetAttribute("Text", A == "x")
    Report:SetAttribute("Table", type(B) == "table" and B.Value == 5)
    Report:SetAttribute("InMain", shared[Report:GetAttribute("Key")] ~= nil)]],
                    Values = {
                        Key = Actors.MarkShared(Test),
                    },
                })

                Test:Runs("Execute on the state of the Actor", function()
                    State:Execute(Source, "x", {
                        Value = 5,
                    })
                end)
                Actors.Finish(Test, Report)
                Test:False(Report:GetAttribute("InMain"), "the source sees the shared table of the main state")
                Test:True(Report:GetAttribute("Text"), 'argument 1 is equal to the literal "x" in the Actor')
                Test:True(Report:GetAttribute("Table"), "argument 2 is a table with the correct field")
            end,
        },
    }),
}

return Definition
