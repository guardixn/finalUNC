local Instances = require("@finalUNC/Support/Instances/Instances")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"fireclickdetector">

local Events: { string } = { "MouseClick", "RightMouseClick", "MouseHoverEnter", "MouseHoverLeave" }

local function NewDetector(Test: Test): (ClickDetector, Instances.Log)
    local Detector = Test:Make("ClickDetector", {
        Parent = Instances.FarStage(Test),
    })

    return Detector, Instances.Listen(Test, Detector, Events)
end

local function CheckEvent(Test: Test, Name: string): ()
    local Detector, Log = NewDetector(Test)

    Test:Runs(`fireclickdetector with the event {Name}`, Test.Target, Detector, 0, Name)
    Test:Equal(Instances.Settle(Test, Log, 1), Name, "the events that fired")
    Instances.CheckPlayer(Test, Log[1].Argument, `the argument of {Name}`)
    Test:Equal(Log[1].Count, 1, `the number of arguments of {Name}`)
end

local Definition: Types.Definition = {
    Name = "fireclickdetector",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "fire_click_detector" },
    Lane = "Testbed",
    Purpose = "Fires an event of a ClickDetector as if the local player clicked it or moved the mouse over it",
    Signature = "fireclickdetector(Detector: ClickDetector, Distance: number?, Event: string?): ()",
    Cases = {
        {
            Name = "fires MouseClick with the local player",
            Level = "Core",
            Expect = "MouseClick fires for a detector near the player, and its argument is Players.LocalPlayer",
            Fix = "Call the native function RBX::ClickDetector::fireMouseClick with the distance and with the C++ object of Players.LocalPlayer",
            Run = function(Test: Test)
                local Detector = Test:Make("ClickDetector", {
                    Parent = Instances.NearStage(Test),
                })
                local Log = Instances.Listen(Test, Detector, { "MouseClick" })

                Test:Runs("fireclickdetector with a ClickDetector", Test.Target, Detector)
                Instances.CheckPlayer(Test, Instances.WaitFor(Test, Log, "MouseClick"), "the argument of MouseClick")
            end,
        },
        {
            Name = "works when the player is not in range",
            Level = "Core",
            Expect = "MouseClick fires for a detector that is 10000 studs above the map, with MaxActivationDistance 10",
            Fix = "Do not measure the distance from the character. If the caller gives no distance, use a value that the engine accepts for each detector, such as 0",
            Run = function(Test: Test)
                local Detector, Log = NewDetector(Test)

                Detector.MaxActivationDistance = 10
                Test:Runs("fireclickdetector with a detector that is far away", Test.Target, Detector)
                Instances.WaitFor(Test, Log, "MouseClick")
            end,
        },
        {
            Name = "reaches the server",
            Level = "Core",
            Expect = "in the lobby, the server counts a MouseClick of its own ClickDetector",
            Fix = "Use the click function of the engine, which also sends MouseActionReplicated. firesignal and a loop over getconnections run only the functions of the client",
            Run = function(Test: Test)
                local Detector =
                    Lobby.NeedFixture(Test, "World", "Objects.ClickNear.Detector", "a server that counts clicks")

                Test:True(
                    Judge.Reaches(Test, "ClickNearClicks", function()
                        Test:Runs("fireclickdetector with the detector of the lobby", Test.Target, Detector)
                    end),
                    "the server counted a click on ClickNear in 3 seconds"
                )
            end,
        },
        {
            Name = "RightMouseClick fires only that event",
            Level = "Strict",
            Expect = "the third argument RightMouseClick fires RightMouseClick one time, and no other event",
            Fix = "Read argument 3 with luaL_optstring, compare it with each event name, and call the native function for a right click",
            Run = function(Test: Test)
                CheckEvent(Test, "RightMouseClick")
            end,
        },
        {
            Name = "MouseHoverEnter fires only that event",
            Level = "Strict",
            Expect = "the third argument MouseHoverEnter fires MouseHoverEnter one time, and no other event",
            Fix = "Call the native hover function. It takes only the player and no distance, so it needs its own function type",
            Run = function(Test: Test)
                CheckEvent(Test, "MouseHoverEnter")
            end,
        },
        {
            Name = "MouseHoverLeave fires only that event",
            Level = "Strict",
            Expect = "the third argument MouseHoverLeave fires MouseHoverLeave one time, and no other event",
            Fix = "Call the native function for the end of a hover. Do not fire MouseHoverEnter first",
            Run = function(Test: Test)
                CheckEvent(Test, "MouseHoverLeave")
            end,
        },
        {
            Name = "one call fires one MouseClick",
            Level = "Strict",
            Expect = "a call with no event name fires MouseClick exactly one time, and no other event",
            Fix = "Use only one path to fire the event. A native call plus a loop over the connections runs each handler two times",
            Run = function(Test: Test)
                local Detector, Log = NewDetector(Test)

                Test:Runs("fireclickdetector with a ClickDetector", Test.Target, Detector)
                Test:Equal(Instances.Settle(Test, Log, 1), "MouseClick", "the events that fired")
            end,
        },
        {
            Name = "each call fires again",
            Level = "Strict",
            Expect = "three calls give three MouseClick events",
            Fix = "Do not add a cooldown, and do not disconnect or disable the connections after the first call",
            Run = function(Test: Test)
                local Detector, Log = NewDetector(Test)

                for Count = 1, 3 do
                    Test:Runs(`call {Count} of fireclickdetector`, Test.Target, Detector)
                    Test:True(
                        Test:Until(function()
                            return #Log >= Count
                        end),
                        `MouseClick fired after call {Count}`
                    )
                end

                Test:Equal(
                    Instances.Settle(Test, Log, 3),
                    "MouseClick, MouseClick, MouseClick",
                    "the events that fired"
                )
            end,
        },
        {
            Name = "nil as the distance uses the default",
            Level = "Strict",
            Expect = '(Detector, nil, "RightMouseClick") fires RightMouseClick and raises no error',
            Fix = "Use luaL_optnumber for argument 2. luaL_checknumber raises an error for nil",
            Run = function(Test: Test)
                local Detector, Log = NewDetector(Test)

                Test:Runs("fireclickdetector with nil as the distance", Test.Target, Detector, nil, "RightMouseClick")
                Test:Equal(Instances.Settle(Test, Log, 1), "RightMouseClick", "the events that fired")
            end,
        },
        {
            Name = "works for a detector in a Model",
            Level = "Strict",
            Expect = "MouseClick fires for a ClickDetector whose parent is a Model with a part",
            Fix = "Do not look for a BasePart as the parent. A ClickDetector also works in a Model or a Folder, and then it belongs to all parts in it",
            Run = function(Test: Test)
                local Stage = Instances.FarStage(Test)
                local Model = Test:Make("Model", {
                    Parent = Stage.Parent,
                })

                Stage.Parent = Model

                local Detector = Test:Make("ClickDetector", {
                    Parent = Model,
                })
                local Log = Instances.Listen(Test, Detector, { "MouseClick" })

                Test:Runs("fireclickdetector with a detector in a Model", Test.Target, Detector)
                Instances.WaitFor(Test, Log, "MouseClick")
            end,
        },
        {
            Name = "works for a detector with no parent",
            Level = "Strict",
            Expect = "MouseClick fires for a ClickDetector that is not in the game tree",
            Fix = "Do not read the position of the parent part. The native function needs only the detector, the distance and the player",
            Run = function(Test: Test)
                local Detector = Test:Make("ClickDetector")
                local Log = Instances.Listen(Test, Detector, Events)

                Test:Runs("fireclickdetector with a detector that has no parent", Test.Target, Detector)
                Test:Equal(Instances.Settle(Test, Log, 1), "MouseClick", "the events that fired")
            end,
        },
        {
            Name = "wakes a thread that waits for the event",
            Level = "Strict",
            Expect = "MouseClick:Wait() returns Players.LocalPlayer",
            Fix = "Fire the engine signal. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing",
            Run = function(Test: Test)
                local Detector = NewDetector(Test)
                local Result = Instances.CheckWake(Test, "MouseClick", Detector.MouseClick, function(): ()
                    Test:Runs("fireclickdetector with a ClickDetector", Test.Target, Detector)
                end)

                Instances.CheckPlayer(Test, Result, "the result of MouseClick:Wait()")
            end,
        },
        {
            Name = "writes no property",
            Level = "Strict",
            Expect = "no property of the detector changes during the call, and its part does not move",
            Fix = "Give the distance to the native function as an argument. If you set MaxActivationDistance or Parent and then restore it, a Changed handler of the game sees it",
            Run = function(Test: Test)
                local Part, Detector = Instances.FarStage(Test), Test:Make("ClickDetector")
                local Log, Writes: { string } =
                    Instances.Listen(Test, Detector, Events), Instances.Writes(Test, Detector)
                local Moves: { string } = Instances.Writes(Test, Part, { "CFrame", "Position", "Parent" })

                Detector.Parent = Part

                task.wait()
                table.clear(Writes)
                table.clear(Moves)
                Test:Runs("fireclickdetector with a ClickDetector", Test.Target, Detector)
                Test:Equal(Instances.Settle(Test, Log, 1), "MouseClick", "the events that fired")
                Test:Equal(table.concat(Writes, ", "), "", "the properties of the detector that changed")
                Test:Equal(table.concat(Moves, ", "), "", "the properties of the part that changed")
            end,
        },
        {
            Name = "rejects a value that is not a ClickDetector",
            Level = "Strict",
            Expect = "nil, a string and a table each raise an error",
            Fix = "Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror",
            Run = function(Test: Test)
                Test:Rejects("fireclickdetector with nil", Test.Target, nil)
                Test:Rejects("fireclickdetector with a string", Test.Target, "ClickDetector")
                Test:Rejects("fireclickdetector with a table", Test.Target, {})
            end,
        },
        {
            Name = "rejects an Instance of a wrong class",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a Part in place of the ClickDetector raises an error",
            Fix = 'Check IsA("ClickDetector") before you cast the pointer. The native function reads and calls members that a Part does not have, and that can crash the client',
            Run = function(Test: Test)
                Test:Rejects("fireclickdetector with a Part", Test.Target, Test:Make("Part"))
            end,
        },
    },
}

return Definition
