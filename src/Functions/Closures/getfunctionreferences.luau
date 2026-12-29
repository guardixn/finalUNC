local Closures = require("@finalUNC/Support/Closures")
local Hooks = require("@finalUNC/Support/Hooks")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"getfunctionreferences">

local function Scan(Test: Test, Function: any): any
    local Success: boolean, Result: any = false, nil

    for _ = 1, 5 do
        Success, Result = pcall(Test.Target, Function)

        if Success then
            return Test:Type(Result, "table", "the return value")
        end

        task.wait()
    end

    return Test:Fail("one of five calls", "a table", `the error {tostring(Result)}`)
end

local Definition: Types.Definition = {
    Name = "getfunctionreferences",
    Category = "Closures",
    Tier = "Extended",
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
                local Function = Closures.Echo("Reference")
                local Holder: { [string]: any }, Row: { any } =
                    {
                        Callback = Function,
                    }, { 1, 2, Function }
                local List = Scan(Test, Function)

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
                    Scan(Test, Hooks.Method),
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
                local Function = Closures.Echo("Reference")
                local Holder: { any }, Other: { any } = { Function }, { Closures.Echo("Other") }
                local List = Scan(Test, Function)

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
                local Function = Closures.Echo("Reference")

                local function Holder(): any
                    return Function
                end

                Test:Contains(Scan(Test, Function), Holder, "the list")
            end,
        },
        {
            Name = "finds a thread that holds the function",
            Level = "Strict",
            Expect = "a suspended coroutine with the function in a local is in the list",
            Fix = "For each thread, compare the values from stack up to top. A suspended thread keeps its locals there",
            Run = function(Test: Test)
                local Function = Closures.Echo("Reference")
                local Thread: thread = coroutine.create(function(Held: any): any
                    coroutine.yield()

                    return Held
                end)

                coroutine.resume(Thread, Function)
                Test:Defer(function()
                    coroutine.close(Thread)
                end)
                Test:Contains(Scan(Test, Function), Thread, "the list")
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
