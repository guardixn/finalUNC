local Actors = require("@finalUNC/Support/Actors/Actors")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Listener = (...any) -> ()

local ActorStates = {}

local function Handles(Test: Types.Test): { any }
    local List: { any } = {}

    Test:Until(function(): boolean
        List = Test:Type(Test.Target(), "table", "the return value")

        return #List > 0
    end, 2)

    if #List == 0 then
        Test:Fail("the list while an Actor runs code", "at least one entry", "an empty table")
    end

    for Position: number, v: unknown in List do
        if type(v) ~= "thread" and type(v) ~= "userdata" or typeof(v) == "Instance" then
            Test:Fail(`entry {Position} of the list`, "a thread or a state object", `a value of type {typeof(v)}`)
        end
    end

    return List
end

function ActorStates.Threads(Test: Types.Test): { any }
    local List: { any } = Handles(Test)
    local Kind: string = typeof(List[1])

    if Kind == "LuaStateProxy" and Env.Find("getactorstates") then
        Test:Skip("this is another name for getactorstates here, so it counts one time, under getactorstates")
    end

    return List
end

function ActorStates.States(Test: Types.Test): { ExecutorTypes.LuaStateProxy }
    local List: { any } = Handles(Test)

    if type(List[1]) == "thread" and Env.Find("getactorthreads") then
        Test:Skip("this is another name for getactorthreads here, so it counts one time, under getactorthreads")
    end

    return List
end

function ActorStates.CheckMainState(Test: Types.Test, State: any): ()
    Test:Differs(State, nil, "the main state")

    if type(State) == "thread" then
        Test:Note("This executor gives a thread and not a LuaStateProxy. Its docs say so, so this is not a failure")
        return
    end

    Test:Type(State.Id, "number", "the Id of the main state")
    Test:False(State.IsActorState, "IsActorState of the main state")
end

function ActorStates.StateObject(Test: Types.Test, State: any): ExecutorTypes.LuaStateProxy
    Test:Differs(State, nil, "the state")

    if type(State) == "thread" then
        Test:Skip("this executor gives a thread and not a LuaStateProxy, so there is no member to check")
    end

    return State
end

function ActorStates.IdOf(Test: Types.Test, State: any, What: string): number
    return Test:Type(ActorStates.StateObject(Test, State).Id, "number", `the Id of {What}`)
end

function ActorStates.HasActor(States: { ExecutorTypes.LuaStateProxy }, Actor: Actor): boolean
    for _, v: ExecutorTypes.LuaStateProxy in States do
        if table.find(v:GetActors(), Actor) then
            return true
        end
    end

    return false
end

local function StateIds(): { [unknown]: boolean }
    local Success: boolean, List: any = pcall((Env.Find("getactorstates")))
    local Ids: { [unknown]: boolean } = {}

    for _, v: ExecutorTypes.LuaStateProxy in Success and type(List) == "table" and List or {} do
        local Id: unknown = Env.Read(v, "Id")

        if Id ~= nil then
            Ids[Id] = true
        end
    end

    return Ids
end

local function HasNewState(Actor: Actor, Before: { [unknown]: boolean }): boolean
    local Success: boolean, State: any = pcall((Env.Find("getluastate")), Actor)
    local Id: unknown = Success and Env.Read(State, "Id") or nil

    return Id ~= nil and StateIds()[Id] == true and not Before[Id]
end

function ActorStates.CheckActorEvent(Test: Types.Test, Listen: (Listener: Listener) -> any): ()
    local Received: { any }, Before: { [unknown]: boolean } = {}, StateIds()
    local Connection = Listen(function(Value: any): ()
        table.insert(Received, Value or false)
    end)

    Test:Defer(function(): ()
        pcall(function(): ()
            Connection:Disconnect()
        end)
    end)

    local Actor: Actor = Actors.HoldNew(Test).Actor
    local HasFired: boolean = Test:Until(function(): boolean
        return #Received > 0
    end, 1)

    if not HasFired and HasNewState(Actor, Before) then
        Test:Fail("the event for an Actor that got a new Luau state", "one call of the listener", "no call in 1 second")
    elseif not HasFired then
        Test:Skip(
            "the event was silent, which is correct if the Actor got a Luau state that already existed. getactorstates and getluastate do not show a new state"
        )
    end

    for _, v: any in Received do
        Test:Equal(
            Test:Type(v, "Instance", "the first value of the event").ClassName,
            "Actor",
            "the ClassName of the first value"
        )
    end
end

return ActorStates
