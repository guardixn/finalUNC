local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isunhookable">
type Function = ExecutorTypes.Function

local function Protect(Test: Test, Target: Function): ()
    local Success: boolean = pcall(Test:Need("makeunhookable"), Target)

    pcall(Hooks.Need(Test), Target, Closures.NewHook("new"))

    if not Success or (Target()) ~= "value" then
        Test:Skip("this check also needs a makeunhookable that works")
    end
end

local Definition: Types.Definition = {
    Name = "isunhookable",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Tells whether makeunhookable protects a function from hooks",
    Signature = "isunhookable(Target: (...any) -> ...any): boolean",
    Cases = Proof.BeforeEach(Hooks.Prove, {
        {
            Name = "false for a normal function",
            Level = "Core",
            Expect = "false for a Luau function that nobody protected",
            Fix = "Look the Closure up in the set that makeunhookable writes, and push a boolean. Do not return nil when there is no entry",
            Run = function(Test: Test)
                Test:False(Test.Target(Closures.Echo("value")), "the result for a normal function")
            end,
        },
        {
            Name = "true after makeunhookable",
            Level = "Core",
            Expect = "true for a Luau function and for a C function after makeunhookable",
            Fix = "Use one set for both functions and the Closure pointer as the key. A key from the proto does not exist for a C function",
            Run = function(Test: Test)
                for _, v in { Closures.Luau, Closures.Native } do
                    local Target = v.Make(Test, Closures.Echo("value"))

                    Protect(Test, Target)
                    Test:True(Test.Target(Target), `the result for {v.Name} after makeunhookable`)
                end
            end,
        },
        {
            Name = "other functions stay hookable",
            Level = "Strict",
            Expect = "false for a second function from the same source line",
            Fix = "Do not use the proto as the key, because all functions of one source line share it",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")
                local Sibling = Closures.Echo("sibling")

                Protect(Test, Target)
                Test:False(Test.Target(Sibling), "the result for the second function")
            end,
        },
    }),
}

return Definition
