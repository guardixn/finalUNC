local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"isstackhidden">
type Function = ExecutorTypes.Function

local Proven: { [Function]: boolean } = {}

local function CanHide(Change: Function, ReadStack: () -> string): boolean
    local function FinalSecretFrame(): string
        local Trace: string = ReadStack()

        return Trace
    end

    local function IsShown(): boolean
        return string.find(FinalSecretFrame(), "FinalSecretFrame", 1, true) ~= nil
    end

    local WasShown: boolean = IsShown()

    pcall(Change, FinalSecretFrame, true)

    local IsHidden: boolean = not IsShown()

    pcall(Change, FinalSecretFrame, false)

    return WasShown and IsHidden
end

local function ProveHiding(Test: Types.Test): ()
    local Change: Function = Test:Need("setstackhidden")

    if Proven[Change] == nil then
        Proven[Change] = CanHide(Change, Witness.Game(Test).debug.traceback)
    end

    if not Proven[Change] then
        Test:Skip(
            "setstackhidden does not hide a function from debug.traceback of a game script, so this check proves nothing. See its own result"
        )
    end
end

local function Set(Test: Test, Target: Function, Hidden: boolean): ()
    local Change: Function = Test:Need("setstackhidden")

    Test:Defer(function()
        pcall(Change, Target, false)
    end)

    if not pcall(Change, Target, Hidden) then
        Test:Skip("this check also needs a setstackhidden that works")
    end
end

local Definition: Types.Definition = {
    Name = "isstackhidden",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "ishiddenstack" },
    Purpose = "Tells whether setstackhidden hides a function",
    Signature = "isstackhidden(Target: ((...any) -> ...any) | number): boolean",
    Cases = Proof.BeforeEach(ProveHiding, {
        {
            Name = "false for a normal function",
            Level = "Core",
            Expect = "false for a function that nobody hid",
            Fix = "Read the mark that setstackhidden writes, and push a boolean. Do not return nil when there is no mark",
            Run = function(Test: Test)
                Test:False(Test.Target(Closures.Echo("value")), "the result for a normal function")
            end,
        },
        {
            Name = "true for a hidden function",
            Level = "Core",
            Expect = "true after setstackhidden(Function, true)",
            Fix = "Use the same key in both functions. If setstackhidden marks the closure and isstackhidden reads the proto, the result is always false",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                Set(Test, Target, true)
                Test:True(Test.Target(Target), "the result for a hidden function")
            end,
        },
        {
            Name = "false after the function is shown again",
            Level = "Core",
            Expect = "false after setstackhidden(Function, false)",
            Fix = "Clear the mark in setstackhidden when its second argument is false. Read the value of the mark, not only if an entry exists",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                Set(Test, Target, true)
                Set(Test, Target, false)
                Test:False(Test.Target(Target), "the result after the function is shown again")
            end,
        },
        {
            Name = "other functions stay visible",
            Level = "Strict",
            Expect = "false for a different function while one function is hidden",
            Fix = "Store the mark for each function. One global flag for the thread or for the script gives a wrong result here",
            Run = function(Test: Test)
                Set(Test, Closures.Echo("value"), true)
                Test:False(Test.Target(Closures.NewHook("value")), "the result for a different function")
            end,
        },
    }),
}

return Definition
