local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getfunctionreferences">
type Function = ExecutorTypes.Function

local Definition: Types.Definition = {
    Name = "getfunctionreferences",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "get_function_references" },
    Purpose = "Returns every living table, function and thread that holds a function",
    Signature = "getfunctionreferences(Target: (...any) -> ...any): {any}",
    Timeout = 30,
    Cases = {
        {
            Name = "finds a table that holds the function",
            Level = "Core",
            Expect = "a table with the function as a value is in the list",
            Fix = "Walk the heap with luaM_visitgco. For each table, compare the array part and the node values with the closure pointer",
            Run = function(Test: Test)
                local Target = Closures.Echo("Reference")
                local Holder, Row: { unknown } =
                    {
                        Callback = Target,
                    }, { 1, 2, Target }
                local List = Closures.FindHolders(Test, Target)

                Test:Contains(List, Holder, "the list for a function in a named field")
                Test:Contains(List, Row, "the list for a function in an array")
            end,
        },
        {
            Name = "finds a table of Roblox",
            Level = "Core",
            Expect = "the string library is in the list for string.reverse",
            Fix = "Walk all pages of the heap. A list of the tables that your scripts made misses the tables of Roblox and of the game",
            Run = function(Test: Test)
                Test:Contains(
                    Closures.FindHolders(Test, Hooks.Method),
                    Witness.Game(Test).string,
                    "the list for string.reverse, which must have the string library"
                )
            end,
        },
        {
            Name = "leaves out objects without the function",
            Level = "Core",
            Expect = "a table that holds another function is not in the list",
            Fix = "Return only the objects with a reference to the argument, not the whole heap. Compare the closure pointer and not the proto",
            Run = function(Test: Test)
                local Target = Closures.Echo("Reference")
                local Holder: { Function }, Other: { Function } = { Target }, { Closures.Echo("Other") }
                local List = Closures.FindHolders(Test, Target)

                Test:Contains(List, Holder, "the list")
                Test:Lacks(List, Other, "the list")
            end,
        },
        {
            Name = "finds a closure that captured the function",
            Level = "Strict",
            Expect = "a Luau function with the target as an upvalue is in the list",
            Fix = "For each Luau closure, compare uprefs, and follow the v pointer if the slot holds an UpVal. For each C closure, compare upvals",
            Run = function(Test: Test)
                local Target = Closures.Echo("Reference")

                local function Holder(): Function
                    return Target
                end

                Test:Contains(Closures.FindHolders(Test, Target), Holder, "the list")
            end,
        },
        {
            Name = "finds a thread that holds the function",
            Level = "Strict",
            Expect = "a suspended coroutine with the function in a local is in the list",
            Fix = "For each thread, compare the values from stack up to top. A suspended thread keeps its locals there",
            Run = function(Test: Test)
                local Target = Closures.Echo("Reference")
                local Thread: thread = coroutine.create(function(Held: Function): Function
                    coroutine.yield()

                    return Held
                end)

                coroutine.resume(Thread, Target)
                Test:Defer(function()
                    coroutine.close(Thread)
                end)
                Test:Contains(Closures.FindHolders(Test, Target), Thread, "the list")
            end,
        },
        {
            Name = "refuses a value that is not a function",
            Level = "Strict",
            Expect = "a table raises an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION)",
            Run = function(Test: Test)
                Test:Rejects("getfunctionreferences with a table", Test.Target, {})
            end,
        },
    },
}

return Definition
