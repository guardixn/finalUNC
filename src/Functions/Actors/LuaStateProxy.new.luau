local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"LuaStateProxy.new">

local function Current(Test: Test): ExecutorTypes.LuaStateProxy
    return Test.Target() or Test:Fail("the state of the current code", "a state object", "nil")
end

local function Listen(Test: Test, State: ExecutorTypes.LuaStateProxy, Action: (Value: unknown) -> ()): ()
    local Connection = State.Event:Connect(Action)

    Test:Defer(function(): ()
        Connection:Disconnect()
    end)
end

local function NeedFire(Test: Test, State: ExecutorTypes.LuaStateProxy): ()
    if State.Event and Env.Read(State.Event, "Fire") == nil then
        Test:Skip("Event has no Fire here. Athena documents that only the executor fires it")
    end
end

local Definition: Types.Definition = {
    Name = "LuaStateProxy.new",
    Category = "Actors",
    Tier = "Optional",
    Purpose = "Returns a state object for the Luau state that runs the code",
    Signature = "LuaStateProxy.new(): LuaStateProxy?",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "gives the current state",
            Level = "Core",
            Expect = "outside an Actor, an object with a number in Id, and with IsActorState exactly false",
            Fix = "Make the proxy for the global_State of the calling thread. Put a stable number in Id and a boolean in IsActorState",
            Run = function(Test: Test)
                local State = Current(Test)

                Test:Type(State.Id, "number", "the Id of the main state")
                Test:False(State.IsActorState, "IsActorState of the main state")
            end,
        },
        {
            Name = "is the same state as getluastate",
            Level = "Strict",
            Expect = "the Id is equal to the Id of getluastate()",
            Fix = "Call the same C++ function from both. The word new makes a new object, not a new state and not a new Id",
            Run = function(Test: Test)
                local Id: number = ActorStates.IdOf(Test, Test:Need("getluastate")(), "the result of getluastate")

                Test:Equal(Current(Test).Id, Id, "the Id, compared with getluastate")
            end,
        },
        {
            Name = "Id is read-only",
            Level = "Strict",
            Expect = "after a script tries to write to Id, a new object still has the old number",
            Fix = "Answer Id from an __index function and give the metatable a __newindex that raises an error. A plain table lets one script change the Id for all others",
            Run = function(Test: Test)
                local State = Current(Test)
                local Before: number = Test:Type(State.Id, "number", "the Id of the main state")

                Test:Defer(function()
                    if State.Id ~= Before then
                        State.Id = Before
                    end
                end)
                pcall(function()
                    State.Id = Before + 1000
                end)
                Test:Equal(State.Id, Before, "the Id of the same object after the write")
                Test:Equal(Current(Test).Id, Before, "the Id of a new object after the write")
            end,
        },
        {
            Name = "gives the Actor state in an Actor",
            Level = "Strict",
            Expect = "in an Actor, IsActorState is true and the Id is not the Id of the main state",
            Fix = "Read the state from the lua_State that calls the function. Do not store the main state when you register the library",
            Run = function(Test: Test)
                local MainId: number = Current(Test).Id
                local Report = Actors.Run(Test, {
                    Uses = "LuaStateProxy.new",
                    Body = [[local State = Target()
    Report:SetAttribute("Id", State.Id)
    Report:SetAttribute("IsActorState", State.IsActorState)]],
                })

                Test:True(Report:GetAttribute("IsActorState"), "the IsActorState that the Actor reads")
                Test:Type(Report:GetAttribute("Id"), "number", "the Id that the Actor reads")
                Test:Differs(Report:GetAttribute("Id"), MainId, "the Id that the Actor reads")
            end,
        },
        {
            Name = "Event passes a value to a listener",
            Level = "Strict",
            Expect = "a function that is connected to Event gets the value that the same state fires",
            Fix = "Send the event to all listeners, also to the listeners in the state that fires. A forwarder that skips the source state loses them",
            Run = function(Test: Test)
                local State = Current(Test)
                local Token: string, HasArrived: boolean = Test:Random(), false

                NeedFire(Test, State)
                Listen(Test, State, function(Value: unknown): ()
                    HasArrived = HasArrived or Value == Token
                end)

                for _ = 1, 10 do
                    State.Event:Fire(Token)

                    if
                        Test:Until(function()
                            return HasArrived
                        end, 0.3)
                    then
                        break
                    end
                end

                Test:True(HasArrived, "the listener got the value")
            end,
        },
        {
            Name = "Event crosses from an Actor to the main state",
            Level = "Strict",
            Expect = "a listener on the main state gets a value that an Actor fires, on the Event of the Actor or of the main state",
            Fix = "Keep the listeners of each Id in one C++ list that all states share, and queue one call on the state of each listener. A list in the registry of one VM never reaches another VM",
            Run = function(Test: Test)
                local Main = Current(Test)
                local Actor = Actors.Hold(Test).Actor
                local State = ActorStates.StateObject(Test, Test:Need("getluastate")(Actor))
                local Token: string, HasHeard: boolean = Test:Random(), false

                local function Hear(Value: unknown): ()
                    HasHeard = HasHeard or Value == Token
                end

                Test:Need("getgamestate")
                NeedFire(Test, Main)
                Listen(Test, Main, Hear)
                Listen(Test, State, Hear)

                local Report = Actors.Again(Test, Actor, {
                    Uses = "getgamestate",
                    Body = [[local Token = Report:GetAttribute("Token")
    for _ = 1, 10 do
        LuaStateProxy.new().Event:Fire(Token)
        Target().Event:Fire(Token)
        task.wait(0.2)
        if Report:GetAttribute("Heard") then
            break
        end
    end]],
                    Values = {
                        Token = Token,
                    },
                })

                Test:Until(function(): boolean
                    return HasHeard
                end)
                Report:SetAttribute("Heard", HasHeard)
                Actors.Finish(Test, Report)
                Test:True(HasHeard, "the listener on the main state got the value")
            end,
        },
    }),
}

return Definition
