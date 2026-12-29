local Instances = require("@finalUNC/Support/Instances")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"fireproximityprompt">

local function NewPrompt(Test: Test, Properties: { [string]: any }, Near: boolean?): (any, { any })
    if not Instances.Service(Test, "ProximityPromptService").Enabled then
        Test:Skip("this game turned all prompts off with ProximityPromptService.Enabled")
    end

    local Prompt = Test:Make("ProximityPrompt", {
        Style = Enum.ProximityPromptStyle.Custom,
    })

    for Key: string, Value: any in Properties do
        Prompt[Key] = Value
    end

    Prompt.Parent = Instances.Stage(Test, Near)

    return Prompt, Instances.Listen(Test, Prompt, { "Triggered" })
end

local function ReachesServer(Test: Test, Name: string): boolean
    local Prompt = Lobby.NeedFixture(Test, "World", `Objects.{Name}.Prompt`, "a server that counts triggers")

    return Judge.Reaches(Test, `{Name}Triggers`, function()
        Test:Runs(`fireproximityprompt with {Name}`, Test.Target, Prompt)
    end)
end

local Definition: Types.Definition = {
    Name = "fireproximityprompt",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "fire_proximity_prompt" },
    Purpose = "Triggers a ProximityPrompt immediately, with no hold time and no distance check",
    Signature = "fireproximityprompt(Prompt: ProximityPrompt): ()",
    Cases = {
        {
            Name = "fires Triggered with the local player",
            Level = "Core",
            Expect = "Triggered fires for a prompt near the player, and its argument is Players.LocalPlayer",
            Fix = "Call the native function that the engine runs after a complete hold, RBX::ProximityPrompt::onTriggered. If the argument is nil, the function did not get the local player",
            Run = function(Test: Test)
                local Prompt, Log: { any } = NewPrompt(Test, {
                    RequiresLineOfSight = false,
                }, true)

                Test:Runs("fireproximityprompt with a prompt near the player", Test.Target, Prompt)
                Instances.CheckPlayer(Test, Instances.Waits(Test, Log, "Triggered"), "the argument of Triggered")
            end,
        },
        {
            Name = "ignores HoldDuration",
            Level = "Core",
            Expect = "Triggered fires in less than 3 seconds for a prompt with a HoldDuration of 60 seconds",
            Fix = "Do not call InputHoldBegin and wait, because that is a real hold. Call the native function that runs after the hold",
            Run = function(Test: Test)
                local Prompt, Log: { any } = NewPrompt(Test, {
                    HoldDuration = 60,
                    RequiresLineOfSight = false,
                }, true)

                Test:Runs("fireproximityprompt with HoldDuration 60", Test.Target, Prompt)
                Instances.Waits(Test, Log, "Triggered")
            end,
        },
        {
            Name = "ignores distance and line of sight",
            Level = "Core",
            Expect = "Triggered fires for a prompt that is 10000 studs above the map, with MaxActivationDistance 1 and RequiresLineOfSight on",
            Fix = "Do not move the camera or the character, and do not send a key press. Those paths need a prompt that is visible and in range",
            Run = function(Test: Test)
                local Prompt, Log: { any } = NewPrompt(Test, {
                    MaxActivationDistance = 1,
                    RequiresLineOfSight = true,
                })

                Test:Runs("fireproximityprompt with a prompt that is far away", Test.Target, Prompt)
                Instances.Waits(Test, Log, "Triggered")
            end,
        },
        {
            Name = "reaches the server",
            Level = "Core",
            Expect = "in the lobby, the server counts a trigger of its own prompt that needs no hold",
            Fix = "Use the trigger function of the engine, which also sends TriggeredActionReplicated. firesignal and a loop over getconnections run only the functions of the client",
            Run = function(Test: Test)
                Test:True(
                    ReachesServer(Test, "PromptInstant"),
                    "the server counted a trigger of PromptInstant in 3 seconds"
                )

                for _, v: string in { "PromptHold", "PromptFar" } do
                    Test:Note(
                        `The server {ReachesServer(Test, v) and "also counted" or "did not count"} a trigger of {v}`
                    )
                end
            end,
        },
        {
            Name = "one call fires one Triggered",
            Level = "Strict",
            Expect = "the first call gives one event, and the second call gives one more",
            Fix = "Use only one path to fire the event. A native call plus firesignal gives two events. Do not keep a flag that stops the second call",
            Run = function(Test: Test)
                local Prompt, Log: { any } = NewPrompt(Test, {})

                Test:Runs("the first call of fireproximityprompt", Test.Target, Prompt)
                Test:Equal(Instances.Settle(Test, Log, 1), "Triggered", "the events after the first call")
                Test:Equal(Log[1].Count, 1, "the number of arguments of Triggered")
                Test:Runs("the second call of fireproximityprompt", Test.Target, Prompt)
                Test:Equal(Instances.Settle(Test, Log, 2), "Triggered, Triggered", "the events after the second call")
            end,
        },
        {
            Name = "fires PromptTriggered of the service",
            Level = "Strict",
            Expect = "ProximityPromptService.PromptTriggered fires one time with the prompt and the local player, as it does for a real key",
            Fix = "Call the trigger function of the engine. A game can handle all prompts in one function of ProximityPromptService, and firesignal(Prompt.Triggered) does not reach it",
            Run = function(Test: Test)
                local Prompt = NewPrompt(Test, {})
                local Service, Players: { any } = Instances.Service(Test, "ProximityPromptService"), {}
                local Connection: RBXScriptConnection = Service.PromptTriggered:Connect(
                    function(Triggered: any, Player: any)
                        if Triggered == Prompt then
                            table.insert(Players, Player)
                        end
                    end
                )

                Test:Defer(function()
                    Connection:Disconnect()
                end)
                Test:Runs("fireproximityprompt with a prompt", Test.Target, Prompt)
                Test:Until(function()
                    return #Players > 0
                end)
                Test:Equal(#Players, 1, "the number of PromptTriggered events for this prompt")
                Instances.CheckPlayer(Test, Players[1], "the second argument of PromptTriggered")
            end,
        },
        {
            Name = "wakes a thread that waits for the event",
            Level = "Strict",
            Expect = "Triggered:Wait() returns Players.LocalPlayer",
            Fix = "Fire the engine signal. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing",
            Run = function(Test: Test)
                local Prompt = NewPrompt(Test, {})
                local Read: () -> any = Instances.Waiter(Test, Prompt.Triggered)

                Test:Runs("fireproximityprompt with a prompt", Test.Target, Prompt)
                Test:True(Test:Until(Read), "Triggered:Wait() returned in 3 seconds")
                Instances.CheckPlayer(Test, Read(), "the result of Triggered:Wait()")
            end,
        },
        {
            Name = "writes no property",
            Level = "Strict",
            Expect = "no property of the prompt changes during the call, not even for a short time",
            Fix = "Do not set HoldDuration, MaxActivationDistance, RequiresLineOfSight or Parent. A Changed handler of the game sees each write, also when you restore the value",
            Run = function(Test: Test)
                local Prompt, Log: { any } = NewPrompt(Test, {
                    HoldDuration = 60,
                    MaxActivationDistance = 1,
                })
                local Writes: { string } = Instances.Writes(Test, Prompt)

                task.wait()
                table.clear(Writes)
                Test:Runs("fireproximityprompt with a prompt", Test.Target, Prompt)
                Test:Equal(Instances.Settle(Test, Log, 1), "Triggered", "the events that fired")
                Test:Equal(table.concat(Writes, ", "), "", "the properties of the prompt that changed")
            end,
        },
        {
            Name = "leaves a disabled prompt disabled",
            Level = "Strict",
            Expect = "Enabled stays false during and after the call. The event can fire or not, because no public source defines it",
            Fix = "Do not set Enabled to true for the call. A Changed handler of the game sees it, and an error in between leaves the prompt enabled",
            Run = function(Test: Test)
                local Prompt, Log: { any } = NewPrompt(Test, {
                    Enabled = false,
                })
                local Writes: { string } = Instances.Writes(Test, Prompt)

                task.wait()
                table.clear(Writes)

                local Success: boolean = pcall(Test.Target, Prompt)
                local Fired: boolean = Instances.Settle(Test, Log, 0) ~= ""

                Test:Equal(table.concat(Writes, ", "), "", "the properties of the prompt that changed")
                Test:False(Prompt.Enabled, "Enabled after the call")
                Test:Note(Success and "The call gave no error" or "The call gave an error")
                Test:Note(Fired and "Triggered fired" or "Triggered did not fire")
            end,
        },
        {
            Name = "rejects a value that is not a ProximityPrompt",
            Level = "Strict",
            Expect = "nil, a string and a table each raise an error",
            Fix = "Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror",
            Run = function(Test: Test)
                Test:Rejects("fireproximityprompt with nil", Test.Target, nil)
                Test:Rejects("fireproximityprompt with a string", Test.Target, "ProximityPrompt")
                Test:Rejects("fireproximityprompt with a table", Test.Target, {})
            end,
        },
        {
            Name = "rejects an Instance of a wrong class",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a Part in place of the ProximityPrompt raises an error",
            Fix = 'Check IsA("ProximityPrompt") before you cast the pointer. The native function reads and calls members that a Part does not have, and that can crash the client',
            Run = function(Test: Test)
                Test:Rejects("fireproximityprompt with a Part", Test.Target, Test:Make("Part"))
            end,
        },
    },
}

return Definition
