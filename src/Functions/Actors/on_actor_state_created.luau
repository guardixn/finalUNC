local ActorStates = require("@finalUNC/Support/Actors/ActorStates")
local Actors = require("@finalUNC/Support/Actors/Actors")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"on_actor_state_created">

local Definition: Types.Definition = {
    Name = "on_actor_state_created",
    Category = "Actors",
    Tier = "Optional",
    Aliases = { "syn.on_actor_state_created" },
    IsValue = true,
    Purpose = "A signal that passes the Actor when a new Actor state appears",
    Signature = "on_actor_state_created: Signal<Actor>",
    Blind = "Without getactorstates and getluastate, nothing shows if a new Actor got a new Luau state, so a silent signal is then not a proof of a fault",
    Lane = "Actors",
    Timeout = 25,
    Cases = Proof.AfterEach(Actors.NeedActor, {
        {
            Name = "accepts a listener",
            Level = "Core",
            Expect = "on_actor_state_created:Connect accepts a function",
            Fix = "Put a signal object with Connect in the global. A BindableEvent has no Connect, so if you use one, give its Event",
            Run = function(Test: Test)
                local Connection = Test:Runs("Connect with a function", function()
                    return Test.Target:Connect(function() end)
                end)

                Test:Defer(function()
                    pcall(function()
                        Connection:Disconnect()
                    end)
                end)
            end,
        },
        {
            Name = "passes the Actor",
            Level = "Core",
            Expect = "the signal fires for an Actor that gets a new Luau state, and the first value is an Instance of the class Actor",
            Fix = "Fire the signal for each new global_State. Push the Actor with pushInstance in the state of the listener. Do not pass the thread, the state object or a raw pointer",
            Run = function(Test: Test)
                ActorStates.CheckActorEvent(Test, function(Listener: (...any) -> ()): any
                    return Test.Target:Connect(Listener)
                end)
            end,
        },
    }),
}

return Definition
