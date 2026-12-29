local Env: {[string]: any} = Import("Core/Env")
local Runner: {[string]: any} = Import("Core/Runner")
local Values: {[string]: any} = Import("Core/Values")

local SelfTest: {[string]: any} = {}

local DeadTargets: number = 2
local Pure: {[string]: boolean} = {
    Crypt = true,
    Encoding = true,
    Regex = true
}

local function Double(Value: number): number
    return Value * 2
end

local function Samples(): {any}
    return Values.Shuffle({
        {"Passed", function(Test: any): ()
            Test:Equal(Test.Target(21), 42, "the result")
        end},
        {"Passed", function(Test: any): ()
            Test:Rejects("the call", error, "on purpose")
        end},
        {"Failed", function(Test: any): ()
            Test:Equal(Test.Target(21), 43, "the result")
        end},
        {"Failed", function(Test: any): ()
            Test:Type(newproxy(true), "Instance", "the object")
        end},
        {"Failed", function(Test: any): ()
            Test:Rejects("the call", Test.Target, 21)
        end},
        {"Failed", function(Test: any): ()
            Test:True(true, "the value")
            error("on purpose", 0)
        end},
        {"Skipped", function(Test: any): ()
            Test:Skip("on purpose")
        end}
    })
end

local function FindWrongSample(): string?
    local Rows: {any}, Cases: {any}, HasRun: {[number]: boolean} = Samples(), {}, {}

    for Position: number, v: any in Rows do
        Cases[Position] = {
            Name = Values.RandomText(8),
            Expect = "",
            Fix = "",
            Run = function(Test: any): ()
                HasRun[Position] = true
                v[2](Test)
            end
        }
    end

    local Record: any = Runner.Try({
        Name = Values.RandomText(8),
        Cases = Cases
    }, Double)

    for Position: number, v: any in Rows do
        local State: string = Record.Cases[Position].State

        if State ~= v[1] or not HasRun[Position] then
            return `a check that must be {v[1]} was {State}`
        end
    end

    return nil
end

local function FindLivingTarget(): string?
    local Tried: number = 0

    for _, v: any in Values.Shuffle(Import("Definitions")) do
        if Tried == DeadTargets then
            break
        elseif not Pure[v.Category] or v.Lane or v.OptIn then
            continue
        end

        local Record: any = Runner.Try(v, function(): () end)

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
    local HasEnded: boolean, Reason: any = Env.Try(function(): ()
        Problem = FindWrongSample() or FindFalseGlobal() or FindLivingTarget()
    end)

    return Problem or not HasEnded and `the test of the runner had an error: {tostring(Reason)}` or nil
end

return SelfTest