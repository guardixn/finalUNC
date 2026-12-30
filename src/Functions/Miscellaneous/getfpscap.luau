local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local FrameRate = require("@finalUNC/Support/Client/FrameRate")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getfpscap">
type SetCap = ExecutorTypes.Of<"setfpscap">

local function Read(Test: Test, Fps: number): unknown
    local Value: unknown = nil

    Test:Until(function(): boolean
        Value = Test.Target()

        return type(Value) == "number" and math.abs(Value - Fps) < 0.5
    end, 1)

    return Value
end

local function Start(Test: Test): SetCap
    local SetCap: SetCap = Test:Need("setfpscap")

    FrameRate.KeepCap(Test, SetCap)

    return SetCap
end

local function NeedCap(Test: Test, SetCap: SetCap): ()
    SetCap(30)

    local Rate: number, ScriptTime: number = FrameRate.Reach(Test, 15, 36, 2)

    if Rate < 15 or Rate > 36 then
        Test:Skip(
            "the game does not run with 30 frames per second after setfpscap(30), so this cap has no effect. See the result of setfpscap"
        )
    end

    FrameRate.NeedIdleFrames(Test, ScriptTime)
end

local Definition: Types.Definition = {
    Name = "getfpscap",
    Category = "Miscellaneous",
    Tier = "Standard",
    Aliases = { "get_fps_cap" },
    Lane = "Solo",
    Purpose = "Returns the frame rate cap that is set now",
    Signature = "getfpscap(): number",
    Cases = {
        {
            Name = "gives the value from setfpscap",
            Level = "Core",
            Expect = "the number from setfpscap for two different caps, and setfpscap(30) really slows the game down",
            Fix = "Read the same place that setfpscap writes, convert the frame interval back with 1 / Interval, and push the result with lua_pushnumber",
            Run = function(Test: Test)
                local SetCap: SetCap = Start(Test)

                for _, Fps: number in { Values.RandomNumber(31, 43), Values.RandomNumber(46, 58) } do
                    SetCap(Fps)
                    Test:Near(Read(Test, Fps), Fps, 0.5, `the cap after setfpscap({Fps})`)
                end

                NeedCap(Test, SetCap)
            end,
        },
        {
            Name = "the old cap is gone after setfpscap(0)",
            Level = "Strict",
            Expect = "after setfpscap(0) the result is a number, such as 0 or infinity, but not the old cap of 53",
            Fix = "Store the new state also when the cap is removed. Return 0 for no cap, which is the value that a script gives to setfpscap",
            Run = function(Test: Test)
                local SetCap: SetCap = Start(Test)

                SetCap(53)
                Read(Test, 53)
                SetCap(0)
                Test:Until(function(): boolean
                    return Test.Target() ~= 53
                end, 1)

                local Value: number = Test:Type(Test.Target(), "number", "the cap after setfpscap(0)")

                Test:True(math.abs(Value - 53) >= 0.5, "the cap after setfpscap(0) is not 53 any more")
            end,
        },
        {
            Name = "is the cap and not the measured rate",
            Level = "Strict",
            Expect = "the value stays exactly the same for a quarter of a second",
            Fix = "Return the stored cap. The measured rate changes in each frame, such as 36.8 and then 37.1, and belongs to another function",
            Run = function(Test: Test)
                local SetCap: SetCap = Start(Test)

                SetCap(37)
                Test:Near(Read(Test, 37), 37, 0.5, "the cap after setfpscap(37)")

                local First: number, Last: number = Test.Target(), 0

                Test:Until(function(): boolean
                    Last = Test.Target()

                    return Last ~= First
                end, 0.25)
                Test:Equal(Last, First, "the cap in a later call")
            end,
        },
    },
}

return Definition
