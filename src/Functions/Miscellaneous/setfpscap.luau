local FrameRate = require("@finalUNC/Support/FrameRate")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"setfpscap">

local Slow: { [string]: number } = { Fps = 30, Low = 15, High = 36 }
local Middle: { [string]: number } = { Fps = 45, Low = 37, High = 53 }
local Free: { [string]: number } = { Fps = 0, Low = 54, High = math.huge }

local Rates: { [number]: number } = {}
local ScriptTimes: { [number]: number } = {}

local function Measure(Test: Test): ()
    table.clear(Rates)
    FrameRate.KeepCap(Test, Test.Target)

    if FrameRate.Reach(Test, Free.Low, Free.High, 0.5) < Free.Low then
        Test:Runs("setfpscap(0)", Test.Target, 0)

        if FrameRate.Reach(Test, Free.Low, Free.High, 1) < Free.Low then
            Test:Skip(
                `the game runs with less than {Free.Low} frames per second without a cap, so a cap cannot be seen`
            )
        end
    end

    for _, v: { [string]: number } in { Slow, Middle, Free } do
        Test:Runs(`setfpscap({v.Fps})`, Test.Target, v.Fps)
        Rates[v.Fps], ScriptTimes[v.Fps] = FrameRate.Reach(Test, v.Low, v.High, 3)
    end
end

local function Check(Test: Test, Step: { [string]: number }): ()
    local Rate: number? = Rates[Step.Fps]

    if not Rate then
        Test:Skip("the first check of this function did not get this far, so there is no measured frame rate")
    end

    if Rate < Step.Low or Rate > Step.High then
        Test:Fail(
            `the frames per second after setfpscap({Step.Fps})`,
            Step.High == math.huge and `{Step.Low} or more` or `between {Step.Low} and {Step.High}`,
            string.format("%.1f", Rate)
        )
    end

    Test:True(Rate >= Step.Low, "the frame rate is in the expected range")
end

local Definition: Types.Definition = {
    Name = "setfpscap",
    Category = "Miscellaneous",
    Tier = "Standard",
    Aliases = { "set_fps_cap" },
    Lane = "Solo",
    Timeout = 30,
    Purpose = "Sets the highest number of frames per second for the game",
    Signature = "setfpscap(Fps: number): ()",
    Cases = {
        {
            Name = "limits the frame rate",
            Level = "Core",
            Expect = "after setfpscap(30) the game runs with about 30 frames per second",
            Fix = "Write 1 / Fps as a double into the frame interval of the task scheduler, or set UserGameSettings.FramerateCap. A number that you only store changes nothing, and a loop that waits in a script blocks all other scripts. The interval is in seconds, not in milliseconds",
            Run = function(Test: Test)
                Measure(Test)
                Check(Test, Slow)
                FrameRate.NeedIdleFrames(Test, ScriptTimes[Slow.Fps])
            end,
        },
        {
            Name = "a later call replaces the cap",
            Level = "Strict",
            Expect = "setfpscap(45) after setfpscap(30) raises the frame rate to about 45",
            Fix = "Replace the stored cap on each call. Do not keep the lowest value, and do not install a second limiter next to the first one",
            Run = function(Test: Test)
                Check(Test, Middle)
            end,
        },
        {
            Name = "zero removes the cap",
            Level = "Strict",
            Expect = "after a cap below 54, setfpscap(0) raises the frame rate to 54 or more",
            Fix = "Treat 0 as no limit, and write a very short frame interval for it, such as 1 / 10000. The result of 1 / 0 is infinity, and with this interval the game stops",
            Run = function(Test: Test)
                Check(Test, { Fps = Middle.Fps, Low = Slow.Low, High = Middle.High })
                Check(Test, Free)
            end,
        },
        {
            Name = "rejects a text",
            Level = "Strict",
            Expect = "setfpscap with a text that is not a number raises an error",
            Fix = "Read the argument with luaL_checknumber. lua_tonumber gives 0 for a wrong type, and then the cap disappears without a message",
            Run = function(Test: Test)
                FrameRate.KeepCap(Test, Test.Target)
                Test:Rejects("setfpscap with a word", Test.Target, Values.RandomName())
            end,
        },
    },
}

return Definition
