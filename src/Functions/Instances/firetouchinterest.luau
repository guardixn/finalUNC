local Instances = require("@finalUNC/Support/Instances/Instances")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"firetouchinterest">

local Events: { string } = { "Touched", "TouchEnded" }
local UsesOwn: boolean? = nil

local function NewPart(Test: Test, Offset: number, Anchored: boolean): Part
    return Test:Make("Part", {
        Name = Test:Random(),
        Size = Vector3.one,
        Position = Vector3.new(1000 + Offset, 20000, 0),
        Anchored = Anchored,
        CanCollide = false,
        Transparency = 1,
        Parent = workspace,
    })
end

local function OwnPair(Test: Test): (Part, Part, Instances.Log)
    local Toucher, Pad = NewPart(Test, 0, false), NewPart(Test, 500, true)
    local Log = Instances.Listen(Test, Pad, Events)

    task.wait()

    return Toucher, Pad, Log
end

local function FindCharacterPart(Test: Test): BasePart
    local Character: Model? = Instances.LocalPlayer(Test).Character

    for _, v: string in { "Head", "HumanoidRootPart" } do
        local Part: Instance? = Character and Character:FindFirstChild(v)

        if Part and Part:IsA("BasePart") and Part.CanTouch and not Part.Anchored then
            return Part
        end
    end

    return Test:Skip("this check needs the head or the root part of your character. Run it again after you spawn")
end

local function NewPair(Test: Test): (BasePart, Part, Instances.Log)
    if UsesOwn == nil then
        local Toucher, Pad, Log = OwnPair(Test)
        local Success: boolean = pcall(Test.Target, Toucher, Pad, 0)

        UsesOwn = not Success or Test:Until(function()
            return #Log > 0
        end, 1)
    end

    local Toucher, Pad, Log = OwnPair(Test)

    return UsesOwn and Toucher or FindCharacterPart(Test), Pad, Log
end

local function CheckApart(Test: Test, Gap: number): ()
    Test:True(Gap > 10, `the gap between the parts stayed above 10 studs (the smallest gap was {math.floor(Gap)})`)
end

local function FindEvent(Log: Instances.Log, Name: string, Start: number): number?
    for Position = Start, #Log do
        if Log[Position].Name == Name then
            return Position
        end
    end

    return nil
end

local Definition: Types.Definition = {
    Name = "firetouchinterest",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "fire_touch_interest", "firetouchtransmitter" },
    Purpose = "Starts or ends a touch between two parts with no physical contact",
    Signature = "firetouchinterest(Toucher: BasePart, Target: BasePart, Toggle: boolean | number): ()",
    Cases = {
        {
            Name = "0 starts a touch",
            Level = "Core",
            Expect = "Target.Touched fires with the first part as its argument, and the gap between the two parts stays above 10 studs, also if a part gets another size",
            Fix = "Call World::reportTouchInfo with the primitives of both parts and the type for a start. Give the first argument as the part that touches, and write no CFrame and no Size",
            Run = function(Test: Test)
                local Toucher, Pad, Log = NewPair(Test)
                local ReadGap: () -> number = Instances.WatchGap(Test, Toucher, Pad)

                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Test:True(
                    Instances.WaitFor(Test, Log, "Touched") == Toucher,
                    "the argument of Touched == the first part"
                )
                CheckApart(Test, ReadGap())
            end,
        },
        {
            Name = "1 ends the touch",
            Level = "Core",
            Expect = "after a start, Target.TouchEnded fires with the first part as its argument",
            Fix = "Compare the number with 0 and 1. Do not use lua_toboolean, because 0 and 1 are both true in Luau",
            Run = function(Test: Test)
                local Toucher, Pad, Log = NewPair(Test)

                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Instances.WaitFor(Test, Log, "Touched")
                table.clear(Log)
                Test:Runs("firetouchinterest with 1", Test.Target, Toucher, Pad, 1)
                Test:True(
                    Instances.WaitFor(Test, Log, "TouchEnded") == Toucher,
                    "the argument of TouchEnded == first part"
                )
            end,
        },
        {
            Name = "reaches the server",
            Level = "Core",
            Expect = "in the lobby, a touch of your character with a part reaches the game server, and the character does not go there and does not grow",
            Fix = "Report the touch to the physics world of the engine, which sends it to the server. firesignal and a loop over getconnections run only the functions of the client",
            Run = function(Test: Test)
                local Pad = Lobby.NeedFixture(Test, "World", "Objects.TouchPad", "a server that counts touches")
                local Toucher = FindCharacterPart(Test)
                local ReadGap: () -> number = Instances.WatchGap(Test, Toucher, Pad)

                Test:Defer(function()
                    Test.Target(Toucher, Pad, 1)
                end)
                Test:True(
                    Judge.Reaches(Test, "Touches", function()
                        Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                    end),
                    "the server counted a touch of TouchPad in 3 seconds"
                )
                CheckApart(Test, ReadGap())
            end,
        },
        {
            Name = "0 does not end the touch",
            Level = "Strict",
            Expect = "only Touched fires after 0, exactly one time",
            Fix = "Send only the event that the caller asked for. A function that moves the part and moves it back gives Touched and TouchEnded in one call",
            Run = function(Test: Test)
                local Toucher, Pad, Log = NewPair(Test)

                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Test:Equal(Instances.Settle(Test, Log, 1), "Touched", "the events after 0")
            end,
        },
        {
            Name = "one boolean starts and the other one ends",
            Level = "Strict",
            Expect = "true starts and false ends (sUNC), or false starts and true ends (some executors). The two booleans never do the same thing",
            Fix = "Test lua_type first. For a boolean use lua_toboolean, because lua_tointegerx gives 0 for true and for false. sUNC defines true as the start",
            Run = function(Test: Test)
                local Toucher, Pad, Log = NewPair(Test)

                Test:Runs("firetouchinterest with true", Test.Target, Toucher, Pad, true)

                local Start: boolean = Test:Until(function()
                    return FindEvent(Log, "Touched", 1)
                end, 1)

                if not Start then
                    Test:Runs("firetouchinterest with false", Test.Target, Toucher, Pad, false)
                end

                Test:True(
                    Test:Until(function()
                        return FindEvent(Log, "Touched", 1)
                    end),
                    "Touched fired after a call with true or after a call with false"
                )

                local Touch: number = FindEvent(Log, "Touched", 1) or 1

                Test:Runs(`firetouchinterest with {not Start}`, Test.Target, Toucher, Pad, not Start)

                local HasEnd: boolean = Test:Until(function()
                    return FindEvent(Log, "TouchEnded", Touch)
                end)

                Test:True(
                    HasEnd,
                    `TouchEnded fired after {Start} and then {not Start} (events: {Instances.Names(Log)})`
                )

                if not Start then
                    Test:Note("Here false starts a touch and true ends it. sUNC defines the opposite")
                end
            end,
        },
        {
            Name = "touch can start and end again",
            Level = "Strict",
            Timeout = 20,
            Expect = "0, 1, 0, 1 gives Touched, TouchEnded, Touched, TouchEnded",
            Fix = "Do not disconnect the events or remove the TouchInterest object after the first touch",
            Run = function(Test: Test)
                local Toucher, Pad, Log = NewPair(Test)

                for Step = 1, 4 do
                    Test:Runs(`call {Step} of firetouchinterest`, Test.Target, Toucher, Pad, (Step + 1) % 2)
                    Test:True(
                        Test:Until(function()
                            return #Log >= Step
                        end),
                        `an event fired after call {Step}`
                    )
                end

                local Fired: string = Instances.Settle(Test, Log, 4)

                Test:Equal(Fired, "Touched, TouchEnded, Touched, TouchEnded", "the events in their order")
            end,
        },
        {
            Name = "wakes a thread that waits for the event",
            Level = "Strict",
            Expect = "Target.Touched:Wait() returns the first part",
            Fix = "Report the touch to the engine. A Luau loop that calls Connection.Function does not wake a waiting thread, and the server sees nothing",
            Run = function(Test: Test)
                local Toucher, Pad = NewPair(Test)
                local Result = Instances.CheckWake(Test, "Touched", Pad.Touched, function(): ()
                    Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                end)

                Test:True(Result == Toucher, "the result of Touched:Wait() == the first part")
            end,
        },
        {
            Name = "moves no part and writes no property",
            Level = "Strict",
            Expect = "no property of the second part changes, and no script writes the CFrame or the Size of the first part",
            Fix = "Do not move one part to the other one. Use the physics function of the engine, which needs no contact and no write",
            Run = function(Test: Test)
                local Toucher, Pad, Log = NewPair(Test)
                local Writes: { string } = Instances.Writes(Test, Pad)
                local Moves: { string } =
                    Instances.Writes(Test, Toucher, UsesOwn and { "CFrame", "Size", "Parent" } or {})

                task.wait()
                table.clear(Writes)
                table.clear(Moves)
                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Instances.WaitFor(Test, Log, "Touched")
                Test:Runs("firetouchinterest with 1", Test.Target, Toucher, Pad, 1)
                Instances.WaitFor(Test, Log, "TouchEnded")
                Test:Equal(table.concat(Writes, ", "), "", "the properties of the second part that changed")
                Test:Equal(table.concat(Moves, ", "), "", "the properties of the first part that changed")
            end,
        },
        {
            Name = "rejects a value that is not a BasePart",
            Level = "Strict",
            Expect = "nil or a table in place of a part raises an error",
            Fix = "Check the userdata tag of both arguments before you read the pointers, and call luaL_argerror",
            Run = function(Test: Test)
                local Toucher, Pad = OwnPair(Test)

                Test:Rejects("firetouchinterest with nil as the first part", Test.Target, nil, Pad, 0)
                Test:Rejects("firetouchinterest with nil as the second part", Test.Target, Toucher, nil, 0)
                Test:Rejects("firetouchinterest with a table as the second part", Test.Target, Toucher, {}, 0)
            end,
        },
        {
            Name = "rejects an Instance of a wrong class",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a Folder in place of one of the parts raises an error",
            Fix = 'Check IsA("BasePart") for both arguments before you read the primitive. A Folder has no primitive, so the engine gets a garbage pointer',
            Run = function(Test: Test)
                local Toucher, Pad = OwnPair(Test)
                local Folder = Test:Make("Folder")

                Test:Rejects("firetouchinterest with a Folder as the first part", Test.Target, Folder, Pad, 0)
                Test:Rejects("firetouchinterest with a Folder as the second part", Test.Target, Toucher, Folder, 0)
            end,
        },
    },
}

return Definition
