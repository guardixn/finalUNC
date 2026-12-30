local Definitions = require("@finalUNC/Definitions")
local Env = require("@finalUNC/Shared/Env")
local Runner = require("@finalUNC/Runner")
local Safe = require("@finalUNC/Shared/Safe")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Sample = {
    Want: Types.State,
    Run: (Test: Types.Test) -> (),
}

local SelfTest = {}

local DeadTargets: number = 2
local Pure: { [Types.Category]: boolean } = {
    Crypt = true,
    Encoding = true,
    Regex = true,
}

local function Double(Value: number): number
    return Value * 2
end

local function NewSample(Want: Types.State, Run: (Test: Types.Test) -> ()): Sample
    return {
        Want = Want,
        Run = Run,
    }
end

local function Samples(): { Sample }
    return Values.Shuffle({
        NewSample("Passed", function(Test: Types.Test): ()
            Test:Equal(Test.Target(21), 42, "the result")
        end),
        NewSample("Passed", function(Test: Types.Test): ()
            Test:Rejects("the call", error, "on purpose")
        end),
        NewSample("Failed", function(Test: Types.Test): ()
            Test:Equal(Test.Target(21), 43, "the result")
        end),
        NewSample("Failed", function(Test: Types.Test): ()
            Test:Type(newproxy(true), "Instance", "the object")
        end),
        NewSample("Failed", function(Test: Types.Test): ()
            Test:Rejects("the call", Test.Target, 21)
        end),
        NewSample("Failed", function(Test: Types.Test): ()
            Test:True(true, "the value")
            error("on purpose", 0)
        end),
        NewSample("Skipped", function(Test: Types.Test): ()
            Test:Skip("on purpose")
        end),
    })
end

local function FindWrongSample(): string?
    local Rows: { Sample }, Cases: { Types.Case }, HasRun: { [number]: boolean } = Samples(), {}, {}

    for Position: number, v: Sample in Rows do
        Cases[Position] = {
            Name = Values.RandomText(8),
            Expect = "",
            Fix = "",
            Run = function(Test: Types.Test): ()
                HasRun[Position] = true
                v.Run(Test)
            end,
        }
    end

    local Record: Types.Record = Runner.Try({
        Name = Values.RandomText(8),
        Category = "Custom",
        Tier = "Custom",
        Purpose = "",
        Signature = "",
        Cases = Cases,
    }, Double)

    for Position: number, v: Sample in Rows do
        local State: Types.State = Record.Cases[Position].State

        if State ~= v.Want or not HasRun[Position] then
            return `a check that must be {v.Want} was {State}`
        end
    end

    return nil
end

local function FindLivingTarget(): string?
    local Tried: number = 0

    for _, v: Types.Definition in Values.Shuffle(Definitions) do
        if Tried == DeadTargets then
            break
        elseif not Pure[v.Category] or v.Lane or v.OptIn then
            continue
        end

        local Record: Types.Record = Runner.Try(v, function(): () end)

        if Record.Credit > 0 then
            return `the checks of {v.Name} gave {Record.Status} for a function that does nothing`
        end

        Tried += Record.Status == "Broken" and 1 or 0
    end

    return nil
end

local function FindFalseGlobal(): string?
    local Name: string = Values.RandomName(12)

    if Env.Resolve(Name) ~= nil then
        return `the global {Name} has a value, although nobody made it`
    end

    return nil
end

function SelfTest.FindProblem(): string?
    local Problem: string? = nil
    local HasEnded: boolean, Reason: unknown = Safe.Try(function(): ()
        Problem = FindWrongSample() or FindFalseGlobal() or FindLivingTarget()
    end)

    return Problem or not HasEnded and `the test of the runner had an error: {tostring(Reason)}` or nil
end

return SelfTest
