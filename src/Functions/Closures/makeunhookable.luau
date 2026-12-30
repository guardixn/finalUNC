local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"makeunhookable">
type Function = ExecutorTypes.Function

local function Protect(Test: Test, Target: Function, What: string): ()
    local Results = table.pack(Test:Runs(`makeunhookable for {What}`, Test.Target, Target))

    Test:Equal(Results.n, 0, `the number of results of makeunhookable for {What}`)
end

local Definition: Types.Definition = {
    Name = "makeunhookable",
    Category = "Closures",
    Tier = "Optional",
    Lane = "Hooks",
    Purpose = "Protects a function, so that hookfunction cannot replace it",
    Signature = "makeunhookable(Target: (...any) -> ...any): ()",
    Cases = Proof.BeforeEach(Hooks.Prove, {
        {
            Name = "stops a hook",
            Level = "Core",
            Expect = "hookfunction raises an error or does nothing, and the function keeps its old behavior",
            Fix = "Put the Closure in a set, and look there in hookfunction before the first change. Check it in every function that can install a hook",
            Run = function(Test: Test)
                for _, v in Closures.Kinds(Test) do
                    local Probe = v.Make(Test, Closures.Echo("old"))
                    local Target = v.Make(Test, Closures.Echo("old"))

                    Hooks.Replace(Test, Probe, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, Probe, 5, "new")
                    Protect(Test, Target, v.Name)
                    pcall(Hooks.Need(Test), Target, Closures.NewHook("new"))
                    Closures.Gives(Test, `the results of {v.Name} after hookfunction`, table.pack("old", 5), Target, 5)
                end
            end,
        },
        {
            Name = "leaves other functions alone",
            Level = "Strict",
            Expect = "a second function from the same source line still accepts a hook",
            Fix = "Use the Closure pointer as the key. A mark on the proto or on the C function protects too many functions",
            Run = function(Test: Test)
                local Target, Sibling = Closures.Echo("old"), Closures.Echo("old")

                Protect(Test, Target, "the first function")
                Test:Defer(function()
                    Hooks.Restore(Sibling)
                end)
                Test:Runs("hookfunction for the second function", Hooks.Need(Test), Sibling, Closures.NewHook("new"))
                Closures.Gives(Test, "the results of the second function", table.pack("new", 5), Sibling, 5)
            end,
        },
        {
            Name = "refuses values that are not functions",
            Level = "Strict",
            Expect = "a number, a string, a table and nil raise an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION)",
            Run = function(Test: Test)
                Closures.RejectsValues(Test, "makeunhookable")
            end,
        },
    }),
}

return Definition
