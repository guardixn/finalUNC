local Instances = require("@finalUNC/Support/Instances")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"firetouchinterest">

local Events: { string } = { "Touched", "TouchEnded" }
local UsesOwn: boolean? = nil

local function NewPart(Test: Test, Offset: number, Anchored: boolean): any
    return Test:Make("Part", {
        Name = Test:Random(),
        Size = Vector3.new(1, 1, 1),
        Position = Vector3.new(1000 + Offset, 20000, 0),
        Anchored = Anchored,
        CanCollide = false,
        Transparency = 1,
        Parent = workspace,
    })
end

local function OwnPair(Test: Test): (any, any, { any })
    local Toucher, Pad = NewPart(Test, 0, false), NewPart(Test, 500, true)
    local Log: { any } = Instances.Listen(Test, Pad, Events)

    task.wait()

    return Toucher, Pad, Log
end

local function FindCharacterPart(Test: Test): any
    local Character = Instances.LocalPlayer(Test).Character

    for _, v: string in { "Head", "HumanoidRootPart" } do
        local Part: any = Character and Character:FindFirstChild(v)

        if Part and Part:IsA("BasePart") and Part.CanTouch and not Part.Anchored then
            return Part
        end
    end

    return Test:Skip("this check needs the head or the root part of your character. Run it again after you spawn")
end

local function NewPair(Test: Test): (any, any, { any })
    if UsesOwn == nil then
        local Toucher, Pad, Log: { any } = OwnPair(Test)
        local Success: boolean = pcall(Test.Target, Toucher, Pad, 0)

        UsesOwn = not Success or Test:Until(function()
            return #Log > 0
        end, 1)
    end

    local Toucher, Pad, Log: { any } = OwnPair(Test)

    if not UsesOwn then
        Toucher = FindCharacterPart(Test)
    end

    return Toucher, Pad, Log
end

local function CheckApart(Test: Test, Distance: number): ()
    Test:True(
        Distance > 10,
        `the parts stayed more than 10 studs apart (the smallest distance was {math.floor(Distance)})`
    )
end

local function FindEvent(Log: { any }, Name: string, Start: number): number?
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
            Expect = "Target.Touched fires with the first part as its argument, and the two parts never come near each other",
            Fix = "Call World::reportTouchInfo with the primitives of both parts and the type for a start. Give the first argument as the part that touches, and do not write a CFrame",
            Run = function(Test: Test)
                local Toucher, Pad, Log: { any } = NewPair(Test)
                local Distance: () -> number = Instances.Distance(Test, Toucher, Pad)

                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Test:True(Instances.Waits(Test, Log, "Touched") == Toucher, "the argument of Touched == the first part")
                CheckApart(Test, Distance())
            end,
        },
        {
            Name = "1 ends the touch",
            Level = "Core",
            Expect = "after a start, Target.TouchEnded fires with the first part as its argument",
            Fix = "Compare the number with 0 and 1. Do not use lua_toboolean, because 0 and 1 are both true in Luau",
            Run = function(Test: Test)
                local Toucher, Pad, Log: { any } = NewPair(Test)

                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Instances.Waits(Test, Log, "Touched")
                table.clear(Log)
                Test:Runs("firetouchinterest with 1", Test.Target, Toucher, Pad, 1)
                Test:True(
                    Instances.Waits(Test, Log, "TouchEnded") == Toucher,
                    "the argument of TouchEnded == first part"
                )
            end,
        },
        {
            Name = "reaches the server",
            Level = "Core",
            Expect = "in the lobby, the server counts a touch of its own part by your character, and the character does not go there",
            Fix = "Report the touch to the physics world of the engine, which sends it to the server. firesignal and a loop over getconnections run only the functions of the client",
            Run = function(Test: Test)
                local Pad = Lobby.NeedFixture(Test, "World", "Objects.TouchPad", "a server that counts touches")
                local Toucher = FindCharacterPart(Test)
                local Distance: () -> number = Instances.Distance(Test, Toucher, Pad)

                Test:Defer(function()
                    Test.Target(Toucher, Pad, 1)
                end)
                Test:True(
                    Judge.Reaches(Test, "Touches", function()
                        Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                    end),
                    "the server counted a touch of TouchPad in 3 seconds"
                )
                CheckApart(Test, Distance())
            end,
        },
        {
            Name = "0 does not end the touch",
            Level = "Strict",
            Expect = "only Touched fires after 0, exactly one time",
            Fix = "Send only the event that the caller asked for. A function that moves the part and moves it back gives Touched and TouchEnded in one call",
            Run = function(Test: Test)
                local Toucher, Pad, Log: { any } = NewPair(Test)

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
                local Toucher, Pad, Log: { any } = NewPair(Test)

                Test:Runs("firetouchinterest with true", Test.Target, Toucher, Pad, true)

                local Start: boolean = Test:Until(function()
                    return FindEvent(Log, "Touched", 1)
                end, 1)

                if not Start then
                    Test:Runs("firetouchinterest with false", Test.Target, Toucher, Pad, false)
                end

                local HasTouch: boolean = Test:Until(function()
                    return FindEvent(Log, "Touched", 1)
                end)

                Test:True(HasTouch, "Touched fired after a call with true or after a call with false")

                local Touch = FindEvent(Log, "Touched", 1)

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
                local Toucher, Pad, Log: { any } = NewPair(Test)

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
                local Read: () -> any = Instances.Waiter(Test, Pad.Touched)

                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Test:True(Test:Until(Read), "Touched:Wait() returned in 3 seconds")
                Test:True(Read() == Toucher, "the result of Touched:Wait() == the first part")
            end,
        },
        {
            Name = "moves no part and writes no property",
            Level = "Strict",
            Expect = "no property of the second part changes, and no script writes the CFrame of the first part",
            Fix = "Do not move one part to the other one. Use the physics function of the engine, which needs no contact and no write",
            Run = function(Test: Test)
                local Toucher, Pad, Log: { any } = NewPair(Test)
                local Writes: { string } = Instances.Writes(Test, Pad)
                local Moves: { string } = {}

                if UsesOwn then
                    Moves = Instances.Writes(Test, Toucher, { "CFrame", "Parent" })
                end

                task.wait()
                table.clear(Writes)
                table.clear(Moves)
                Test:Runs("firetouchinterest with 0", Test.Target, Toucher, Pad, 0)
                Instances.Waits(Test, Log, "Touched")
                Test:Runs("firetouchinterest with 1", Test.Target, Toucher, Pad, 1)
                Instances.Waits(Test, Log, "TouchEnded")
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
