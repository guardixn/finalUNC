local Closures = require("@finalUNC/Support/Closures")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"isstackhidden">

local Proven: { [any]: boolean } = {}

local function ProveHiding(Test: Test): ()
    local Change, Info = Test:Need("setstackhidden"), Witness.Game(Test).debug.info
    local Stack: { [string]: () -> any } = {}

    function Stack.ReadCaller(): any
        return (Info(2, "f"))
    end

    function Stack.Hidden(): any
        local Caller = Stack.ReadCaller()

        return Caller
    end

    if not Proven[Change] then
        local Before = Stack.Hidden()

        pcall(Change, Stack.Hidden, true)
        Proven[Change] = Before == Stack.Hidden and Stack.Hidden() ~= Stack.Hidden
        pcall(Change, Stack.Hidden, false)
    end

    if not Proven[Change] then
        Test:Skip(
            "setstackhidden does not hide a function from a game script, so this check proves nothing. See its own result"
        )
    end
end

local function Set(Test: Test, Target: (...any) -> ...any, Hidden: boolean): ()
    local Change = Test:Need("setstackhidden")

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
    Tier = "Extended",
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
                local Target: (...any) -> ...any = Closures.Echo("value")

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
                local Target: (...any) -> ...any = Closures.Echo("value")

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
