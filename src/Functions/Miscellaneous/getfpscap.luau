local FrameRate = require("@finalUNC/Support/FrameRate")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"getfpscap">

local function Reads(Test: Test, Fps: number): any
    local Value: any = nil

    Test:Until(function()
        Value = Test.Target()

        return type(Value) == "number" and math.abs(Value - Fps) < 0.5
    end, 1)

    return Value
end

local function Start(Test: Test): any
    local SetCap = Test:Need("setfpscap")

    FrameRate.KeepCap(Test, SetCap)

    return SetCap
end

local function NeedCap(Test: Test, SetCap: any): ()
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
    Tier = "Extended",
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
                local SetCap = Start(Test)

                for _, Fps: number in { Values.RandomNumber(31, 43), Values.RandomNumber(46, 58) } do
                    SetCap(Fps)
                    Test:Near(Reads(Test, Fps), Fps, 0.5, `the cap after setfpscap({Fps})`)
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
                local SetCap = Start(Test)

                SetCap(53)
                Reads(Test, 53)
                SetCap(0)

                Test:Until(function()
                    return Test.Target() ~= 53
                end, 1)

                local Value = Test.Target()

                Test:Type(Value, "number", "the cap after setfpscap(0)")
                Test:True(math.abs(Value - 53) >= 0.5, "the cap after setfpscap(0) is not 53 any more")
            end,
        },
        {
            Name = "is the cap and not the measured rate",
            Level = "Strict",
            Expect = "the value stays exactly the same for a quarter of a second",
            Fix = "Return the stored cap. The measured rate changes in each frame, such as 36.8 and then 37.1, and belongs to another function",
            Run = function(Test: Test)
                local SetCap = Start(Test)

                SetCap(37)
                Test:Near(Reads(Test, 37), 37, 0.5, "the cap after setfpscap(37)")

                local First, Changed: any = Test.Target(), nil

                Test:Until(function()
                    local Value = Test.Target()

                    if Value ~= First then
                        Changed = Value
                    end

                    return Changed ~= nil
                end, 0.25)
                Test:Equal(Changed or First, First, "the cap in a later call")
            end,
        },
    },
}

return Definition
