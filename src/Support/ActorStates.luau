local Actors = require("@finalUNC/Support/Actors")
local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")

local ActorStates = {}

local function Handles(Test: Types.Test): { any }
    local List: any = nil

    Test:Until(function()
        List = Test:Type(Test.Target(), "table", "the return value")

        return #List > 0
    end, 2)

    if #List == 0 then
        Test:Fail("the list while an Actor runs code", "at least one entry", "an empty table")
    end

    for Position: number, v: any in List do
        if type(v) ~= "thread" and type(v) ~= "userdata" or typeof(v) == "Instance" then
            Test:Fail(`entry {Position} of the list`, "a thread or a state object", `a value of type {typeof(v)}`)
        end
    end

    return List
end

function ActorStates.Threads(Test: Types.Test): { any }
    local List: { any } = Handles(Test)

    if typeof(List[1]) == "LuaStateProxy" and Env.Find("getactorstates") then
        Test:Skip("this is another name for getactorstates here, so it counts one time, under getactorstates")
    end

    return List
end

function ActorStates.States(Test: Types.Test): { any }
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

function ActorStates.StateObject(Test: Types.Test, State: any): any
    Test:Differs(State, nil, "the state")

    if type(State) == "thread" then
        Test:Skip("this executor gives a thread and not a LuaStateProxy, so there is no member to check")
    end

    return State
end

function ActorStates.HasActor(States: { any }, Actor: any): boolean
    for _, v: any in States do
        if table.find(v:GetActors(), Actor) then
            return true
        end
    end

    return false
end

local function StateIds(): { [any]: boolean }
    local Success: boolean, List: any = pcall((Env.Find("getactorstates")))
    local Ids: { [any]: boolean } = {}

    for _, v: any in (Success and type(List) == "table" and List or {}) do
        local Readable: boolean, Id: any = pcall(Env.Index, v, "Id")

        if Readable and Id ~= nil then
            Ids[Id] = true
        end
    end

    return Ids
end

local function HasNewState(Actor: any, Before: { [any]: boolean }): boolean
    local Success: boolean, Id: any = pcall(function(): any
        return (Env.Find("getluastate"))(Actor).Id
    end)

    return Success and Id ~= nil and StateIds()[Id] == true and not Before[Id]
end

function ActorStates.CheckActorEvent(Test: Types.Test, Listen: ((...any) -> ()) -> any): ()
    local Received: { any }, Before: { [any]: boolean } = {}, StateIds()

    local Connection = Listen(function(Value: any)
        table.insert(Received, table.pack(Value))
    end)

    Test:Defer(function(): ()
        pcall(function(): ()
            Connection:Disconnect()
        end)
    end)

    local Actor = Actors.HoldNew(Test).Actor
    local HasFired: boolean = Test:Until(function()
        return #Received > 0
    end, 1)

    if not HasFired and HasNewState(Actor, Before) then
        Test:Fail("the event for an Actor that got a new Luau state", "one call of the listener", "no call in 1 second")
    end

    if not HasFired then
        Test:Skip(
            "the event was silent, which is correct if the Actor got a Luau state that already existed. getactorstates and getluastate do not show a new state"
        )
    end

    for _, v: any in Received do
        Test:Type(v[1], "Instance", "the first value of the event")
        Test:Equal(v[1].ClassName, "Actor", "the ClassName of the first value")
    end
end

return ActorStates
