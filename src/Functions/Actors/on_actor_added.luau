local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"on_actor_added">

local function ListenTo(Target: any): (Listener: ExecutorTypes.Function) -> any
    local Take: ExecutorTypes.Function? = type(Target) == "function" and Target or nil

    return function(Listener: ExecutorTypes.Function): any
        if Take then
            return Take(Listener)
        end

        return Target.Event:Connect(Listener)
    end
end

local Definition: Types.Definition = {
    Name = "on_actor_added",
    Category = "Actors",
    Tier = "Optional",
    IsValue = true,
    Purpose = "An event that passes each new Actor when its Luau state is ready",
    Signature = "on_actor_added: BindableEvent",
    Blind = "Without getactorstates and getluastate, nothing shows if a new Actor got a new Luau state, so a silent event is then not a proof of a fault",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "accepts a listener",
            Level = "Core",
            Expect = "on_actor_added.Event:Connect accepts a function. A function that takes the listener passes too, as Volcano documents it",
            Fix = "Make one BindableEvent when the executor starts, keep a reference to it, and put the BindableEvent itself in the global, not its Event",
            Run = function(Test: Test)
                local Connection = Test:Runs("a new listener", ListenTo(Test.Target), function() end)

                if type(Test.Target) ~= "function" then
                    Test:Differs(Connection, nil, "the result of Connect")
                    Test:Runs("Disconnect on the connection", function(): ()
                        Connection:Disconnect()
                    end)
                end
            end,
        },
        {
            Name = "passes the Actor",
            Level = "Core",
            Expect = "the event fires for an Actor that gets a new Luau state, and the first value is an Instance of the class Actor",
            Fix = "Fire the event for each new state, after your functions are in it. Push the Actor with pushInstance in the state of the listener. Do not pass the thread, the name or a raw pointer",
            Run = function(Test: Test)
                ActorStates.CheckActorEvent(Test, ListenTo(Test.Target))
            end,
        },
    }),
}

return Definition
