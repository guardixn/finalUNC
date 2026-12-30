local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getactorstates">

local Definition: Types.Definition = {
    Name = "getactorstates",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "get_actor_states" },
    Purpose = "Returns one state object for each active Actor state",
    Signature = "getactorstates(): {LuaStateProxy}",
    Lane = "Actors",
    Timeout = 20,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "lists the states of running Actors",
            Level = "Core",
            Expect = "at least one entry while an Actor runs code, and each entry is a state object",
            Fix = "Walk the Actor state list of ScriptContext on each call and make one LuaStateProxy for each global_State. Do not return the Actor Instances",
            Run = function(Test: Test)
                Actors.HoldNew(Test)
                ActorStates.States(Test)
            end,
        },
        {
            Name = "each state is an Actor state",
            Level = "Strict",
            Expect = "Id is a number and IsActorState is exactly true for each entry. Madium adds the main state one time, which passes too",
            Fix = "Set IsActorState when you make the proxy, from the list that you found the state in",
            Run = function(Test: Test)
                Actors.HoldNew(Test)

                local HasMain: boolean = false

                for Position: number, v: ExecutorTypes.LuaStateProxy in ActorStates.States(Test) do
                    Test:Type(v.Id, "number", `the Id of entry {Position}`)

                    if v.IsActorState == false and not HasMain then
                        HasMain = true
                        continue
                    end

                    Test:True(v.IsActorState, `IsActorState of entry {Position}`)
                end

                if HasMain then
                    Test:Note(
                        "The list also has the main state. Most executors leave it out, so skip it in your own scripts"
                    )
                end
            end,
        },
        {
            Name = "each state has its own Id",
            Level = "Strict",
            Expect = "no two entries have the same Id, and no Actor state has the Id of getgamestate()",
            Fix = "Give each global_State one number when you see it first. A constant, or a counter for each VM, gives two states the same Id",
            Run = function(Test: Test)
                local MainId: number = ActorStates.IdOf(Test, Test:Need("getgamestate")(), "the main state")
                local Seen: { [number]: boolean } = {}

                Actors.HoldNew(Test)

                for Position: number, v: ExecutorTypes.LuaStateProxy in ActorStates.States(Test) do
                    Test:Equal(Seen[v.Id], nil, `an earlier entry with the Id of entry {Position}`)
                    Seen[v.Id] = true

                    if v.IsActorState then
                        Test:Differs(v.Id, MainId, `the Id of entry {Position}`)
                    end
                end
            end,
        },
        {
            Name = "one state has the test Actor",
            Level = "Strict",
            Expect = "GetActors of one entry contains the Actor that runs code now",
            Fix = "Read the list again on each call. A list from the start of the executor does not have the state of an Actor that started later",
            Run = function(Test: Test)
                local Actor = Actors.HoldNew(Test).Actor

                ActorStates.States(Test)

                local Found: boolean = Test:Until(function()
                    return ActorStates.HasActor(Test.Target(), Actor)
                end, 2)

                Test:True(Found, "GetActors of one of the states contains the test Actor")
            end,
        },
        {
            Name = "finds the states of the game",
            Level = "Strict",
            Expect = "in the finalUNC lobby, both Actors that run scripts of the game belong to a state in the list",
            Fix = "Read the states from ScriptContext. If you record a state only when your own runonactor uses it, the list has no state that the game made",
            Run = function(Test: Test)
                local First, Second = Actors.NeedInLobby(Test, "Parallel"), Actors.NeedInLobby(Test, "Messages")
                local States = ActorStates.States(Test)

                Test:True(ActorStates.HasActor(States, First), "one of the states has the Actor Parallel")
                Test:True(ActorStates.HasActor(States, Second), "one of the states has the Actor Messages")
            end,
        },
    }),
}

return Definition
